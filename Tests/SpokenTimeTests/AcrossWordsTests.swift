import Foundation
import Testing
@testable import SpokenTime

// 이웃 두 낱말에 걸친 사건 낱말 — 빈칸을 빼야만 「이사 · 제대 · 재수」가 되는 글(「잔치가 끝나[이 사]흘 뒤에 · 어[제 대]회 때」)은 그 사건을 말한 것이 아니다.
// 기준 날 2096-10-10(수) · 생년월일 2070-05-10 · 날은 합성 값. 기대 글은 `CountedFromEventTests` 와 같은 꼴.

private let context = SpokenReading.Context(birth: day("2070-05-10"), anchors: [
    .init(key: "military-discharge", start: day("2082-10-14")), .init(key: "first-job", start: day("2086-03-02")),
    .init(key: "childbirth", start: day("2095-01-31")), .init(key: "move", start: day("2092-02-29")),
])

@Suite struct AcrossWordsTests {
    /// 기록에 그 사건이 있어도 그날로 읽지 않는다 — 말한 때가 있으면 그 때고, 없으면 묻는다.
    @Test(arguments: [
        ("어제 대회 끝나고 떡을 먹었다", "2096-10-09..2096-10-09 exact relative none"),
        ("어제 대회 때 넘어졌다", "2096-10-09..2096-10-09 exact relative soft"),
        ("어제 대밭 갔을 때 눈이 왔다", "2096-10-09..2096-10-09 exact relative soft"),
        ("이틀 전 역에 갔을 때 눈이 왔다", "2096-10-08..2096-10-08 exact relative soft"),
        ("떡집이 사라진 뒤에 꽃집이 생겼다", "ask:noExpression"),
        ("교재 수업할 때 졸았다", "ask:noExpression"),
    ])
    func aWordMadeOfTwoIsNoEvent(_ sentence: String, _ expect: String) {
        #expect(told(sentence, context: context) == expect, "\(sentence)")
    }
    @Test(arguments: [
        ("방학이 사흘 뒤에 끝난다", "2096-10-13..2096-10-13 exact relative none"),
        ("방학이 사 일 뒤에 끝난다", "2096-10-14..2096-10-14 exact relative none"),
        ("방학이 사흘 있으면 끝난다", "2096-10-13..2096-10-13 exact relative none"),
    ])
    func aDistanceAfterAParticle(_ sentence: String, _ expect: String) {
        #expect(told(sentence, context: context, direction: .future) == expect, "\(sentence)")
    }

    /// 띄어 적은 사건 말(「큰딸 낳은 · 새집 이사」)은 그대로 그 사건이다.
    @Test(arguments: [
        ("첫 직장에 다닐 때 만났다", "2086-03-02..2086-03-02 exact lifeEvent soft"),
        ("큰딸 낳은 뒤에 배를 탔다", "2095-01-31..2096-01-30 circa lifeEvent soft"),
        ("애 태어났을 때 울었다", "2095-01-31..2095-01-31 exact lifeEvent soft"),
        ("새집 이사 뒤에 배를 탔다", "2092-02-29..2093-02-27 circa lifeEvent soft"),
    ])
    func anEventWrittenWithSpaces(_ sentence: String, _ expect: String) {
        #expect(told(sentence, context: context) == expect, "\(sentence)")
    }
}
