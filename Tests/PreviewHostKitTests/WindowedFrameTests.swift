import AppKit
import CoreGraphics
import Foundation
@testable import PreviewHostKit
import SwiftUI
import Testing

// 창에 올려 찍기 — 창 없는 렌더(`ImageRenderer`)는 시스템(AppKit)이 몸을 그리는 뷰(입력 칸 · 고르개 · 목록 …)의 자리에 노란 바탕 + 금지 표시를 그린다.
// `FrameRenderer.renderFrame` 은 그 자리표시(`UnrenderablePlaceholder`)를 알아보면 같은 뷰를 화면 밖의 창에 올려 다시 찍는다(`WindowedFrame`).
// 붙드는 것: ① 자리표시를 알아보는 손(합성 바이트 — 경계 · 정확한 노랑만) ② 시스템 뷰가 든 장은 자리표시 없이 같은 크기로 나온다 ③ 시스템 뷰가 없는 장은 `render` 와 바이트까지 같다(창을 세우지 않는다)
// ④ 노랑 + 빨강이 앱 디자인에 있어도(시스템 뷰 없음) 창 없는 그림이 그대로 선다 ⑤ 어두운 외양은 어두운 그림.

/// 돌릴 때마다 같은 난수(SplitMix64).
private struct SplitMix {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

@Suite("창에 올려 찍기 — 시스템 뷰의 자리표시")
@MainActor
struct WindowedFrameTests {
    static let size = CGSize(width: 390, height: 360)

    /// 시스템 뷰가 몸을 그리는 장 — 입력 칸 · 고르개 · 날짜 · 목록(창 없는 렌더가 자리표시로 대신하는 것들).
    struct SystemControls: View {
        @State var text = "제목"
        @State var pick = 1
        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                Text("일정").font(.headline)
                TextField("제목", text: $text)
                Picker("갈래", selection: $pick) { Text("하나").tag(0); Text("둘").tag(1) }
                DatePicker("시작", selection: .constant(Date(timeIntervalSince1970: 1_800_000_000)))
                List { Text("가"); Text("나") }.frame(height: 100)
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Color(red: 0.97, green: 0.97, blue: 0.97))
        }
    }

    /// 시스템 뷰가 없는 장 — 글 · 칠뿐.
    struct PlainCard: View {
        var body: some View {
            VStack(spacing: 8) {
                Text("카드 제목").font(.system(size: 20, weight: .semibold))
                RoundedRectangle(cornerRadius: 12).fill(Color.blue).frame(height: 60)
                Text("본문").font(.system(size: 14))
            }
            .padding()
            .frame(width: Self.width, height: 240)
            .background(Color.white)
        }
        static let width: CGFloat = 390
    }

    /// 노랑 255·204·0 과 금지 표시 빨강이 앱 디자인에 우연히 있는 장(시스템 뷰 없음).
    struct YellowRedDesign: View {
        var body: some View {
            HStack(spacing: 0) {
                Color(.sRGB, red: 1, green: 204.0 / 255.0, blue: 0).frame(width: 200, height: 200)
                Color(.sRGB, red: 1, green: 56.0 / 255.0, blue: 60.0 / 255.0).frame(width: 100, height: 200)
            }
            .frame(width: 390, height: 360, alignment: .topLeading)
        }
    }

    /// 앱 객체 — 호스트 프로세스는 첫 장 앞에 이미 세워 둔다. 시험 프로세스는 세워지는 때에 따라 창 없는 그림의 바이트가 달라지므로(앱 객체 앞 · 뒤) 어느 시험이든 그리기 전에 먼저 세운다.
    static func ready() { _ = NSApplication.shared }

    /// 같은 장인가 — 창 없는 렌더는 같은 뷰도 글자 가장자리 픽셀 몇 개가 한 단계(±1) 다르게 나올 때가 있다(실측: 780×480 에서 29 픽셀 · 렌더러를 새로 세울 때마다).
    /// 창에 올려 찍은 그림은 그 크기가 아니라 통째로 다르므로(자리표시가 사라진다) 어떤 픽셀도 3 단계 넘게 다르지 않고 다른 픽셀이 0.1% 밑이면 같은 장으로 본다.
    static func same(_ a: FrameRenderer.Frame, _ b: FrameRenderer.Frame) -> Bool {
        guard a.w == b.w, a.h == b.h else { return false }
        let p = a.base.assumingMemoryBound(to: UInt8.self), q = b.base.assumingMemoryBound(to: UInt8.self)
        var differing = 0
        for y in 0..<a.h { for x in 0..<a.w {
            var off = false
            for c in 0..<4 {
                let d = abs(Int(p[y * a.stride + x * 4 + c]) - Int(q[y * b.stride + x * 4 + c]))
                if d > 3 { return false }
                if d > 0 { off = true }
            }
            if off { differing += 1 }
        } }
        return differing * 1000 < a.w * a.h
    }

    static func bytes(_ f: FrameRenderer.Frame) -> Data { Data(bytes: f.base, count: f.bytes) }

    /// 불투명하지 않은 픽셀이 아닌 것(알파 > 0)의 수 — 장이 비어 있지 않다는 증거.
    static func inked(_ f: FrameRenderer.Frame) -> Int {
        let p = f.base.assumingMemoryBound(to: UInt8.self)
        var n = 0
        for y in 0..<f.h { for x in 0..<f.w where p[y * f.stride + x * 4 + 3] > 0 { n += 1 } }
        return n
    }

    @Test("알아보는 손 — 정확한 노랑 + 빨강 계열이 함께 한참 있을 때만")
    func theProbe() {
        func frame(_ w: Int, _ h: Int, _ paint: (Int, Int) -> (UInt8, UInt8, UInt8, UInt8)) -> UnrenderablePlaceholder.Measure {
            var buf = [UInt8](repeating: 0, count: w * h * 4)
            for y in 0..<h { for x in 0..<w { let c = paint(x, y); buf[(y * w + x) * 4] = c.0; buf[(y * w + x) * 4 + 1] = c.1; buf[(y * w + x) * 4 + 2] = c.2; buf[(y * w + x) * 4 + 3] = c.3 } }
            return buf.withUnsafeBytes { UnrenderablePlaceholder.measure(rgba: $0.baseAddress!, width: w, height: h, stride: w * 4) }
        }
        let white = frame(40, 40) { _, _ in (255, 255, 255, 255) }
        #expect(!white.present && white.yellow == 0 && white.red == 0)
        let sign = frame(40, 40) { x, y in x < 20 ? (255, 204, 0, 255) : (y < 10 ? (255, 56, 60, 255) : (255, 204, 0, 255)) }
        #expect(sign.present && sign.yellow == 1_400 && sign.red == 200)
        let olderRed = frame(40, 40) { x, y in x < 20 ? (255, 204, 0, 255) : (y < 10 ? (255, 59, 48, 255) : (255, 204, 0, 255)) }
        #expect(olderRed.present, "앞 판의 빨강 255·59·48 도 닿는다")
        #expect(!frame(40, 40) { _, _ in (255, 204, 0, 255) }.present, "노랑만 있는 장은 자리표시가 아니다")
        #expect(!frame(40, 40) { _, _ in (255, 56, 60, 255) }.present, "빨강만 있는 장은 자리표시가 아니다")
        #expect(!frame(40, 40) { x, y in x < 20 ? (254, 204, 0, 255) : (y < 10 ? (255, 56, 60, 255) : (254, 204, 0, 255)) }.present, "노랑은 정확히 같은 값만 센다")
        #expect(!frame(40, 40) { x, y in x < 20 ? (255, 204, 0, 128) : (y < 10 ? (255, 56, 60, 128) : (255, 204, 0, 128)) }.present, "불투명하지 않은 칠은 세지 않는다")
        let tiny = frame(8, 8) { x, y in (x == 0 && y == 0 ? (255, 204, 0, 255) : (255, 255, 255, 255)) }
        #expect(!tiny.present, "문턱 밑(노랑 한 픽셀)은 걸리지 않는다")
        let small = frame(80, 170) { x, y in (y < 20 ? (255, 204, 0, 255) : (y == 20 && x < 3 ? (255, 56, 60, 255) : (255, 255, 255, 255))) }
        #expect(small.present, "작은 그림(카드 썸네일)은 문턱이 낮다 — 노랑 \(small.yellow) · 빨강 \(small.red) · 문턱 \(UnrenderablePlaceholder.threshold(area: small.area))")
        let big = frame(780, 1688) { x, y in (y < 20 ? (255, 204, 0, 255) : (y == 20 && x < 3 ? (255, 56, 60, 255) : (255, 255, 255, 255))) }
        #expect(!big.present, "큰 그림의 문턱은 높다 — 노랑 \(big.yellow)(문턱 \(UnrenderablePlaceholder.threshold(area: big.area).yellow)) · 빨강 \(big.red)(문턱 \(UnrenderablePlaceholder.threshold(area: big.area).red))")
        // 줄 간격이 폭보다 넓어도 줄 맨 앞부터 읽는다
        var padded = [UInt8](repeating: 0, count: 40 * 20 * 4)   // 폭 10 · 줄 간격 80 바이트
        for y in 0..<40 { for x in 0..<10 { let o = y * 80 + x * 4; padded[o] = x < 5 ? 255 : 255; padded[o + 1] = x < 5 ? 204 : 56; padded[o + 2] = x < 5 ? 0 : 60; padded[o + 3] = 255 } }
        let strided = padded.withUnsafeBytes { UnrenderablePlaceholder.measure(rgba: $0.baseAddress!, width: 10, height: 40, stride: 80) }
        #expect(strided.yellow == 200 && strided.red == 200 && strided.present)
    }

    @Test("알아보는 손 — 픽셀을 하나씩 센 것과 같다(색의 가장자리 값 · 폭과 줄 간격을 바꿔 가며)")
    func theProbeCountsWhatALoopCounts() {
        var random = SplitMix(state: 20)
        let edges: [[UInt8]] = [[0, 249, 250, 254, 255], [0, 39, 40, 70, 71, 203, 204, 205], [0, 1, 39, 40, 70, 71], [0, 128, 254, 255]]
        for (w, h, gap) in [(1, 1, 0), (3, 5, 4), (17, 9, 12), (64, 33, 0), (131, 70, 64), (780, 40, 0)] {
            let stride = w * 4 + gap
            var bytes = [UInt8](repeating: 204, count: stride * h)
            var yellow = 0, red = 0
            for y in 0..<h { for x in 0..<w {
                let pick = random.next() % 4
                let c: [UInt8] = pick == 0 ? [255, 204, 0, 255] : pick == 1 ? [255, 56, 60, 255] : edges.map { $0[Int(random.next() % UInt64($0.count))] }
                for k in 0..<4 { bytes[y * stride + x * 4 + k] = c[k] }
                if c == [255, 204, 0, 255] { yellow += 1 }
                if c[3] == 255, c[0] >= 250, (40...70).contains(c[1]), (40...70).contains(c[2]) { red += 1 }
            } }
            let told = bytes.withUnsafeBytes { UnrenderablePlaceholder.measure(rgba: $0.baseAddress!, width: w, height: h, stride: stride) }
            #expect(told == .init(yellow: yellow, red: red, area: w * h), "\(w)×\(h) · 줄 간격 \(stride)")
        }
    }

    @Test("알아보는 손 — 큰 장은 띠로 나눠 세어도 이음매의 줄을 빠뜨리거나 두 번 세지 않는다")
    func theProbeCountsAcrossBands() {
        let w = 4096, band = UnrenderablePlaceholder.bandArea / w, h = band * 2 + 7, gap = 12, stride = w * 4 + gap
        var bytes = [UInt8](repeating: 255, count: stride * h)
        func paint(_ y: Int, _ columns: Range<Int>, _ c: [UInt8]) {
            for x in columns { for k in 0..<4 { bytes[y * stride + x * 4 + k] = c[k] } }
        }
        for y in [0, band - 1, band, band * 2 - 1, band * 2, h - 1] {
            paint(y, 0..<30, [255, 204, 0, 255])
            paint(y, (w - 11)..<w, [255, 56, 60, 255])
        }
        let told = bytes.withUnsafeBytes { UnrenderablePlaceholder.measure(rgba: $0.baseAddress!, width: w, height: h, stride: stride) }
        #expect(told == .init(yellow: 180, red: 66, area: w * h))
    }

    @Test("알아보는 손 — 최적화하지 않은 빌드에서도 화면 한 장에 20 ms 를 넘지 않는다(그림마다 돈다)")
    func theProbeIsCheapInADebugBuild() {
        let w = 780, h = 1688, bytes = [UInt8](repeating: 255, count: w * h * 4)
        let fastest = (0..<8).map { _ in
            ContinuousClock().measure { _ = bytes.withUnsafeBytes { UnrenderablePlaceholder.measure(rgba: $0.baseAddress!, width: w, height: h, stride: w * 4) } }
        }.min()!
        #expect(fastest < .milliseconds(20), "한 장에 \(fastest)")
    }

    @Test("시스템 뷰가 든 장 — 창 없는 그림은 자리표시 · 창에 올려 찍으면 자리표시 없이 같은 크기")
    func systemViewsAreDrawnInAWindow() async throws {
        Self.ready()
        let view = AnyView(SystemControls())
        let plain = try FrameRenderer().render(view, size: Self.size, scale: 2)
        let before = UnrenderablePlaceholder.measure(plain)
        try #require(before.present, "이 OS 의 창 없는 렌더가 시스템 뷰를 자리표시로 대신하지 않는다 — 이 시험의 전제가 사라졌다(창에 올려 찍기가 아직 필요한지 다시 본다)")

        let shot = try await FrameRenderer().renderFrame(view, size: Self.size, scale: 2, dark: false)
        let after = UnrenderablePlaceholder.measure(shot)
        #expect(!after.present, "창에 올려 찍은 그림에 자리표시가 남았다(노랑 \(after.yellow) · 빨강 \(after.red))")
        #expect(shot.w == plain.w && shot.h == plain.h && shot.w == 780 && shot.h == 720, "크기는 창 없는 그림과 같다(390×360 pt @2)")
        #expect(Self.inked(shot) > plain.w * plain.h / 10, "그림이 비어 있다")
        #expect(Self.bytes(shot) != Self.bytes(plain))
    }

    @Test("시스템 뷰가 없는 장 — 창 없는 그림과 바이트까지 같다")
    func plainFramesAreUntouched() async throws {
        Self.ready()
        let view = AnyView(PlainCard())
        _ = try FrameRenderer().render(view, size: CGSize(width: 390, height: 240), scale: 2)   // 프로세스의 첫 그림은 글꼴 캐시가 차는 중이라 바이트가 다를 수 있다 — 데운 뒤 견준다
        let plain = try FrameRenderer().render(view, size: CGSize(width: 390, height: 240), scale: 2)
        #expect(!UnrenderablePlaceholder.measure(plain).present)
        let framed = try await FrameRenderer().renderFrame(view, size: CGSize(width: 390, height: 240), scale: 2, dark: false)
        #expect(Self.same(framed, plain), "시스템 뷰가 없는 장이 창 없는 그림과 다르다 — 창에 올려 찍는 길로 샜다")
    }

    @Test("노랑 + 빨강이 앱 디자인에 있어도 창 없는 그림이 그대로 선다")
    func aDesignWithTheSameColorsKeepsItsFrame() async throws {
        Self.ready()
        let view = AnyView(YellowRedDesign())
        _ = try FrameRenderer().render(view, size: Self.size, scale: 2)
        let plain = try FrameRenderer().render(view, size: Self.size, scale: 2)
        try #require(UnrenderablePlaceholder.measure(plain).present, "시험의 전제 — 이 디자인은 자리표시와 같은 두 색을 갖는다")
        let framed = try await FrameRenderer().renderFrame(view, size: Self.size, scale: 2, dark: false)
        #expect(Self.same(framed, plain), "창에 올려 찍어도 노랑이 줄지 않으면 창 없는 그림을 쓴다")
    }

    @Test("뷰가 제안된 크기를 다 채우지 않으면 — 창에 올려 찍은 그림도 창 없는 그림과 같은 크기")
    func aFixedSizeViewKeepsItsFrameSize() async throws {
        Self.ready()
        let view = AnyView(List { Text("가"); Text("나") }.frame(width: 200, height: 200))
        let plain = try FrameRenderer().render(view, size: Self.size, scale: 2)
        try #require(UnrenderablePlaceholder.measure(plain).present, "시험의 전제 — 고정 크기 목록도 자리표시로 그려진다")
        #expect(plain.w == 400 && plain.h == 400, "창 없는 그림은 뷰의 크기(200×200 pt @2)다 — 제안된 390×360 이 아니다")
        let shot = try await FrameRenderer().renderFrame(view, size: Self.size, scale: 2, dark: false)
        #expect(!UnrenderablePlaceholder.measure(shot).present)
        #expect(shot.w == plain.w && shot.h == plain.h, "프레임 크기가 바뀌면 엔진이 받는 w · h 가 달라진다")
    }

    @Test("어두운 외양 — 어두운 그림")
    func darkAppearance() async throws {
        Self.ready()
        let view = AnyView(SystemControls())
        let light = try await FrameRenderer().renderFrame(view, size: Self.size, scale: 1, dark: false)
        let dark = try await FrameRenderer().renderFrame(view, size: Self.size, scale: 1, dark: true)
        #expect(!UnrenderablePlaceholder.measure(light).present && !UnrenderablePlaceholder.measure(dark).present)
        #expect(Self.bytes(light) != Self.bytes(dark), "외양이 그림에 닿지 않았다")
    }
}
