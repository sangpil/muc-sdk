import Foundation
import Testing
@testable import SpokenTime

// 아무 글이나 — 때 · 토씨 · 풀이말을 뒤섞은, 말이 안 되는 글에서도 멈추지 않는다. 낱말은 모두 지은 것이다.

@Suite struct AnyTextTests {
    /// 같은 씨앗이면 늘 같은 글이다.
    struct Dice: RandomNumberGenerator {
        var state: UInt64
        mutating func next() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            return z ^ (z >> 31)
        }
    }

    static let times = ["오늘", "어제", "그저께", "내일", "모레", "작년", "내년", "올해", "2085년", "85년", "3월", "5월", "12월", "지난달", "다음 달", "3월 2일", "14일", "2월 29일", "2085/3/5", "삼월 오일", "월말", "토요일", "주말", "지난주", "다음 주 월요일", "2주 전 금요일",
                        "사흘 뒤", "두 달 전", "이틀 있다가", "사흘 먼저", "이튿날", "그해 여름", "그날", "그때", "며칠 전", "스무 살 때", "고3 때", "결혼하고", "이사한 뒤", "20대", "봄", "지난겨울", "추석", "새해 첫날"]
    static let after = ["", "", "", "에", "에는", "은", "는", "이", "의", "도", "부터", "까지", "쯤", " 말고", "보다", "처럼", "이었는데", "이나", "하고", ",", " 대신", "에 대해", "마다", "~", "이라"]
    static let words = ["친구와", "동생이", "우리는", "회의가", "마감이", "잔치를", "섬에서", "어제오늘", "대회", "처음", "아니", "계획보다", "주문", "두", "이", "사", "십", "만", "갔다", "만났고", "헤어졌다", "이사했는데", "산", "먹을", "쉬고", "봤는데", "없는 듯", "했을 때", "갈 거다", "가면", "만나자", "떠나던",
                        ".", ",", "?", "…", "「", "\n", "  ", "😀", "e\u{301}", "\u{1100}", "\u{200B}", "12:30", "0", "99999999999999999999"]

    /// 때 넷까지에 다른 말을 섞은 글 — 구간은 첫 날이 끝 날보다 늦지 않고, 풀어 쓴 글(NFD)도 같은 답이다.
    @Test(arguments: [1, 2, 3, 4] as [UInt64]) func neverStops(_ seed: UInt64) {
        var dice = Dice(state: seed)
        for n in 0..<80 {
            let s = (0..<Int.random(in: 1...8, using: &dice)).map { _ in
                Bool.random(using: &dice) ? Self.times.randomElement(using: &dice)! + Self.after.randomElement(using: &dice)! : Self.words.randomElement(using: &dice)!
            }.joined(separator: Int.random(in: 0..<12, using: &dice) == 0 ? "" : " ")
            let context = contexts[n % 4 == 0 ? "full" : "none"]!, way: SpokenReading.Direction = n % 2 == 0 ? .past : .future
            let reading = SpokenReading.read(s, now: day("2040-10-10"), zone: zone, context: context, direction: way)
            if case .span(let x) = reading { #expect(x.from <= x.to, "\(s.debugDescription)") }
            let loose = SpokenReading.read(s.decomposedStringWithCanonicalMapping, now: day("2040-10-10"), zone: zone, context: context, direction: way)
            #expect(answer(loose) == answer(reading), "\(s.debugDescription)")
        }
    }
}
