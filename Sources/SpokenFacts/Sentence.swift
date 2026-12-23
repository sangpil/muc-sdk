import Foundation

/// 글자의 차례로 본 문장 — 돈과 사람을 읽는 두 손이 같은 자리에서 문장을 끊는다.
enum Sentence {
    /// 문장이 끝나는 글자인가 — 마침표 · 느낌표 · 물음표 · 줄바꿈. 소수점은 문장을 끊지 않는다.
    static func ends(_ c: [Character], _ k: Int) -> Bool {
        guard ".!?".contains(c[k]) || c[k].isNewline else { return false }
        return !(c[k] == "." && k > 0 && NumeralLetters.isArabic(c[k - 1]) && k + 1 < c.count && NumeralLetters.isArabic(c[k + 1]))
    }
}
