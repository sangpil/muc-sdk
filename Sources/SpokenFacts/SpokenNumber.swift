import Foundation
import SpokenBase

/// 수 낱말 하나를 수로 — 세는 말(우리말 수)과 한자어 수. 문장이 아니라 낱말 하나를 받는다.
public enum SpokenNumber {
    /// 세는 말 → 수(「한 · 둘 · 스무 · 서른한」). 1 … 99 · 그 밖의 글은 nil.
    public static func native(_ word: String) -> Int? { NumberWords.shared.native(word.precomposedStringWithCanonicalMapping) }

    /// 한자어 수 → 수(「이 · 십이 · 이천이십육 · 삼만」). 자리의 차례가 어긋나거나(「이삼」 · 「십백」) 다른 글자가 들면 nil.
    public static func sino(_ word: String) -> Int? {
        let c = Array(word.precomposedStringWithCanonicalMapping)
        guard c.allSatisfy(NumeralLetters.shared.isLetter), let tokens = NumeralLetters.shared.tokens(c[...]) else { return nil }
        var stack = NumeralStack()
        return stack.push(tokens) ? stack.literal.map { Int($0) } : nil
    }
}
