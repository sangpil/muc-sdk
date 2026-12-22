#if os(macOS)
import CoreGraphics
import Foundation

// MARK: 내용 흐름 걷기

/// 쪽 하나의 내용 흐름을 걷는 상태 — 그래픽 상태 더미 · 글 상태 · 지금 경로 · 읽은 조각과 면.
final class PageWalk {
    struct State {
        var ctm: CGAffineTransform = .identity
        var space: CGColorSpace? = CGColorSpace(name: CGColorSpace.genericGrayGamma2_2)
        var components: [CGFloat] = [0]
        var pattern = false
        var alpha: CGFloat = 1
        /// 이 양식에 들어올 때의 불투명도 — `gs` 의 `ca` 는 대입이라 그 위에 곱한다(양식 밖이면 1)
        var groupAlpha: CGFloat = 1
        var font: DrawnMarks.Font = .unknown
        var fontSize: CGFloat = 0
        var charSpacing: CGFloat = 0, wordSpacing: CGFloat = 0, hScale: CGFloat = 1, leading: CGFloat = 0, rise: CGFloat = 0
    }

    let height: CGFloat
    var state = State()
    var saved: [State] = []
    var tm: CGAffineTransform = .identity, tlm: CGAffineTransform = .identity
    /// 지금 경로의 점(쪽 좌표 — 제어점 포함 · 상자를 잰다) · 곡선 위의 점(선분 · 곡선의 끝 — 모서리를 잰다) · 곡선 수
    var path: [CGPoint] = []
    var ends: [CGPoint] = []
    var curves = 0
    var streams: [CGPDFContentStreamRef] = []
    var fonts: [CGPDFDictionaryRef: DrawnMarks.Font] = [:]
    var pieces: [DrawnMarks.Piece] = []
    /// 조각마다 그린 글자의 진행 폭 가운데(쪽 좌표 · `pieces` 와 같은 차례 — 공백 낱을 편다)
    var glyphs: [[CGPoint]] = []
    var fills: [DrawnMarks.Fill] = []
    /// 겹친 양식의 깊이 — 스스로를 부르는 양식에서 멈춘다
    var depth = 0

    init(height: CGFloat) { self.height = height }

    func scan(_ page: CGPDFPage) {
        let cs = CGPDFContentStreamCreateWithPage(page)
        run(cs)
        CGPDFContentStreamRelease(cs)
    }

    private func run(_ cs: CGPDFContentStreamRef) {
        streams.append(cs)
        defer { streams.removeLast() }
        let scanner = CGPDFScannerCreate(cs, Self.table, Unmanaged.passUnretained(self).toOpaque())
        CGPDFScannerScan(scanner)
        CGPDFScannerRelease(scanner)
    }

    private func resource(_ kind: String, _ name: String) -> CGPDFObjectRef? {
        guard let cs = streams.last else { return nil }
        return CGPDFContentStreamGetResource(cs, kind, name)
    }

    // MARK: 색

    var fillColor: String? { fillRGBA.map(Self.hex) }

    /// 지금 채움 색 — sRGB 성분 넷(빨강 · 초록 · 파랑 · 불투명도 · 0–1). 무늬 · 모르는 공간은 nil.
    var fillRGBA: [CGFloat]? {
        guard !state.pattern, let space = state.space, space.numberOfComponents == state.components.count else { return nil }
        guard let color = CGColor(colorSpace: space, components: state.components + [state.alpha]) else { return nil }
        guard let srgb = CGColorSpace(name: CGColorSpace.sRGB), let c = color.converted(to: srgb, intent: .defaultIntent, options: nil),
              let v = c.components, v.count == 4 else { return nil }
        return v.map { min(1, max(0, $0)) }
    }

    static func hex(_ v: [CGFloat]) -> String {
        let b = v.map { Int((min(1, max(0, $0)) * 255).rounded()) }
        let rgb = String(format: "#%02x%02x%02x", b[0], b[1], b[2])
        return b[3] == 255 ? rgb : rgb + String(format: "%02x", b[3])
    }

    func setSpace(_ name: String) {
        state.pattern = false
        switch name {
        case "DeviceGray", "G": state.space = CGColorSpace(name: CGColorSpace.genericGrayGamma2_2); state.components = [0]
        case "DeviceRGB", "RGB": state.space = CGColorSpace(name: CGColorSpace.sRGB); state.components = [0, 0, 0]
        case "DeviceCMYK", "CMYK": state.space = CGColorSpace(name: CGColorSpace.genericCMYK); state.components = [0, 0, 0, 1]
        case "Pattern": state.pattern = true; state.space = nil
        default:
            state.space = nil
            guard let obj = resource("ColorSpace", name) else { return }
            var arr: CGPDFArrayRef?
            var direct: UnsafePointer<CChar>?
            if CGPDFObjectGetValue(obj, .name, &direct), let direct { setSpace(String(cString: direct)); return }
            guard CGPDFObjectGetValue(obj, .array, &arr), let arr else { return }
            var family: UnsafePointer<CChar>?
            guard CGPDFArrayGetName(arr, 0, &family), let family else { return }
            switch String(cString: family) {
            case "ICCBased":
                var stream: CGPDFStreamRef?
                var format = CGPDFDataFormat.raw
                if CGPDFArrayGetStream(arr, 1, &stream), let stream, let data = CGPDFStreamCopyData(stream, &format), format == .raw {
                    state.space = CGColorSpace(iccData: data)
                }
            case "Pattern": state.pattern = true
            case "DeviceRGB", "CalRGB": state.space = CGColorSpace(name: CGColorSpace.sRGB)
            case "DeviceGray", "CalGray": state.space = CGColorSpace(name: CGColorSpace.genericGrayGamma2_2)
            default: break
            }
            state.components = Array(repeating: 0, count: state.space?.numberOfComponents ?? 0)
        }
    }

    func setGState(_ name: String) {
        guard let obj = resource("ExtGState", name) else { return }
        var d: CGPDFDictionaryRef?
        guard CGPDFObjectGetValue(obj, .dictionary, &d), let d else { return }
        var ca: CGPDFReal = 1
        if CGPDFDictionaryGetNumber(d, "ca", &ca) { state.alpha = state.groupAlpha * ca }
    }

    // MARK: 글

    func setFont(_ name: String, size: CGFloat) {
        state.fontSize = size
        guard let obj = resource("Font", name) else { state.font = .unknown; return }
        var d: CGPDFDictionaryRef?
        guard CGPDFObjectGetValue(obj, .dictionary, &d), let d else { state.font = .unknown; return }
        let key = d
        if let f = fonts[key] { state.font = f; return }
        let f = DrawnMarks.Font(d)
        fonts[key] = f
        state.font = f
    }

    /// 글 보이기 — 글자열(바이트)과 TJ 의 수(1/1000 글자 크기만큼 왼쪽으로)를 차례로.
    func show(_ parts: [ShowPart]) {
        let f = state.font
        let fs = state.fontSize, th = state.hScale
        let start = tm
        let m = start.concatenating(state.ctm)
        let lo = f.descent / 1000 * fs + state.rise, hi = f.ascent / 1000 * fs + state.rise
        var advance: CGFloat = 0
        var points: [CGPoint] = []
        for part in parts {
            switch part {
            case .adjust(let n): advance -= n / 1000 * fs * th
            case .bytes(let bytes):
                var i = 0
                while i + f.bytesPerCode <= bytes.count {
                    var code = 0
                    for k in 0..<f.bytesPerCode { code = code << 8 | Int(bytes[i + k]) }
                    let word = f.bytesPerCode == 1 && code == 32 ? state.wordSpacing : 0
                    let w = f.width(code) / 1000 * fs * th
                    points.append(CGPoint(x: advance + w / 2, y: (lo + hi) / 2).applying(m))
                    advance += w + (state.charSpacing + word) * th
                    i += f.bytesPerCode
                }
            }
        }
        tm = CGAffineTransform(translationX: advance, y: 0).concatenating(tm)
        let corners = [CGPoint(x: 0, y: lo), CGPoint(x: advance, y: lo), CGPoint(x: 0, y: hi), CGPoint(x: advance, y: hi)].map { $0.applying(m) }
        let origin = CGPoint(x: 0, y: state.rise).applying(m), end = CGPoint(x: advance, y: state.rise).applying(m)
        let size = Double(fs * (m.c * m.c + m.d * m.d).squareRoot())
        pieces.append(DrawnMarks.Piece(box: Self.bounds(corners), baseline: origin.y, start: min(origin.x, end.x), end: max(origin.x, end.x),
                                       font: f, size: size, color: fillColor,
                                       tracking: state.charSpacing * th * (m.a * m.a + m.b * m.b).squareRoot()))
        glyphs.append(points)
    }

    enum ShowPart { case bytes([UInt8]), adjust(CGFloat) }

    func nextLine(_ tx: CGFloat, _ ty: CGFloat) {
        tlm = CGAffineTransform(translationX: tx, y: ty).concatenating(tlm)
        tm = tlm
    }

    // MARK: 경로

    /// 경로에 점 하나 — `end` = 곡선 위의 점(제어점이 아니다).
    func add(_ p: CGPoint, end: Bool = true) {
        let q = p.applying(state.ctm)
        path.append(q)
        if end { ends.append(q) }
    }

    func clearPath() { path.removeAll(); ends.removeAll(); curves = 0 }

    func fill() {
        defer { clearPath() }
        guard path.count >= 3 else { return }
        let box = Self.bounds(path)
        guard box.width > 0, box.height > 0 else { return }
        fills.append(DrawnMarks.Fill(box: box, rgba: fillRGBA, radius: Double(radius(box))))
    }

    /// 모서리 반경 — 위 변 위의 곡선 위 점 중 가장 왼쪽이 모서리에서 떨어진 거리(곧은 선의 시작) · 모서리마다 곡선 셋 이상이면 연속 곡률.
    func radius(_ box: CGRect) -> CGFloat {
        guard curves > 0 else { return 0 }
        let onTop = ends.filter { abs($0.y - box.maxY) <= 0.01 }.map(\.x)
        guard let left = onTop.min() else { return 0 }
        let extent = max(0, left - box.minX)
        let r = curves >= 12 ? extent / CGFloat(DrawnMarks.continuousExtent) : extent
        return min(r, min(box.width, box.height) / 2)
    }

    static func bounds(_ points: [CGPoint]) -> CGRect {
        guard let first = points.first else { return .null }
        var minX = first.x, maxX = first.x, minY = first.y, maxY = first.y
        for p in points.dropFirst() { minX = min(minX, p.x); maxX = max(maxX, p.x); minY = min(minY, p.y); maxY = max(maxY, p.y) }
        return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }

    // MARK: 양식

    func form(_ name: String) {
        guard depth < 32, let obj = resource("XObject", name) else { return }
        var stream: CGPDFStreamRef?
        guard CGPDFObjectGetValue(obj, .stream, &stream), let stream, let dict = CGPDFStreamGetDictionary(stream) else { return }
        guard DrawnMarks.Font.name(dict, "Subtype") == "Form" else { return }
        var matrix: CGPDFArrayRef?
        var m = CGAffineTransform.identity
        if CGPDFDictionaryGetArray(dict, "Matrix", &matrix), let matrix, CGPDFArrayGetCount(matrix) == 6 {
            var v = [CGPDFReal](repeating: 0, count: 6)
            for i in 0..<6 { CGPDFArrayGetNumber(matrix, i, &v[i]) }
            m = CGAffineTransform(a: v[0], b: v[1], c: v[2], d: v[3], tx: v[4], ty: v[5])
        }
        var resources: CGPDFDictionaryRef?
        CGPDFDictionaryGetDictionary(dict, "Resources", &resources)
        guard let parent = streams.last else { return }
        // 자원이 없는 양식은 제 사전으로 세운다 — 찾는 이름이 없으면 부모의 자원으로 간다
        let cs = CGPDFContentStreamCreateWithStream(stream, resources ?? dict, parent)
        saved.append(state)
        let (savedTM, savedTLM, savedPath, savedEnds, savedCurves) = (tm, tlm, path, ends, curves)
        state.ctm = m.concatenating(state.ctm)
        state.groupAlpha = state.alpha
        depth += 1
        run(cs)
        depth -= 1
        CGPDFContentStreamRelease(cs)
        state = saved.removeLast()
        (tm, tlm, path, ends, curves) = (savedTM, savedTLM, savedPath, savedEnds, savedCurves)
    }

    // MARK: 연산자 표

    nonisolated(unsafe) static let table: CGPDFOperatorTableRef = {
        let t = CGPDFOperatorTableCreate()!
        func on(_ op: String, _ body: @escaping CGPDFOperatorCallback) { CGPDFOperatorTableSetCallback(t, op, body) }
        on("q") { _, i in let w = PageWalk.of(i); w.saved.append(w.state) }
        on("Q") { _, i in let w = PageWalk.of(i); if let s = w.saved.popLast() { w.state = s } }
        on("cm") { s, i in let w = PageWalk.of(i); if let m = PageWalk.matrix(s) { w.state.ctm = m.concatenating(w.state.ctm) } }
        on("gs") { s, i in if let n = PageWalk.popName(s) { PageWalk.of(i).setGState(n) } }
        on("cs") { s, i in if let n = PageWalk.popName(s) { PageWalk.of(i).setSpace(n) } }
        let sc: CGPDFOperatorCallback = { s, i in
            // 지금 색 공간의 성분 수만큼만 꺼낸다 — 빈 더미에서 꺼내면 CoreGraphics 가 「stack underflow」를 남기고 stderr 에
            // 「CoreGraphics PDF has logged an error」 한 줄을 찍는다. 무늬 · 모르는 공간은 꺼내지 않는다(색 nil — 연산자마다 제 수만 꺼내므로 남은 것이 다른 연산자의 값을 흐리지 않는다).
            let w = PageWalk.of(i)
            guard !w.state.pattern, let n = w.state.space?.numberOfComponents else { return }
            if let v = PageWalk.numbers(s, n) { w.state.components = v } else { w.state.pattern = true }
        }
        on("sc", sc); on("scn", sc)
        on("g") { s, i in let w = PageWalk.of(i); let v = PageWalk.numbers(s, 1); w.setSpace("DeviceGray"); if let v { w.state.components = v } }
        on("rg") { s, i in let w = PageWalk.of(i); let v = PageWalk.numbers(s, 3); w.setSpace("DeviceRGB"); if let v { w.state.components = v } }
        on("k") { s, i in let w = PageWalk.of(i); let v = PageWalk.numbers(s, 4); w.setSpace("DeviceCMYK"); if let v { w.state.components = v } }
        on("BT") { _, i in let w = PageWalk.of(i); w.tm = .identity; w.tlm = .identity }
        on("Tf") { s, i in
            var size: CGPDFReal = 0
            guard CGPDFScannerPopNumber(s, &size), let n = PageWalk.popName(s) else { return }
            PageWalk.of(i).setFont(n, size: size)
        }
        on("Tc") { s, i in if let v = PageWalk.numbers(s, 1) { PageWalk.of(i).state.charSpacing = v[0] } }
        on("Tw") { s, i in if let v = PageWalk.numbers(s, 1) { PageWalk.of(i).state.wordSpacing = v[0] } }
        on("Tz") { s, i in if let v = PageWalk.numbers(s, 1) { PageWalk.of(i).state.hScale = v[0] / 100 } }
        on("TL") { s, i in if let v = PageWalk.numbers(s, 1) { PageWalk.of(i).state.leading = v[0] } }
        on("Ts") { s, i in if let v = PageWalk.numbers(s, 1) { PageWalk.of(i).state.rise = v[0] } }
        on("Tm") { s, i in let w = PageWalk.of(i); if let m = PageWalk.matrix(s) { w.tm = m; w.tlm = m } }
        on("Td") { s, i in if let v = PageWalk.numbers(s, 2) { PageWalk.of(i).nextLine(v[0], v[1]) } }
        on("TD") { s, i in if let v = PageWalk.numbers(s, 2) { let w = PageWalk.of(i); w.state.leading = -v[1]; w.nextLine(v[0], v[1]) } }
        on("T*") { _, i in let w = PageWalk.of(i); w.nextLine(0, -w.state.leading) }
        on("Tj") { s, i in if let b = PageWalk.popBytes(s) { PageWalk.of(i).show([.bytes(b)]) } }
        on("'") { s, i in
            let w = PageWalk.of(i)
            w.nextLine(0, -w.state.leading)
            if let b = PageWalk.popBytes(s) { w.show([.bytes(b)]) }
        }
        on("\"") { s, i in
            let w = PageWalk.of(i)
            let b = PageWalk.popBytes(s)
            if let v = PageWalk.numbers(s, 2) { w.state.wordSpacing = v[0]; w.state.charSpacing = v[1] }
            w.nextLine(0, -w.state.leading)
            if let b { w.show([.bytes(b)]) }
        }
        on("TJ") { s, i in
            var arr: CGPDFArrayRef?
            guard CGPDFScannerPopArray(s, &arr), let arr else { return }
            var parts: [ShowPart] = []
            for k in 0..<CGPDFArrayGetCount(arr) {
                var str: CGPDFStringRef?
                var n: CGPDFReal = 0
                if CGPDFArrayGetString(arr, k, &str), let str { parts.append(.bytes(PageWalk.bytes(str))) } else if CGPDFArrayGetNumber(arr, k, &n) { parts.append(.adjust(n)) }
            }
            PageWalk.of(i).show(parts)
        }
        on("m") { s, i in if let v = PageWalk.numbers(s, 2) { PageWalk.of(i).add(CGPoint(x: v[0], y: v[1])) } }
        on("l") { s, i in if let v = PageWalk.numbers(s, 2) { PageWalk.of(i).add(CGPoint(x: v[0], y: v[1])) } }
        on("c") { s, i in
            guard let v = PageWalk.numbers(s, 6) else { return }
            let w = PageWalk.of(i)
            w.add(CGPoint(x: v[0], y: v[1]), end: false); w.add(CGPoint(x: v[2], y: v[3]), end: false); w.add(CGPoint(x: v[4], y: v[5])); w.curves += 1
        }
        let short: CGPDFOperatorCallback = { s, i in
            guard let v = PageWalk.numbers(s, 4) else { return }
            let w = PageWalk.of(i)
            w.add(CGPoint(x: v[0], y: v[1]), end: false); w.add(CGPoint(x: v[2], y: v[3])); w.curves += 1
        }
        on("v", short); on("y", short)
        on("re") { s, i in
            guard let v = PageWalk.numbers(s, 4) else { return }
            let w = PageWalk.of(i)
            for p in [(v[0], v[1]), (v[0] + v[2], v[1]), (v[0] + v[2], v[1] + v[3]), (v[0], v[1] + v[3])] { w.add(CGPoint(x: p.0, y: p.1)) }
        }
        let fill: CGPDFOperatorCallback = { _, i in PageWalk.of(i).fill() }
        for op in ["f", "F", "f*", "B", "B*", "b", "b*"] { on(op, fill) }
        let drop: CGPDFOperatorCallback = { _, i in PageWalk.of(i).clearPath() }
        for op in ["n", "S", "s"] { on(op, drop) }
        on("Do") { s, i in if let n = PageWalk.popName(s) { PageWalk.of(i).form(n) } }
        return t
    }()

    static func of(_ info: UnsafeMutableRawPointer?) -> PageWalk { Unmanaged<PageWalk>.fromOpaque(info!).takeUnretainedValue() }

    static func popName(_ s: CGPDFScannerRef) -> String? {
        var p: UnsafePointer<CChar>?
        return CGPDFScannerPopName(s, &p) ? p.map { String(cString: $0) } : nil
    }

    /// 수 n 개(뒤에서부터 꺼내 차례대로 돌려준다).
    static func numbers(_ s: CGPDFScannerRef, _ n: Int) -> [CGFloat]? {
        var v = [CGFloat](repeating: 0, count: n)
        for k in stride(from: n - 1, through: 0, by: -1) {
            var x: CGPDFReal = 0
            guard CGPDFScannerPopNumber(s, &x) else { return nil }
            v[k] = x
        }
        return v
    }

    static func matrix(_ s: CGPDFScannerRef) -> CGAffineTransform? {
        numbers(s, 6).map { CGAffineTransform(a: $0[0], b: $0[1], c: $0[2], d: $0[3], tx: $0[4], ty: $0[5]) }
    }

    static func popBytes(_ s: CGPDFScannerRef) -> [UInt8]? {
        var str: CGPDFStringRef?
        return CGPDFScannerPopString(s, &str) ? str.map(bytes) : nil
    }

    static func bytes(_ str: CGPDFStringRef) -> [UInt8] {
        guard let p = CGPDFStringGetBytePtr(str) else { return [] }
        return Array(UnsafeBufferPointer(start: p, count: CGPDFStringGetLength(str)))
    }
}
#endif
