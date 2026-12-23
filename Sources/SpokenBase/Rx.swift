import Foundation

/// 정규식 손 — 꼴이 서지 않으면 맞지 않은 것으로 친다(꼴은 자원 시험이 미리 짓는다). 지은 꼴은 한 번만 짓고 든다(꼴 글자가 열쇠 · 자물쇠 하나).
package enum Rx {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var built: [Key: NSRegularExpression] = [:]
    /// 꼴 글자의 열쇠 — 흩는 값은 길이와 끝 글자들만으로(꼴이 길어 글자를 다 훑으면 맞추는 것보다 오래 걸린다 · 같음은 글자 그대로).
    private struct Key: Hashable {
        let pattern: String
        static func == (a: Key, b: Key) -> Bool { a.pattern.utf8.count == b.pattern.utf8.count && a.pattern == b.pattern }
        func hash(into h: inout Hasher) {
            h.combine(pattern.utf8.count)
            for b in pattern.utf8.suffix(12) { h.combine(b) }
        }
    }
    /// `key` = 든 꼴의 열쇠 — 푼 꼴(NFD)은 머리표를 단 열쇠로 든다(Swift 글자의 같음은 정준 같음이라 NFC · NFD 꼴이 한 열쇠로 겹친다).
    package static func regex(_ p: String, key: String? = nil) -> NSRegularExpression? {
        let k = Key(pattern: key ?? p)
        lock.lock(); defer { lock.unlock() }
        if let r = built[k] { return r }
        guard let r = try? NSRegularExpression(pattern: p) else { return nil }
        built[k] = r
        return r
    }
    package static func first(_ s: String, _ p: String) -> (range: Range<String.Index>, g: [String])? {
        guard let r = regex(p), let m = r.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)),
              let whole = Range(m.range, in: s) else { return nil }
        return (whole, (1..<m.numberOfRanges).map { Range(m.range(at: $0), in: s).map { String(s[$0]) } ?? "" })
    }
    package static func groups(_ s: String, _ p: String) -> [String]? { first(s, p)?.g }
    package static func ints(_ s: String, _ p: String) -> [Int]? {
        guard let r = regex(p), let m = r.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)) else { return nil }
        return (1..<m.numberOfRanges).compactMap { Range(m.range(at: $0), in: s).flatMap { Int(s[$0]) } }
    }
    package static func has(_ s: String, _ p: String) -> Bool { regex(p)?.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)) != nil }
    /// 맞은 자리 모두(앞에서부터 · 겹치지 않게).
    package static func all(_ s: String, _ p: String) -> [Range<String.Index>] {
        guard let r = regex(p) else { return [] }
        return r.matches(in: s, range: NSRange(s.startIndex..., in: s)).compactMap { Range($0.range, in: s) }
    }
    /// `from` 뒤에서 처음 맞은 자리와 묶음 자리 — 앞 글은 뒤돌아보기에만 보인다.
    package static func next(_ s: String, _ p: String, from: String.Index) -> (range: Range<String.Index>, g: [Range<String.Index>?])? {
        guard let r = regex(p), let m = r.firstMatch(in: s, options: .withTransparentBounds, range: NSRange(from..., in: s)),
              let whole = Range(m.range, in: s) else { return nil }
        return (whole, (1..<m.numberOfRanges).map { Range(m.range(at: $0), in: s) })
    }
    /// 자모로 푼 글(NFD)에서 맞추기 — 꼴도 같이 푼다. 받침 하나를 꼴로 잡을 때 쓴다(꼴 안의 음절 묶음 `[…]` 은 풀리면 뜻이 바뀌니 쓰지 않는다).
    /// 푼 글에서 꼴의 음절은 앞머리로도 맞는다(받침이 뒤 자모라 「하」는 「한 · 할」의 앞에도 맞는다) — 음절 하나를 통째로 잡으려면 받침 있는 꼴을 직접 적거나 뒤에 받침 없음을 적는다.
    package static func hasDecomposed(_ s: String, _ p: String) -> Bool {
        let s = s.decomposedStringWithCanonicalMapping, d = p.decomposedStringWithCanonicalMapping
        return regex(d, key: "nfd:" + d)?.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)) != nil
    }
    package static func replacing(_ s: String, _ p: String, with template: String) -> String {
        regex(p)?.stringByReplacingMatches(in: s, range: NSRange(s.startIndex..., in: s), withTemplate: template) ?? s
    }
    /// 낱말이 글자 그대로 든 글인가(꼴을 맞추기 전에 거르는 손 — 바이트로 본다).
    package static func holds(_ s: String, _ word: String) -> Bool {
        var s = s, word = word
        return s.withUTF8 { a in word.withUTF8 { b in memmem(a.baseAddress, a.count, b.baseAddress, b.count) != nil } }
    }
    /// 빈칸 글자들을 하나로 줄인 글 — 이미 하나씩이면 그대로(빈칸일 수 있는 바이트가 없으면 꼴을 돌리지 않는다).
    package static func oneSpace(_ s: String) -> String {
        var s = s, last: UInt8 = 0
        let plain = s.withUTF8 { a in
            a.allSatisfy { b in
                defer { last = b }
                return !((9...13).contains(b) || (b == 32 && last == 32) || b == 0xC2 || (0xE1...0xE3).contains(b))
            }
        }
        return plain ? s : s.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
    }
    /// 빈칸을 뺀 글.
    package static func strip(_ s: String) -> String { s.replacingOccurrences(of: " ", with: "") }
}
