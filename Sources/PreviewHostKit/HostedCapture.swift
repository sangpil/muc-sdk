#if os(macOS)
import AppKit
import CoreGraphics
import Foundation
import SwiftUI

// 창에 올려 찍기 — `ImageRenderer` 가 못 그리는 뷰를 그린다.
//
// `ImageRenderer` 는 창 없이 SwiftUI 의 그림만 낸다 — 시스템(AppKit)이 몸을 그리는 뷰(`List` · `Form` · `TabView` · `TextField` · `Picker` · `DatePicker` ·
// 단추 꼴 …)는 그 자리를 노란 바탕 + 금지 표시로 대신한다(실측: 그 자리만이 아니라 `List` · `TabView` 가 뿌리면 그 장 통째로).
// 그런 뷰는 창에 올려야 선다 — 이 손은 화면 밖에 활성화하지 않는 창(`nonactivatingPanel`)을 세워 호스팅 뷰를 올리고, 뷰의 레이어 나무를 그 틀의 비트맵에 그린다
// (`CALayer.render(in:)` — 화면 기록 권한이 필요 없다 · 창 서버의 픽셀이 아니라 우리 프로세스가 그린다).
//
// 지키는 것:
//   · 한 장마다 새 창 · 새 호스팅 뷰다 — 앞 장의 뷰 그래프(@State · 래스터)가 새지 않는다(`ImageRenderer` 쪽 `HostServer.renderer` 와 같은 규칙).
//   · 비트맵은 `FrameRenderer.render` 와 같은 꼴(RGBA8 앞곱 sRGB · 줄 = 폭×4)이다 — 프로토콜 형식 그대로.
//   · 창은 이 호스트의 어느 창도 앞으로 오지 않고(활성화하지 않는다) 키가 되지 않으며 마우스를 받지 않는다 · 찍은 뒤 닫는다.
//   · 시스템 뷰는 macOS 의 꼴이다 — `Form` 은 iPhone 틀의 기본 꼴(`.grouped`)로 그린다(앱이 `formStyle` 을 따로 주면 그것이 이긴다). 앱(iOS)의 시스템 컨트롤 그대로는
//     시뮬레이터 찍기(`mucb shot --via sim`)의 몫이다.
//   · 그리다 못하면 nil — 부르는 쪽이 `ImageRenderer` 의 그림을 그대로 쓴다.

@MainActor
enum HostedCapture {
    /// 한 장. `dark` 면 창의 외양을 어둡게(시스템 컨트롤이 따른다). 안정될 때까지(같은 그림이 이어질 때 · 최소 바퀴 뒤) 짧게 기다려 찍는다 — 합쳐 시한 안.
    static func capture(_ view: AnyView, size: CGSize, scale: CGFloat, dark: Bool) async -> CGImage? {
        guard size.width >= 1, size.height >= 1, scale > 0 else { return nil }
        let px = (w: Int((size.width * scale).rounded()), h: Int((size.height * scale).rounded()))
        guard px.w >= 1, px.h >= 1, px.w <= 16384, px.h <= 16384 else { return nil }
        _ = NSApplication.shared   // 창을 세우려면 앱 객체가 서 있어야 한다(호스트는 이미 세웠다 · 시험 프로세스는 여기서)

        let panel = NSPanel(contentRect: CGRect(origin: Self.parking, size: size), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isReleasedWhenClosed = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.isExcludedFromWindowsMenu = true
        panel.collectionBehavior = [.transient, .ignoresCycle, .stationary]
        panel.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        let host = NSHostingView(rootView: AnyView(view.formStyle(.grouped)))
        host.frame = CGRect(origin: .zero, size: size)
        host.wantsLayer = true
        panel.contentView = host
        defer { panel.orderOut(nil); panel.contentView = nil; panel.close() }
        panel.orderFrontRegardless()

        // 첫 바퀴는 뷰가 서고 레이아웃이 한 번 도는 틈 · 그 뒤로는 앞뒤 그림이 같아질 때까지(동적 원천이 차는 것을 기다린다 — 시한 안에서)
        var previous: Data?
        var image: CGImage?
        var same = 0
        for turn in 0..<Self.maxTurns {
            try? await Task.sleep(for: .milliseconds(turn == 0 ? 60 : 40))
            host.layoutSubtreeIfNeeded()
            host.displayIfNeeded()
            CATransaction.flush()
            guard let next = Self.snapshot(host, pixels: px, scale: scale) else { return image }
            image = next
            let bytes = next.dataProvider?.data.map { Data(referencing: $0) }
            // 앞뒤 그림이 같은 바퀴가 이어질 때만 끝낸다 — 뷰가 서고 비동기 원천(`.task` 로 채우는 목록)이 차는 첫 두 바퀴가 같은 「채우는 중」 그림일 수 있어 최소 바퀴 · 같은 바퀴 수를 둔다
            same = (bytes != nil && bytes == previous) ? same + 1 : 0
            if turn + 1 >= Self.minTurns, same >= Self.stableTurns { break }
            previous = bytes
        }
        return image
    }

    /// 창을 두는 자리 — 어느 화면에도 닿지 않는 먼 곳(테두리 없는 창은 화면 안으로 끌려오지 않는다).
    static let parking = CGPoint(x: -40_000, y: -40_000)
    /// 안정을 기다리는 바퀴 수 — 바퀴당 약 40 ms(첫 바퀴 60 ms) · 최소 5 바퀴(약 0.2 s) · 같은 그림이 두 바퀴 이어질 때 끝 · 합쳐 0.7 s 안쪽.
    static let minTurns = 5
    static let stableTurns = 2
    static let maxTurns = 16

    /// 호스팅 뷰의 레이어 나무를 비트맵에 그린다 — 레이어는 위가 y 작은 쪽(뒤집힌 기하)이라 틀을 뒤집어 위-왼쪽 원점으로 맞춘다.
    private static func snapshot(_ host: NSView, pixels px: (w: Int, h: Int), scale: CGFloat) -> CGImage? {
        guard let layer = host.layer, let space = CGColorSpace(name: CGColorSpace.sRGB),
              let ctx = CGContext(data: nil, width: px.w, height: px.h, bitsPerComponent: 8, bytesPerRow: px.w * 4, space: space,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.translateBy(x: 0, y: CGFloat(px.h))
        ctx.scaleBy(x: scale, y: -scale)
        layer.render(in: ctx)
        return ctx.makeImage()
    }
}
#endif
