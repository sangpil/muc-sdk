import Foundation
import Testing
@testable import SpokenTime

// 앞 사건의 이음 꼴 — 지난 꼴(-았고 · -았는데)과 -아 는 -고 · -아서 와 같은 답 · 지난 꼴 뒤가 앞일이면 지금에서 센다 · 둘로 읽히면 때를 내지 않는다.
// 기준 날 2096-10-10 · 맥락: none = 기록 없음 · kept = 결혼과 대학 · 날은 합성 값.

private let kept = SpokenReading.Context(birth: nil, anchors: [
    .init(key: "wedding", start: day("2094-05-20")),
    .init(key: "university", start: day("2080-03-02"), end: day("2084-02-20")),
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

    @Test(arguments: ["이사할게", "이사해야 해", "이사할 예정이야", "이사하겠어", "이사할 수도 있어", "이사갈 거예요", "이사하려고"])
    func comingDeeds(_ tail: String) {
        #expect(told("작년에 결혼했고 두 달 뒤에 \(tail)", context: .empty) == told("두 달 뒤에 \(tail)", context: .empty))
    }

    @Test(arguments: ["이사했어", "이사함", "이사", "이사했겠지", "이사한 거야", "이사했는데 또 갈 거야", "이사할 뻔했어"])
    func pastDeeds(_ tail: String) {
        #expect(told("작년에 결혼했고 두 달 뒤에 \(tail)", context: .empty) == told("작년에 결혼하고 두 달 뒤에 \(tail)", context: .empty))
    }

    /// 지금에서 세는지 그 사건에서 세는지 갈리지 않는 말 — 거리에서 날을 지어내지 않는다.
    @Test(arguments: ["이사해", "이사한다", "이사하기로 했어", "이사하려고 했어"])
    func unsureDeeds(_ tail: String) {
        #expect(told("작년에 결혼했고 두 달 뒤에 \(tail)", context: .empty) == told("이사", context: .empty))
    }

    @Test func pinnedDays() {
        #expect(told("2085년에 결혼식을 올렸고 두 달 뒤에 이사했다", context: .empty).hasPrefix("2085-"))
        #expect(told("결혼식을 올렸고 두 달 뒤에 이사했다", context: kept) == "2094-07-01..2094-07-31 month lifeEvent none")
        #expect(told("2085년에 만나 3년 뒤에 결혼했어", context: .empty).hasPrefix("2088-"))
        #expect(told("작년에 결혼했고 두 달 뒤에 이사할 거야", context: .empty).hasPrefix("2096-12-"))
    }
}
