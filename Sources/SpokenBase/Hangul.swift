/// 한글 음절의 받침.
package enum Hangul {
    /// 받침의 차례(없으면 0) — 한글 음절이 아니면 nil.
    package static func final(_ c: Character) -> Int? {
        guard let v = c.unicodeScalars.first?.value, (0xAC00...0xD7A3).contains(v) else { return nil }
        return Int(v - 0xAC00) % 28
    }
    package static func hasFinal(_ c: Character) -> Bool { final(c) ?? 0 != 0 }
    /// 낱말을 이루는 글자인가 — 홀로 선 자모(「ㅋㅋ」) · 그림 글자 · 부호는 아니다.
    package static func isWord(_ c: Character) -> Bool {
        guard c.isLetter || c.isNumber, let v = c.unicodeScalars.first?.value else { return false }
        return !(0x3131...0x318E).contains(v)
    }
}
