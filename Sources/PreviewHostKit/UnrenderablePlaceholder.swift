#if os(macOS)
import Accelerate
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

    /// 채널(R · G · B · A)마다 값 → 표시 — 노랑에 드는 값은 1 · 금지 표시의 빨강에 드는 값은 8. 한 픽셀의 네 표시를 더해 아래 세 비트가 4 면 노랑, 그 위가 4 면 빨강이다.
    private static let marks: [[UInt8]] = {
        func table(yellow: ClosedRange<Int>, red: ClosedRange<Int>) -> [UInt8] { (0...255).map { (yellow.contains($0) ? 1 : 0) + (red.contains($0) ? 8 : 0) } }
        return [table(yellow: 255...255, red: 250...255), table(yellow: 204...204, red: 40...70), table(yellow: 0...0, red: 40...70), table(yellow: 255...255, red: 255...255)]
    }()

    /// 한 번에 옮겨 세는 넓이(픽셀) — 더 큰 장은 가로 띠로 나눠 센다. 따로 쓰는 메모리는 이 넓이의 다섯 배 바이트(10 MB)까지다.
    static let bandArea = 1 << 21

    /// RGBA8 앞곱 한 장을 재다(줄 간격 `stride` 바이트 · 줄 맨 앞부터 폭×4 바이트가 픽셀이다).
    /// 그림 한 장마다 돌므로 픽셀을 Swift 의 반복문으로 읽지 않는다 — 호스트는 debug(`-Onone`)로 지어 쓰고, 그 빌드의 반복문은 780×1688 한 장에 100 ms 가 든다(vImage 는 어느 빌드에서나 1 ms 안팎).
    package static func measure(rgba base: UnsafeRawPointer, width: Int, height: Int, stride: Int) -> Measure {
        guard width > 0, height > 0, stride >= width * 4 else { return Measure(yellow: 0, red: 0, area: 0) }
        let none = Measure(yellow: 0, red: 0, area: width * height), band = min(height, max(1, bandArea / width))
        let room = UnsafeMutableRawPointer.allocate(byteCount: width * band * 5, alignment: 16)
        defer { room.deallocate() }
        var found = none
        for top in Swift.stride(from: 0, to: height, by: band) {
            func plane(_ data: UnsafeMutableRawPointer, rowBytes: Int) -> vImage_Buffer {
                vImage_Buffer(data: data, height: vImagePixelCount(min(band, height - top)), width: vImagePixelCount(width), rowBytes: rowBytes)
            }
            var pixels = plane(UnsafeMutableRawPointer(mutating: base + top * stride), rowBytes: stride)
            var marked = plane(room, rowBytes: width * 4), sums = plane(room + width * band * 4, rowBytes: width)
            var counts = [vImagePixelCount](repeating: 0, count: 256)
            // 이름의 ARGB 는 채널 넷이라는 뜻일 뿐이다 — 첫 표가 첫 바이트(R)에 닿는다
            guard vImageTableLookUp_ARGB8888(&pixels, &marked, marks[0], marks[1], marks[2], marks[3], 0) == kvImageNoError,
                  vImageMatrixMultiply_ARGB8888ToPlanar8(&marked, &sums, [1, 1, 1, 1], 1, nil, 0, 0) == kvImageNoError,
                  vImageHistogramCalculation_Planar8(&sums, &counts, 0) == kvImageNoError else { return none }
            for (sum, count) in counts.enumerated() {
                if sum & 7 == 4 { found.yellow += Int(count) }
                if sum >> 3 == 4 { found.red += Int(count) }
            }
        }
        return found
    }

    package static func measure(_ frame: FrameRenderer.Frame) -> Measure {
        measure(rgba: frame.base, width: frame.w, height: frame.h, stride: frame.stride)
    }
}
#endif
