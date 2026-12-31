import Foundation
import Testing
@testable import SpokenFacts

// 아무 글이나 — 어떤 글에서도 멈추지 않고, 글의 길이보다 빠르게 느려지지 않는다. 낱말은 모두 지은 것이다.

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

    static let bits = ["3", "15", "1,000", "12345", "1.5", "0", "99999999999999999999", "만", "천", "백", "십", "억", "조", "원", "여", "일", "이", "삼", "한", "두", "열", "스무", "한두", "몇", "짜리", "권", "개", "장", "켤레",
                       "에", "을", "이", "가", "주고", "내고", "반값", "반값에", "샀다", "받았다", "냈다", "받고", "사고", "\n", "\r\n", ",", ".", "!", "~", "-", " ", " ", " ", "이모가", "이모", "지훈이랑", "지훈이", "조카한테", "줬다", "친구", "만원 버스",
                       "깎아서", "할인", "쿠폰", "나눠서", "각자", "내 몫은", "총", "빌려줬다", "돌려받았다", "안 샀다", "내가", "민수", "김 대리", "부부", "으로", "반", "퍼센트",
                       "씨", "님", "씨가", "상대는", "서연이다", "매달", "달마다", "한 달에", "씩", "한 번", "월", "랑", "와", "하고", "네", "생일", "😀", "e\u{301}", "\u{1112}\u{1161}\u{11AB}", "\u{1100}", "\u{200B}", "원고료", "12:30", "월세"]

    @Test(arguments: [1, 2, 3, 4] as [UInt64]) func neverStops(_ seed: UInt64) {
        var dice = Dice(state: seed)
        for _ in 0..<150 {
            let s = (0..<Int.random(in: 1...14, using: &dice)).map { _ in Self.bits.randomElement(using: &dice)! }.joined(separator: Bool.random(using: &dice) ? "" : " ")
            let amount = SpokenMoney.amount(s), names = SpokenPeople.names(s), direction = SpokenMoney.direction(s)
            #expect(amount.map { $0 > 0 } ?? true, "\(s.debugDescription)")
            #expect(names.allSatisfy { !$0.isEmpty }, "\(s.debugDescription)")
            _ = SpokenMoney.cadence(s)
            _ = SpokenPeople.names(s, model: ["이모 민수", s, ""])
            // 내 돈이 아니면 어느 쪽으로 움직였는지도 내지 않는다
            let isMine = SpokenMoney.isMine(s)
            #expect(isMine || direction == .unknown, "\(s.debugDescription)")
            // 풀어 쓴 글(NFD)도 같은 답이다
            let loose = s.decomposedStringWithCanonicalMapping
            #expect(SpokenMoney.amount(loose) == amount && SpokenMoney.direction(loose) == direction && SpokenMoney.isMine(loose) == isMine && SpokenPeople.names(loose) == names, "\(s.debugDescription)")
            // 두 칸 띄어 쓴 글도 같은 답이다
            let wide = s.replacingOccurrences(of: " ", with: "  ")
            #expect(SpokenMoney.amount(wide) == amount && SpokenMoney.direction(wide) == direction && SpokenMoney.isMine(wide) == isMine && SpokenMoney.cadence(wide) == SpokenMoney.cadence(s), "\(s.debugDescription)")
        }
        // 토막 천 개를 이은 긴 글
        let long = (0..<1_000).map { _ in Self.bits.randomElement(using: &dice)! }.joined(separator: " ")
        _ = (SpokenMoney.amount(long), SpokenMoney.cadence(long), SpokenMoney.direction(long), SpokenPeople.names(long))
    }

    /// 같은 꼴을 되풀이한 긴 글 — 길이가 네 배면 시간은 그 몇 배 안이다(제곱으로 늘면 열여섯 배). 이 실이 쓴 CPU 시간만 재서 기계가 바빠도 같은 답이다.
    @Test(arguments: [("친구 ", ""), ("만원 버스 ", ""), ("3만 ", ""), ("3만 원 ", ""), ("가은, ", "시후랑"), ("이모가 ", "5만 원 줬다"), ("가", "개"), ("1천 원 할인 ", ""), ("열두 달마다 ", "3만 원"),
                      ("민수 ", ""), ("만 원씩 ", "냈다"), ("내가 3만 원 ", "냈다"), ("형이 ", "3만 원 냈다"), ("깎아서 ", "3만 원"), ("나눠서 ", "3만 원"), ("안 ", "샀다"), ("줬다 ", ""),
                      ("3만 원, ", "3만 원 형이 냈다"), ("3만 원짜리 책과 ", "3만 원짜리 책"), ("하", "# 2만 원"), ("장비 ", "민수 서연"), ("고민하다 ", "3만 원에 샀다"),
                      ("1인당 3만 원 총 6만 원 친구한테 ", ""), ("한 명당 만 원씩 총 2만 원 ", ""), ("친구한테 1인당 만 원씩 총 2만 원 보냈고 ", ""), ("이모 고모 용돈 만 원씩 ", "")] as [(String, String)])
    func growsWithLength(_ unit: String, _ tail: String) {
        _ = Self.seconds(10, unit, tail)
        let short = Self.seconds(400, unit, tail), long = Self.seconds(1_600, unit, tail)
        #expect(long < short * 10, "\(unit) \(short) → \(long)")
    }

    /// 금액마다 문장 전체를 다시 훑지 않는다 — 마침표 없이 금액을 거듭 말한 글은 금액 하나에 드는 시간이 커서 짧은 두 길이를 견준다(길이가 여덟 배면 제곱은 예순네 배다).
    @Test(arguments: ["총 3만 원, ", "커피값 5천 원 냈어, ", "걔네끼리 갔는데 5만 원 냈고 ", "총 6만 원 들었는데 ", "시급 만 원인데 ", "형이 커피 한 잔을 5천 원에 샀고 "])
    func amountsGrowWithLength(_ unit: String) {
        _ = Self.seconds(10, unit, "")
        let short = Self.seconds(50, unit, ""), long = Self.seconds(400, unit, "")
        #expect(long < short * 20, "\(unit) \(short) → \(long)")
    }

    /// 되풀이한 글을 읽는 데 이 실이 쓴 CPU 시간(초).
    private static func seconds(_ n: Int, _ unit: String, _ tail: String) -> Double {
        let s = "5천 원짜리 " + String(repeating: unit, count: n) + tail
        let began = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
        _ = (SpokenMoney.amount(s), SpokenMoney.cadence(s), SpokenMoney.direction(s), SpokenMoney.isMine(s), SpokenPeople.names(s))
        return Double(clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) - began) / 1e9
    }
}
