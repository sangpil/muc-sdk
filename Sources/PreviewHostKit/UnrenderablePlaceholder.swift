#if os(macOS)
import CoreGraphics
import Foundation

// 창 없는 렌더(`ImageRenderer`)가 못 그린 뷰의 자리표시를 알아본다.
//
// `ImageRenderer` 는 시스템(AppKit)이 몸을 그리는 뷰(`List` · `Form` · `TabView` · `TextField` · `Picker` · `DatePicker` …)의 자리에 **노란 바탕 + 빨간 금지 표시**를
// 그린다 — 칠은 늘 같은 값이다(노랑 255·204·0 · 금지 표시는 빨강 계열 — macOS 27 에서 255·56·60 · 앞 판에서 255·59·48). 그 두 색이 한 장에 함께 한참 있으면 자리표시가 든 장이다
// (`measure` — 노랑은 정확히 같은 값만 센다 · 빨강은 둘 다 닿게 범위로). 정확히 맞는 것을 쓰는 까닭: 앱의 진짜 노랑(조금이라도 다른 값)은 걸리지 않는다 — 정확히 같은 노랑 + 빨강이
// 우연히 앱 디자인에 있어도 부르는 쪽(`FrameRenderer.renderFrame`)이 창에 올려 찍은 그림이 노랑을 덜어낼 때만 그 그림을 쓴다.
// 문턱은 그림의 넓이에 비례한다(`threshold(area:)` — 780×1688 에서 노랑 65 · 빨강 8 픽셀 · 카드 썸네일처럼 작은 배율에서는 가장자리가 섞여 정확한 픽셀이 줄므로 바닥은 노랑 6 · 빨강 1).
// 알려진 한계: 자리표시가 문턱 밑으로 아주 작으면 걸리지 않는다.
package enum UnrenderablePlaceholder {
    package struct Measure: Equatable {
        /// 정확히 노랑(255·204·0·불투명)인 픽셀 수.
        package var yellow: Int
        /// 금지 표시의 빨강 계열(R ≥ 250 · G · B 40…70 · 불투명)인 픽셀 수.
        package var red: Int
        /// 잰 그림의 넓이(픽셀).
        package var area: Int
        /// 자리표시가 든 장인가.
        package var present: Bool {
            let t = UnrenderablePlaceholder.threshold(area: area)
            return yellow >= t.yellow && red >= t.red
        }
    }

    /// 그림의 넓이(픽셀)에 따른 문턱 — 넓이에 비례하되 바닥이 있다.
    package static func threshold(area: Int) -> (yellow: Int, red: Int) { (max(6, area / 20_000), max(1, area / 160_000)) }

    /// RGBA8 앞곱 한 장을 재다(줄 간격 `stride` 바이트 · 줄 맨 앞부터 폭×4 바이트가 픽셀이다).
    package static func measure(rgba base: UnsafeRawPointer, width: Int, height: Int, stride: Int) -> Measure {
        var yellow = 0, red = 0
        guard width > 0, height > 0, stride >= width * 4 else { return Measure(yellow: 0, red: 0, area: 0) }
        for y in 0..<height {
            let row = base.advanced(by: y * stride).assumingMemoryBound(to: UInt8.self)
            for x in 0..<width {
                let p = row + x * 4
                guard p[3] == 255 else { continue }
                let r = p[0], g = p[1], b = p[2]
                if r == 255 && g == 204 && b == 0 { yellow += 1 }
                else if r >= 250 && g >= 40 && g <= 70 && b >= 40 && b <= 70 { red += 1 }
            }
        }
        return Measure(yellow: yellow, red: red, area: width * height)
    }

    package static func measure(_ frame: FrameRenderer.Frame) -> Measure {
        measure(rgba: frame.base, width: frame.w, height: frame.h, stride: frame.stride)
    }
}
#endif
