import Foundation
import Testing
@testable import SpokenFacts

// 수 낱말 하나 → 수. 문장은 받지 않는다.

@Suite struct SpokenNumberTests {
    @Test(arguments: [("한", 1), ("하나", 1), ("두", 2), ("석", 3), ("넉", 4), ("열", 10), ("열두", 12), ("스무", 20), ("스물한", 21), ("서른한", 31), ("아흔아홉", 99)] as [(String, Int)])
    func native(_ s: String, _ n: Int) { #expect(SpokenNumber.native(s) == n) }

    @Test(arguments: [("이", 2), ("십", 10), ("십이", 12), ("이십", 20), ("백", 100), ("천이백", 1200), ("이천이십육", 2026), ("삼만", 30_000), ("일억삼천만", 130_000_000), ("일억삼천", 100_003_000)] as [(String, Int)])
    func sino(_ s: String, _ n: Int) { #expect(SpokenNumber.sino(s) == n) }

    @Test func notNumbers() {
        for s in ["", "여름", "열백", "두두", "3"] { #expect(SpokenNumber.native(s) == nil, "\(s)") }
        for s in ["", "이삼", "십백", "만만", "한", "이십개", "3"] { #expect(SpokenNumber.sino(s) == nil, "\(s)") }
    }
}
