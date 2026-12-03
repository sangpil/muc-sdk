#if os(macOS)
import CoreGraphics
import Foundation
import ImageIO
import PreviewProtocol
import SwiftUI
import UniformTypeIdentifiers

// 창 없는 렌더 — `ImageRenderer.cgImage` 를 **그 바이트 그대로** 프레임으로 쓴다(`FrameFormat.rgba8sRGB`).
//
// 고른 길:
//   · `render(rasterizationScale:renderer:)` 로 우리 CGContext(= 칸 메모리)에 바로 그리면 복사는 0 이지만 CoreGraphics 소프트웨어
//     래스터라 그림자 많은 화면에서 `cgImage` 보다 훨씬 느리다. 그래서 `cgImage` 를 쓴다.
//   · `cgImage` 의 꼴(RGBA premultipliedLast · sRGB · 줄 = 폭×4)을 그대로 프로토콜 형식으로 삼는다 — 픽셀을 다시 쓰지 않는다.
//   · 렌더러는 같은 render 와 그 위의 patch 사이에서 다시 쓴다(내용만 갈아 끼움 — 값이 같으면 렌더러가 제 캐시를 낸다) ·
//     다른 render 는 새 렌더러로 그린다(앞 장의 뷰 그래프가 새지 않게 — 부르는 쪽 `HostServer`).

@MainActor
public final class FrameRenderer {
    /// 렌더 한 장 — 이미지와 그 바이트(CFData 가 붙든다). 보내기가 끝날 때까지 이 값을 들고 있어야 바이트가 산다.
    public struct Frame {
        public let image: CGImage
        public let data: CFData
        public let w: Int, h: Int, stride: Int
        public var bytes: Int { stride * h }
        public var base: UnsafeRawPointer { UnsafeRawPointer(CFDataGetBytePtr(data)!) }
    }

    private var renderer: ImageRenderer<DrawnRoot>?
    /// 방금 그린 장의 뷰 — 수집(`drawn`)이 같은 렌더러에 머티리얼 외양만 바꿔 다시 넣는다.
    private var view: AnyView?

    public init() {}

    public func render(_ view: AnyView, size: CGSize, scale: CGFloat) throws -> Frame {
        let r: ImageRenderer<DrawnRoot>
        let root = DrawnRoot(content: view, collecting: false)
        if let old = renderer { old.content = root; r = old } else { r = ImageRenderer(content: root); renderer = r }
        self.view = view
        r.proposedSize = ProposedViewSize(size)
        r.scale = scale
        guard let img = r.cgImage else { throw PreviewHostError.renderFailed("ImageRenderer 가 이미지를 내지 않았다") }
        return try Self.checked(img)
    }

    /// 한 장 — `render` 와 같되, 창 없는 그림이 시스템 뷰의 자리표시(노란 바탕 + 금지 표시 — `UnrenderablePlaceholder`)를 품었으면 같은 뷰를 화면 밖의 창에 올려 다시 찍는다
    /// (`HostedCapture`). 창에 올려 찍은 그림은 자리표시를 걷어 냈을 때만 쓴다(노랑 · 빨강이 앞 그림의 반 이하 · 크기가 같을 때) — 못 찍거나 걷어 내지 못하면 창 없는 그림 그대로다.
    /// 자리표시가 없는 장은 `render` 와 바이트까지 같다(창을 세우지 않는다). 렌더러의 뷰 그래프(`drawn` 의 수집)는 창 없는 쪽이 갖는다.
    package func renderFrame(_ view: AnyView, size: CGSize, scale: CGFloat, dark: Bool) async throws -> Frame {
        let plain = try render(view, size: size, scale: scale)
        let before = UnrenderablePlaceholder.measure(plain)
        guard before.present else { return plain }
        // 창은 창 없는 그림과 같은 크기로 세운다 — 뷰가 제안된 크기를 다 채우지 않으면(고정 크기 목록 …) 창 없는 그림은 뷰의 크기이고 프레임 크기가 그림 크기다
        let shown = CGSize(width: CGFloat(plain.w) / scale, height: CGFloat(plain.h) / scale)
        guard let image = await HostedCapture.capture(view, size: shown, scale: scale, dark: dark), let hosted = try? Self.checked(image),
              hosted.w == plain.w, hosted.h == plain.h else { return plain }
        let after = UnrenderablePlaceholder.measure(hosted)
        // 자리표시가 걷혔나 — 노랑 · 빨강이 모두 반 이하로 줄었을 때만(앱 디자인에 같은 두 색이 있으면 창에 올려도 줄지 않는다 · 앱의 노랑이 자리표시보다 넓어도 자리표시만큼은 준다)
        return after.yellow * 2 <= before.yellow && after.red * 2 <= before.red ? hosted : plain
    }

    /// 프로토콜 형식(RGBA8 앞곱 sRGB · 줄 = 폭×4)을 지킨 장만 프레임으로 — 꼴이 바뀌면(다른 OS · 넓은 색역 설정) 조용히 바꿔 쓰지 않고 멈춘다.
    private static func checked(_ img: CGImage) throws -> Frame {
        guard img.bitsPerPixel == 32, img.bitsPerComponent == 8, img.alphaInfo == .premultipliedLast,
              img.bitmapInfo.intersection(.byteOrderMask).rawValue == 0, img.colorSpace?.name == CGColorSpace.sRGB,
              let data = img.dataProvider?.data, CFDataGetLength(data) >= img.bytesPerRow * img.height
        else { throw PreviewHostError.renderFailed("ImageRenderer 꼴이 RGBA8 앞곱 sRGB 가 아니다: \(img.bitmapInfo.rawValue) · \(String(describing: img.colorSpace?.name))") }
        return Frame(image: img, data: data, w: img.width, h: img.height, stride: img.bytesPerRow)
    }

    /// 렌더러를 놓기 전에 부른다 — 뷰 그래프를 빈 뷰로 갈아 끼워 한 번 그린 뒤 비운다.
    /// 시스템(AppKit)이 몸을 그리는 뷰(`List` · `TabView` · 입력 칸 …)가 든 `ImageRenderer` 는 갈아 끼움 없이 놓으면(`deinit`) 그래프가 업데이트 밖에서 그 뷰를 걷다가
    /// SwiftUI 가 「no current update to enqueue action to」로 호스트를 죽인다(실측: macOS 27.2 — 화면을 바꿔 다음 render 가 렌더러를 새로 세울 때) —
    /// 갈아 끼움은 업데이트 안에서 일어나므로 그 뷰가 안전하게 걷힌다. 이 뒤의 렌더러는 쓰지 않는다(`render` 가 다시 세운다).
    package func retire() {
        guard let r = renderer else { view = nil; return }
        r.content = DrawnRoot(content: AnyView(EmptyView()), collecting: false)
        r.proposedSize = ProposedViewSize(width: 1, height: 1)
        r.scale = 1
        _ = r.cgImage
        renderer = nil
        view = nil
    }

    /// 방금 그린 장을 벡터(PDF 한 쪽)로 한 번 더 그려 그린 글줄 · 요소 바탕을 읽는다(`DrawnMarks` · `render.drawn`) — `render(_:size:scale:)` 뒤에 같은 렌더러로.
    /// `frames` = 그 장의 요소 경계(소속 요소 · 바탕을 가린다). 그린 장이 없으면 빈 것.
    /// 이 벡터 그림에서만 머티리얼을 비활성 외양(단색 칠 — 벡터)으로 그린다(`DrawnRoot`) — 진짜 머티리얼이 있으면 PDF 가 그 장 통째로 래스터 한 장이 되어
    /// 글줄 · 바탕이 0 이다. 그린 PNG(`render`)는 그대로다. 수집 뒤 렌더러의 내용을 원래 값으로 돌린다(같은 뿌리 꼴 — 뷰 그래프 · 상태는 그대로).
    func drawn(frames: [SnapFrame]) -> DrawnMarks.Page {
        guard let r = renderer, let view else { return DrawnMarks.Page(texts: [], styles: []) }
        r.content = DrawnRoot(content: view, collecting: true)
        defer { r.content = DrawnRoot(content: view, collecting: false) }
        let data = NSMutableData()
        r.render { size, draw in
            var box = CGRect(origin: .zero, size: size)
            guard let consumer = CGDataConsumer(data: data as CFMutableData), let ctx = CGContext(consumer: consumer, mediaBox: &box, nil) else { return }
            ctx.beginPDFPage(nil)
            draw(ctx)
            ctx.endPDFPage()
            ctx.closePDF()
        }
        return DrawnMarks.read(pdf: data as Data, frames: frames)
    }

    /// 렌더러의 뿌리 — 그린 PNG 는 내용 그대로(환경 값을 바꾸지 않는다) · 수집 그림은 머티리얼을 비활성 외양으로(`materialActiveAppearance` — 공개 ·
    /// macOS 15 이상). 실측(macOS 27): 진짜 머티리얼이 하나라도 있으면 `ImageRenderer.render` 의 PDF 는 그 장 전부를 이미지 한 장(`/Im1 Do`)으로 그린다(글 · 칠 0) ·
    /// 비활성 외양이면 머티리얼이 불투명 칠 + 같은 모양의 옅은 겹칠로 그려지고 나머지는 벡터로 남는다. 뿌리 꼴이 늘 같아 켜고 끌 때 뷰 그래프가 다시 서지 않는다.
    struct DrawnRoot: View {
        let content: AnyView
        let collecting: Bool
        var body: some View {
            if #available(macOS 15, *) {
                content.transformEnvironment(\.materialActiveAppearance) { if collecting { $0 = .inactive } }
            } else {
                content
            }
        }
    }

    /// PNG 쓰기 — 호스트의 `shot` 이 쓴다(SDK 안 손 · 폴더가 없으면 만든다). 메인 액터 밖에서도 부른다.
    /// 공개 표면이 아니다 — 호스트 밖에서 그림을 파일로 쓰는 손은 쓰는 쪽(엔진의 도구)이 제 것을 든다.
    nonisolated package static func writePNG(_ image: CGImage, to url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        guard let d = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else { throw PreviewHostError.renderFailed("PNG 쓰기 \(url.path)") }
        CGImageDestinationAddImage(d, image, nil)
        guard CGImageDestinationFinalize(d) else { throw PreviewHostError.renderFailed("PNG 쓰기 \(url.path)") }
    }
}
#endif
