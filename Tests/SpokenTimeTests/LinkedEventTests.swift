import Foundation
import Testing
@testable import SpokenTime

// 앞 사건의 이음 꼴 — 지난 꼴(-았고 · -았는데)과 -아 는 -고 · -아서 와 같은 답 · 지난 꼴 뒤가 앞일이면 지금에서 센다 · 지금 꼴이라 둘로 읽히면 때를 내지 않는다 · 계획이면 말한 때다.
// 기준 날 2096-10-10 · 맥락: none = 기록 없음 · kept = 결혼과 대학 · 날은 합성 값.

private let kept = SpokenReading.Context(birth: nil, anchors: [
    .init(key: "wedding", start: day("2094-05-20")),
    .init(key: "university", start: day("2080-03-02"), end: day("2084-02-20")),
])

private let lived = SpokenReading.Context(birth: nil, anchors: [
    .init(key: "childbirth", start: day("2090-03-02")),
    .init(key: "move", start: day("2092-02-29")),
])

/// 앞 사건 하나 — 지금 꼴(첫째가 기준) · 지난 꼴 · 말한 때 · 센 거리 · 뒤의 일.
private struct Family: Sendable, CustomTestStringConvertible {
    let present: [String]
    let past: [String]
    let said: String
    let count: String
    let deed: String
    var testDescription: String { present[0] }
}

private let families = [
    Family(present: ["결혼식을 올리고", "결혼식을 올려서", "결혼식을 올려", "결혼식을 올린 뒤"], past: ["결혼식을 올렸고", "결혼식을 올렸는데", "결혼식을 올렸으며"],
           said: "2090년에", count: "두 달 뒤에", deed: "이사"),
    Family(present: ["결혼하고", "결혼해서", "결혼해", "결혼한 뒤"], past: ["결혼했고", "결혼했는데"], said: "작년에", count: "두 달 뒤에", deed: "이사"),
    Family(present: ["대학을 졸업하고", "대학을 졸업해서", "대학을 졸업해", "대학을 졸업한 뒤"], past: ["대학을 졸업했고", "대학을 졸업했는데"],
           said: "2085년에", count: "1년 뒤에", deed: "취직"),
    Family(present: ["만나고", "만나서", "만나", "만난 뒤"], past: ["만났고", "만났는데"], said: "2090년에", count: "3년 뒤에", deed: "결혼"),
]

/// 앞 사건의 때 — 말한 때 · 기록에만 · 없음.
private func settings(_ f: Family) -> [(head: String, context: SpokenReading.Context)] {
    [(f.said + " ", .empty), ("", kept), ("", .empty)]
}

@Suite struct LinkedEventTests {
    /// 때와 함께 말한 사건은 그 때의 것이다 — 달에 「달」이 붙어도(「5월달에」) 기록의 이사에서 세지 않는다.
    @Test(arguments: ["작년 5월에 이사했고 두 달 뒤에 취직했다", "작년 5월달에 이사했고 두 달 뒤에 취직했다", "작년 5월달에 이사하고 두 달 뒤에 취직했다"])
    func aSaidMonthDatesTheEvent(_ sentence: String) {
        #expect(told(sentence, context: lived) == "2095-07-01..2095-07-31 circa relative soft", "\(sentence)")
    }

    @Test(arguments: families)
    fileprivate func aPastLinkReadsAsThePresentLink(_ f: Family) {
        for (head, context) in settings(f) {
            let tail = f.count + " " + f.deed + "했어"
            let expected = told("\(head)\(f.present[0]) \(tail)", context: context)
            for link in f.present.dropFirst() + f.past {
                #expect(told("\(head)\(link) \(tail)", context: context) == expected, "\(head)\(link) \(tail)")
            }
        }
    }

    @Test(arguments: families)
    fileprivate func afterAPastLinkAComingDeedCountsFromNow(_ f: Family) {
        for (head, context) in settings(f) {
            let tail = f.count + " " + f.deed + "할 거야"
            let fromNow = told(tail, context: context)
            for link in f.past {
                #expect(told("\(head)\(link) \(tail)", context: context) == fromNow, "\(head)\(link) \(tail)")
            }
        }
    }

    @Test(arguments: ["이사할게", "이사해야 해", "이사할 예정이야", "이사하겠어", "이사할 수도 있어", "이사갈 거예요", "이사하려고", "살았던 집에서 이사할 거야"])
    func comingDeeds(_ tail: String) {
        #expect(told("작년에 결혼했고 두 달 뒤에 \(tail)", context: .empty) == told("두 달 뒤에 \(tail)", context: .empty))
    }

    @Test(arguments: ["이사했어", "이사함", "이사", "이사했겠지", "이사한 거야", "이사했는데 또 갈 거야", "이사할 뻔했어",
                      "이사하려 했던 계획을 취소했다", "이사하려고 했던 계획을 취소했다", "이사 예정이었던 집을 내놨다"])
    func pastDeeds(_ tail: String) {
        #expect(told("작년에 결혼했고 두 달 뒤에 \(tail)", context: .empty) == told("작년에 결혼하고 두 달 뒤에 \(tail)", context: .empty))
    }

    /// 지금에서 세는지 그 사건에서 세는지 갈리지 않는 말 — 거리에서 날을 지어내지 않는다.
    @Test(arguments: ["이사해", "이사한다"])
    func unsureDeeds(_ tail: String) {
        #expect(told("작년에 결혼했고 두 달 뒤에 \(tail)", context: .empty) == told("이사", context: .empty))
    }

    /// 하기로 · 하려고 한 일은 일어난 일이 아니다 — 말한 때 그대로다.
    @Test(arguments: ["이사하기로 했어", "이사하려고 했어", "이사 가려 했다", "이사하려 했어", "이사하려 했던 것 같아", "살았던 집을 팔기로 했다"])
    func plannedDeeds(_ tail: String) {
        #expect(told("작년에 결혼했고 두 달 뒤에 \(tail)", context: .empty) == "2095-01-01..2095-12-31 year relative none")
        #expect(told("결혼했고 두 달 뒤에 \(tail)", context: .empty) == told("이사", context: .empty), "말한 때가 없다")
    }

    @Test func pinnedDays() {
        #expect(told("2085년에 결혼식을 올렸고 두 달 뒤에 이사했다", context: .empty) == "2085-03-01..2086-02-28 circa relative soft")
        #expect(told("결혼식을 올렸고 두 달 뒤에 이사했다", context: kept) == "2094-07-01..2094-07-31 month lifeEvent none")
        #expect(told("2085년에 만나 3년 뒤에 결혼했어", context: .empty) == "2088-01-01..2088-12-31 circa relative soft")
        #expect(told("작년에 결혼했고 두 달 뒤에 이사할 거야", context: .empty) == "2096-12-01..2096-12-31 month relative none")
    }

    /// 낳음 · 이사의 지난 꼴도 「-고」와 같은 답이다.
    @Test(arguments: [
        ("아이가 태어나고", "아이가 태어났는데"), ("아이가 태어나고", "아이가 태어났으며"),
        ("이사하고", "이사 오고"), ("이사하고", "이사 왔고"), ("이사하고", "이사 왔는데"), ("이사하고", "이사 왔으며"),
    ])
    func birthAndMoveLinks(_ present: String, _ link: String) {
        let tail = " 두 달 뒤에 병원에 갔다"
        let expected = told(present + tail, context: lived)
        #expect(expected.hasSuffix("month lifeEvent none"), "\(present) → \(expected)")
        #expect(told(link + tail, context: lived) == expected, "\(link)")
    }

    /// 다른 낱말의 끝 글자인 「식」은 혼인이 아니다 — 「사진을 올리다」와 같은 답이다.
    @Test(arguments: ["소식", "휴식", "양식", "음식"])
    func otherWordsEndingLikeACeremony(_ noun: String) {
        for tail in ["을 올렸고 두 달 뒤에 글을 내렸다", "을 올리고 두 달 뒤에 지웠다", "을 올렸을 때", "을 올린 뒤"] {
            #expect(told(noun + tail, context: kept) == told("사진" + tail, context: kept), "\(noun)\(tail)")
        }
    }

    /// 「…기로」는 그 앞의 지난 일까지 흐리지 않고 · 이름씨를 꾸미는 「…기로 한」은 뒤의 일이 아니다.
    @Test(arguments: ["이사했고 집은 팔기로 했어", "이사했는데 차는 사기로 했다", "팔기로 한 집을 내놨다"])
    func aPlanAfterAPastDeedKeepsItPast(_ tail: String) {
        for link in ["결혼했고", "결혼하고"] {
            #expect(told("작년에 \(link) 두 달 뒤에 \(tail)", context: .empty) == "2095-03-01..2096-02-29 circa relative soft", "\(link)")
        }
    }

    /// 풀이말 「매달다」는 되풀이가 아니다 — 띄어 쓴 「매달 …」은 되풀이다.
    @Test func hangingIsNotEveryMonth() {
        #expect(told("어제 처마에 풍경을 매달았다", context: .empty) == "2096-10-09..2096-10-09 exact relative none")
        for sentence in ["처마에 매달아 둔 풍경", "매달아 버렸다", "메주를 매달아서 말렸다", "풍경이 매달고 있었다", "매달았던 풍경"] {
            #expect(told(sentence, context: .empty) == "ask:noExpression", "\(sentence)")
        }
        for sentence in ["매달 고향에 갔다", "매달 아버지를 뵀다", "매달 지방에 갔다", "매달아침 운동했다", "매달아버지를 뵀다", "매달고기를 먹었다"] {
            #expect(told(sentence, context: .empty) == "recurring", "\(sentence)")
        }
    }

    /// 날을 얻지 못한 토막은 센 토막 수의 상한에 들지 않는다.
    @Test(arguments: ["떠나고 이틀 뒤에 웃었다. ", "씻었고 이틀 뒤에 웃었다. "])
    func piecesWithoutADayDoNotUseUpTheLimit(_ unit: String) {
        let tail = "결혼하고 하루 뒤에 식사했다"
        let alone = told(tail, context: kept)
        #expect(alone.hasSuffix("lifeEvent none"), "\(alone)")
        #expect(told(String(repeating: unit, count: 40) + tail, context: kept) == told(unit + tail, context: kept))
    }

    /// 답을 내지 않는 센 토막이 되풀이돼도 읽는 시간은 글 길이의 제곱이 아니다 — 길이가 여덟 배면 시간도 여덟 배 안팎이다(제곱이면 예순네 배).
    @Test(.timeLimit(.minutes(1)), arguments: ["결혼했고 두 달 뒤에 이사하기로 했다 ", "씻었고 두 달 뒤에 이사했다 "])
    func longTextsAreReadInTime(_ unit: String) {
        expectGrowsWithLength(240, 1920, times: 32, unit) { _ = told(String(repeating: unit, count: $0), context: .empty) }
    }
}
