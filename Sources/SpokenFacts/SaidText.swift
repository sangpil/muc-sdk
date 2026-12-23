import Foundation

/// 글자의 차례로 본 문장 — 돈과 사람을 읽는 두 손이 같은 자리에서 문장을 끊는다.
enum Sentence {
    /// 문장이 끝나는 글자인가 — 마침표 · 느낌표 · 물음표 · 줄바꿈. 소수점은 문장을 끊지 않는다.
    static func ends(_ c: [Character], _ k: Int) -> Bool {
        guard ".!?".contains(c[k]) || c[k].isNewline else { return false }
        return !(c[k] == "." && k > 0 && NumeralLetters.isArabic(c[k - 1]) && k + 1 < c.count && NumeralLetters.isArabic(c[k + 1]))
    }
}

/// 한글 음절의 받침.
enum Hangul {
    /// 받침의 차례(없으면 0) — 한글 음절이 아니면 nil.
    static func final(_ c: Character) -> Int? {
        guard let v = c.unicodeScalars.first?.value, (0xAC00...0xD7A3).contains(v) else { return nil }
        return Int(v - 0xAC00) % 28
    }
    static func hasFinal(_ c: Character) -> Bool { final(c) ?? 0 != 0 }
    /// 낱말을 이루는 글자인가 — 홀로 선 자모(「ㅋㅋ」) · 그림 글자 · 부호는 아니다.
    static func isWord(_ c: Character) -> Bool {
        guard c.isLetter || c.isNumber, let v = c.unicodeScalars.first?.value else { return false }
        return !(0x3131...0x318E).contains(v)
    }
}
