#if os(macOS)
import CoreGraphics
import Foundation
import PDFKit
import PreviewProtocol

// 그린 글줄 · 요소 바탕 — 호스트가 그 장을 벡터(PDF 한 장)로 한 번 더 그려(`ImageRenderer.render` — 공개 손) 읽는다(`render.drawn`).
// 화면 코드는 아무것도 달지 않는다 — SwiftUI 가 그린 글자는 표식이 있든 없든 다 잡히고, 소속 요소 · 바탕은 이미 모은 요소 경계(`snapFrames`)로 가린다.
//
//   읽는 손 : 쪽의 내용 흐름을 `CGPDFScanner`(공개 · ISO 32000 의 연산자)로 걷는다 — 그래픽 상태(변환 · 채움 색 · 불투명도) · 글 상태(글꼴 · 크기 · 행렬) ·
//             채운 경로. 글의 문자열은 `PDFKit`(공개)이 글꼴의 문자표로 푼 글자와 그 상자를 쓴다(대체 글꼴 · CID 글꼴까지) — 글자는 상자의 가운데를 품는
//             글 조각에 붙는다.
//   글줄    : 같은 기준선 · 같은 크기 · 같은 색으로 이어진 조각을 한 줄로 묶는다(한 줄에 섞인 대체 글꼴은 이어 붙는다) · 감긴 글은 줄마다 하나.
//   공백    : 그린 공백 글자는 그린 낱마다 하나 — PDFKit 의 글이 잇닿은 공백 글자를 낱 하나로 접으므로 그 낱의 상자 안에 그린 글자 수로 편다(줄바꿈 없는 공백 ·
//             탭은 PDFKit 이 U+0020 으로 푼다 — 탭은 공백 글자 하나 + 탭 자리까지의 벌림으로 그려진다). 그리지 않은 공백 — 글꼴 대체 경계에서 공백만인 런
//             (시스템 글꼴의 한글 낱말 사이)은 그려지지 않고 벌림만 남는다 — 이어 붙이는 두 조각 사이가 (앞 조각의 자간을 빼고) 0.15 em 이상 벌고 양쪽 끝이 공백이 아니면 공백 하나
//             (몇 칸이었는지는 PDF 에 남지 않는다 · 0.6 em 을 넘는 벌림은 줄을 가른다 — 붙어 선 다른 글과 가를 수 없다). 줄의 앞뒤 공백은 다듬는다.
//   굵기    : 글꼴 이름의 굵기 축 값(`wght<16진 고정소수>` — 가변 인스턴스 이름) ⟂ 이름 꼬리의 굵기 낱말 ⟂ 400.
//   바탕    : 요소 경계와 네 변이 0.5 pt 안으로 맞는 채운 면 중 가장 위(마지막에 칠한 것) — 색 · 모서리(위 변의 곧은 선이 모서리에서 떨어진 거리 —
//             모서리마다 곡선이 셋 이상이면 연속 곡률 모서리라 그 거리를 그 곡률의 비(`continuousExtent`)로 나눈다).
//             색은 그 경계에 겹친 칠을 위에서부터 불투명해질 때까지 합성한 것이다(`composite`).
//   못 잡는 것 : 래스터로만 그리는 것(이미지 안의 글 · AppKit 을 감싼 뷰) · 단색이 아닌 글(그라디언트 — 색 nil) · 테두리만 그린 바탕(채움 아님).
//   효과    : 이 그림에서만 머티리얼을 비활성 외양으로 그린다(`FrameRenderer.DrawnRoot` · macOS 15 이상) — 머티리얼 요소의 바탕은 그 단색 근사다(PNG 의
//             흐림이 아니다) · macOS 14 에서는 머티리얼이 있는 장이 래스터 한 장이라 글줄 · 바탕이 0. 유리는 공개 손으로 끌 수 없다 — 창이 하나라도 선
//             프로세스(호스트의 자기 창)에서는 유리가 진짜로 그려지고 그 장이 통째로 래스터 한 장(글줄 · 바탕 0) · 창이 없는 프로세스에서는 유리와 그 안의
//             내용이 PNG 에도 여기에도 없다(실측 · macOS 27 · 시험 밖 — 한 프로세스에서 선 창은 되돌릴 수 없어 창 없는 상태는 시험이 붙들지 못한다). 프로젝트가 창 없는 장(`RenderContext.offscreen`)에서 유리를 근사로 그려야 선다.
//
// 앱 빌드에는 값이 0이다 — 이 모듈(런타임)은 앱이 링크하지 않고, 엔진이 `drawn` 을 청한 장에서만 돈다.

enum DrawnMarks {
    /// 연속 곡률 모서리(SwiftUI `RoundedCornerStyle.continuous`)의 곧은 선이 모서리에서 떨어진 거리 ÷ 반경.
    static let continuousExtent = 1.528665

    /// 그린 것 한 장 — 글줄 · 요소 바탕.
    struct Page: Equatable {
        var texts: [DrawnText]
        var styles: [DrawnStyle]
    }

    /// PDF 한 쪽(첫 쪽)을 읽는다 — `frames` = 같은 장의 요소 경계(화면 좌상단 원점).
    static func read(pdf: Data, frames: [SnapFrame]) -> Page {
        // 머리(`%PDF`)가 없는 바이트는 열지 않는다 — 열면 CoreGraphics 가 stderr 에 오류 한 줄을 남긴다
        guard pdf.starts(with: Data("%PDF".utf8)), let provider = CGDataProvider(data: pdf as CFData), let doc = CGPDFDocument(provider),
              let page = doc.page(at: 1) else {
            return Page(texts: [], styles: [])
        }
        let box = page.getBoxRect(.mediaBox)
        let walk = PageWalk(height: box.height)
        walk.scan(page)
        let chars = PDFDocument(data: pdf)?.page(at: 0).map(Self.characters) ?? []
        let texts = lines(walk.pieces, chars: chars, glyphs: walk.glyphs, height: box.height, frames: frames)
        let styles = frames.compactMap { f -> DrawnStyle? in
            let stack = walk.fills.filter { $0.matches(f.rect, height: box.height) }
            guard let top = stack.last, let color = Self.composite(stack) else { return nil }
            return DrawnStyle(id: f.id, background: PageWalk.hex(color), radius: top.radius)
        }
        return Page(texts: texts, styles: styles)
    }

    /// 같은 자리에 겹친 칠의 보이는 색 — 가장 위(마지막) 칠부터 아래로 「위에 얹기」로 합성하다 불투명해지면 멈춘다(불투명한 맨 위 칠이면 그 색 그대로).
    /// 맨 위가 반투명이고 아래에 같은 자리 칠이 없으면 반투명 색 그대로다. 맨 위 칠의 색을 모르면(무늬) nil — 아래 칠로 내려가지 않는다(가려진 색을 바탕으로 삼지 않는다).
    /// 중간 · 아래 칠의 색을 모르면 거기서 멈추고 그때까지 합성한 색을 낸다(반투명일 수 있다 — 모르는 칠 밑은 보지 않는다).
    /// 근거: 비활성 외양의 머티리얼(`FrameRenderer.DrawnRoot`)은 불투명 칠 + 같은 자리의 옅은 겹칠(불투명도 0.05)로 그려진다 — 맨 위만 읽으면 겹칠의 색이 바탕이 된다.
    static func composite(_ stack: [Fill]) -> [CGFloat]? {
        var out: [CGFloat]?
        for fill in stack.reversed() {
            guard let c = fill.rgba else { return out }   // 색을 모르는 칠 — 맨 위면 nil · 아래면 지금까지의 합성(반투명일 수 있다)
            guard let o = out else { out = c; if c[3] >= 1 { break } else { continue } }
            // o 가 c 위에 얹힌다(앞곱 아님 · sRGB 성분 그대로)
            let a = o[3] + c[3] * (1 - o[3])
            guard a > 0 else { continue }
            let under = c[3] * (1 - o[3])
            let rgb: [CGFloat] = (0..<3).map { k in (o[k] * o[3] + c[k] * under) / a }
            out = rgb + [a]
            if a >= 1 { break }
        }
        return out
    }

    /// 글자 하나 — 쪽 글(`PDFPage.string`)의 UTF-16 낱 차례 · 상자(쪽 좌표 · 아래 원점 — 줄바꿈 · 상자 없는 낱은 nil).
    struct Character {
        var unit: String
        var box: CGRect?
        var center: CGPoint? { box.map { CGPoint(x: $0.midX, y: $0.midY) } }
        /// 공백 낱 — 가로 공백(U+0020 · U+00A0 · 탭 · U+3000 …)
        var isSpace: Bool { !unit.isEmpty && unit.unicodeScalars.allSatisfy { CharacterSet.whitespaces.contains($0) } }
    }

    /// 낱마다 그 범위의 선택(`selection(for: NSRange)`)으로 상자를 얻는다 — `characterBounds(at:)` 의 번호는 지어 넣은 줄바꿈을 세지 않아 글의 번호와 어긋난다.
    static func characters(_ page: PDFPage) -> [Character] {
        let s = (page.string ?? "") as NSString
        return (0..<s.length).map { i in
            let unit = s.substring(with: NSRange(location: i, length: 1))
            guard unit != "\n", unit != "\r", let sel = page.selection(for: NSRange(location: i, length: 1)) else { return Character(unit: unit, box: nil) }
            let b = sel.bounds(for: page)
            return Character(unit: unit, box: b.width > 0 && b.height > 0 ? b : nil)
        }
    }

    /// 조각에 글자를 붙이고 줄로 묶는다 — `glyphs` = 조각마다 그린 글자의 진행 폭 가운데(쪽 좌표 · 조각과 같은 차례 · 공백 낱을 그린 수만큼 편다).
    static func lines(_ pieces: [Piece], chars: [Character], glyphs: [[CGPoint]], height: CGFloat, frames: [SnapFrame]) -> [DrawnText] {
        var text = Array(repeating: "", count: pieces.count)
        var last: Int?
        for c in chars {
            guard let b = c.box, let p = c.center else {
                // 상자 없는 낱 — 짝 대리 낱(그림 문자)의 뒷낱은 앞낱의 조각에 · 지어 넣은 줄바꿈은 버린다
                if let l = last, let u = c.unit.utf16.first, UTF16.isTrailSurrogate(u) { text[l] += c.unit }
                last = nil
                continue
            }
            let hits = pieces.indices.filter { pieces[$0].box.insetBy(dx: -0.5, dy: -0.5).contains(p) }
            guard let i = hits.min(by: { pieces[$0].box.width * pieces[$0].box.height < pieces[$1].box.width * pieces[$1].box.height }) else { last = nil; continue }
            // 공백 낱은 상자 안에 그린 글자 수만큼(PDFKit 이 잇닿은 공백을 낱 하나로 접는다 — 못 세면 하나)
            let n = c.isSpace && i < glyphs.count ? glyphs[i].filter { b.insetBy(dx: -0.5, dy: -0.5).contains($0) }.count : 1
            text[i] += String(repeating: c.unit, count: max(1, n))
            last = i
        }
        /// 화면 좌표(위 원점)의 상자.
        func top(_ box: CGRect) -> CGRect { CGRect(x: box.minX, y: height - box.maxY, width: box.width, height: box.height) }
        /// 소속 — 가운데를 품는 경계 중 가장 작은 것(같은 면적이면 경계 목록에서 앞선 것 — `min(by:)` 는 처음 만난 최소를 낸다).
        func owner(_ box: CGRect) -> String? {
            let r = top(box), mid = CGPoint(x: r.midX, y: r.midY)
            return frames.filter { $0.rect.contains(mid) }.min { $0.w * $0.h < $1.w * $1.h }?.id
        }
        var out: [DrawnText] = []
        var cur: (piece: Piece, box: CGRect, text: String, end: CGFloat, tracking: CGFloat, owner: String?)?
        func flush() {
            guard let c = cur else { return }
            cur = nil
            let t = c.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !t.isEmpty else { return }
            out.append(DrawnText(text: t, rect: top(c.box), font: c.piece.font.name, size: c.piece.size, weight: c.piece.font.weight,
                                 color: c.piece.color, element: c.owner))
        }
        // 조각마다 소속을 먼저 정하고 같은 소속끼리만 잇는다 — 붙어 선 형제 요소의 같은 꼴 글이 한 줄로 합쳐져 한쪽에 붙지 않게(둘 다 nil 이면 잇는다)
        for (i, p) in pieces.enumerated() {
            let o = owner(p.box)
            if let c = cur, c.owner == o, abs(c.piece.baseline - p.baseline) <= 0.5, abs(c.piece.size - p.size) < 0.01, c.piece.color == p.color,
               p.start >= c.end - 1, p.start - c.end - c.tracking <= p.size * 0.6 {
                // 그리지 않은 공백 — 벌림만 남은 자리(양쪽 끝에 그린 공백이 있으면 그것이 그 자리다). 벌림에서 앞 조각의 자간(`Tc`)을 뺀다 —
                // 그리지 않은 공백 낱도 자간을 받는다. 0.15 em 근거(실측 · 13 pt 시스템 글꼴): 그리지 않은 공백 0.275 em(SF 공백 0.281 em + Tc) ⟂
                // 붙어 그린 조각 사이(대체 경계 · 커닝) 0.001 em · 간격 0 으로 붙여 놓은 글자 조각 0.02–0.05 em — 둘 사이.
                let gap = p.start - c.end - c.tracking >= p.size * 0.15 && c.text.last?.isWhitespace == false && text[i].first?.isWhitespace == false
                cur = (c.piece, c.box.union(p.box), c.text + (gap ? " " : "") + text[i], p.end, p.tracking, o)
            } else {
                flush()
                cur = (p, p.box, text[i], p.end, p.tracking, o)
            }
        }
        flush()
        return out
    }

    // MARK: 읽은 조각

    /// 글 보이기 연산 하나 — 쪽 좌표(아래 원점).
    struct Piece {
        var box: CGRect
        var baseline: CGFloat
        var start: CGFloat, end: CGFloat
        var font: Font
        var size: Double
        var color: String?
        /// 글자마다 더한 자간(`Tc` — 쪽 좌표 · 그리지 않은 공백의 벌림에서 뺀다)
        var tracking: CGFloat = 0
    }

    /// 채운 면 하나 — 쪽 좌표(아래 원점).
    struct Fill {
        var box: CGRect
        /// sRGB 성분 넷(0–1) — 무늬 · 모르는 공간은 nil
        var rgba: [CGFloat]?
        var radius: Double
        func matches(_ r: CGRect, height: CGFloat) -> Bool {
            let top = height - box.maxY
            return abs(box.minX - r.minX) <= 0.5 && abs(top - r.minY) <= 0.5 && abs(box.width - r.width) <= 0.5 && abs(box.height - r.height) <= 0.5
        }
    }

    /// 글꼴 하나 — 이름 · 굵기 · 진행 폭(1/1000 글꼴 단위) · 올림 · 내림.
    struct Font {
        var name: String
        var weight: Int
        var bytesPerCode: Int
        var widths: [Int: CGFloat]
        var defaultWidth: CGFloat
        var ascent: CGFloat, descent: CGFloat

        func width(_ code: Int) -> CGFloat { widths[code] ?? defaultWidth }

        static let unknown = Font(name: "", weight: 400, bytesPerCode: 1, widths: [:], defaultWidth: 500, ascent: 800, descent: -200)

        init(name: String, weight: Int, bytesPerCode: Int, widths: [Int: CGFloat], defaultWidth: CGFloat, ascent: CGFloat, descent: CGFloat) {
            self.name = name; self.weight = weight; self.bytesPerCode = bytesPerCode; self.widths = widths; self.defaultWidth = defaultWidth
            self.ascent = ascent; self.descent = descent
        }

        /// 글꼴 사전(`/Type /Font`) — 단순 글꼴(`FirstChar` · `Widths`) ⟂ 합성 글꼴(`Type0` — 자손의 `W` · `DW` · 두 바이트 부호).
        init(_ dict: CGPDFDictionaryRef) {
            let base = Self.name(dict, "BaseFont") ?? ""
            var widths: [Int: CGFloat] = [:]
            var dw: CGFloat = 0
            var descriptor: CGPDFDictionaryRef?
            var bytes = 1
            if Self.name(dict, "Subtype") == "Type0" {
                bytes = 2
                var kids: CGPDFArrayRef?
                var kid: CGPDFDictionaryRef?
                if CGPDFDictionaryGetArray(dict, "DescendantFonts", &kids), let kids, CGPDFArrayGetDictionary(kids, 0, &kid), let kid {
                    dw = Self.number(kid, "DW") ?? 1000
                    var w: CGPDFArrayRef?
                    if CGPDFDictionaryGetArray(kid, "W", &w), let w { widths = Self.cidWidths(w) }
                    CGPDFDictionaryGetDictionary(kid, "FontDescriptor", &descriptor)
                }
            } else {
                let first = Int(Self.number(dict, "FirstChar") ?? 0)
                var w: CGPDFArrayRef?
                if CGPDFDictionaryGetArray(dict, "Widths", &w), let w {
                    for i in 0..<CGPDFArrayGetCount(w) { var v: CGPDFReal = 0; if CGPDFArrayGetNumber(w, i, &v) { widths[first + i] = v } }
                }
                CGPDFDictionaryGetDictionary(dict, "FontDescriptor", &descriptor)
                dw = descriptor.flatMap { Self.number($0, "MissingWidth") } ?? 0
            }
            let ascent = descriptor.flatMap { Self.number($0, "Ascent") } ?? 800
            let descent = descriptor.flatMap { Self.number($0, "Descent") } ?? -200
            let declared = descriptor.flatMap { Self.number($0, "FontWeight") }.map { Int($0) }
            self.init(name: Self.display(base), weight: declared ?? Self.weight(base), bytesPerCode: bytes, widths: widths, defaultWidth: dw,
                      ascent: ascent, descent: descent)
        }

        /// 보이는 이름 — 묶음 표지(`ABCDEF+`)와 가변 인스턴스 꼬리(`_wdth…` 처럼 `_` 뒤)를 걷는다.
        static func display(_ base: String) -> String {
            var s = Substring(base)
            if let plus = s.firstIndex(of: "+"), s.distance(from: s.startIndex, to: plus) == 6, s[..<plus].allSatisfy({ $0.isUppercase && $0.isASCII }) {
                s = s[s.index(after: plus)...]
            }
            if let bar = s.firstIndex(of: "_") { s = s[..<bar] }
            return String(s)
        }

        /// 굵기 — 이름의 굵기 축 값(`wght` 뒤의 16진 · 16.16 고정소수) ⟂ 이름 꼬리의 낱말 ⟂ 400.
        static func weight(_ base: String) -> Int {
            if let r = base.range(of: "wght") {
                let hex = base[r.upperBound...].prefix { $0.isHexDigit }
                if !hex.isEmpty, let v = Int(hex, radix: 16) { return min(1000, max(1, Int((Double(v) / 65536).rounded()))) }
            }
            let style = display(base).split(separator: "-").last.map { $0.lowercased() } ?? ""
            let words: [(String, Int)] = [("extralight", 200), ("ultralight", 200), ("semibold", 600), ("demibold", 600), ("extrabold", 800),
                                          ("ultrabold", 800), ("thin", 100), ("light", 300), ("medium", 500), ("bold", 700), ("heavy", 800),
                                          ("black", 900)]
            return words.first { style.contains($0.0) }?.1 ?? 400
        }

        static func cidWidths(_ w: CGPDFArrayRef) -> [Int: CGFloat] {
            var out: [Int: CGFloat] = [:]
            var i = 0
            let n = CGPDFArrayGetCount(w)
            while i < n {
                var first: CGPDFInteger = 0
                guard CGPDFArrayGetInteger(w, i, &first) else { break }
                var list: CGPDFArrayRef?
                if CGPDFArrayGetArray(w, i + 1, &list), let list {
                    for k in 0..<CGPDFArrayGetCount(list) { var v: CGPDFReal = 0; if CGPDFArrayGetNumber(list, k, &v) { out[first + k] = v } }
                    i += 2
                } else {
                    var last: CGPDFInteger = 0
                    var v: CGPDFReal = 0
                    guard CGPDFArrayGetInteger(w, i + 1, &last), CGPDFArrayGetNumber(w, i + 2, &v), last >= first, last - first < 65536 else { break }
                    for c in first...last { out[c] = v }
                    i += 3
                }
            }
            return out
        }

        static func name(_ d: CGPDFDictionaryRef, _ key: String) -> String? {
            var p: UnsafePointer<CChar>?
            return CGPDFDictionaryGetName(d, key, &p) ? p.map { String(cString: $0) } : nil
        }
        static func number(_ d: CGPDFDictionaryRef, _ key: String) -> CGFloat? {
            var v: CGPDFReal = 0
            return CGPDFDictionaryGetNumber(d, key, &v) ? v : nil
        }
    }
}

#endif
