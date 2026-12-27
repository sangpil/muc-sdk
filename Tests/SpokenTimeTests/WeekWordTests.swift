import Foundation
import Testing
@testable import SpokenTime

// 「일주 · 이주」 — 거리(한 주 · 두 주)인지 여행 · 이사인지.

extension CountedFromEventTests {
    /// 「일주 · 이주」 바로 앞에 이름씨나 「…로」가 토씨 없이 맞닿으면 때가 아니다.
    @Test(arguments: [
        "섬 일주 후에 푹 잤다", "자전거 일주 뒤에 살이 빠졌다", "동해안 일주 전에 차를 고쳤다", "제주로 이주 후에 감귤 농사를 시작했다",
        "남해 일주 후에 푹 잤다", "제주도 일주 후에 푹 잤다", "섬일주 후에 푹 잤다", "여행 일주 뒤에 짐을 풀었다", "서울 이주 후에 취직했다",
        "세계 일주 후에 쉬었다", "전국 일주 뒤에 쉬었다", "일본 일주 후에 쉬었다", "바다 일주 후에 쉬었다", "공연 일주 전에 연습했다",
        // 끝 글자가 토씨와 같아도 받침이 안 맞으면 이름씨다
        "대만 일주 후에 푹 잤다", "하와이 일주 후에 푹 잤다", "해안가 일주 후에 푹 잤다", "대전 이주 후에 취직했다", "런던 일주 후에 푹 잤다",
    ])
    func tourAndMigrationAreNotWeeks(_ s: String) { #expect(told(s, context: .empty) == "ask:noExpression", "\(s)") }

    /// 지난 일의 「일주 뒤」는 셀 자리를 말하지 않으면 묻는다 — 지금에서 센 앞날이 아니다.
    @Test(arguments: ["딱 일주 뒤에 연락했다", "힘들었지만 일주 뒤에 나았다"])
    func aWeekLaterFromAnUnsaidDay(_ s: String) { #expect(told(s, context: .empty) == "ask:noExpression", "\(s)") }

    /// 그대로 때인 「일주 · 이주」.
    @Test(arguments: [
        ("지난 일주 전에 만났다", "2096-10-03..2096-10-03 exact relative none"),
        ("시험 일주 전에 감기에 걸렸다", "2096-10-03..2096-10-03 exact relative none"),
        ("딱 일주 뒤에 연락한다", "2096-10-17..2096-10-17 exact relative none"),
        ("일주 전에 다녀왔다", "2096-10-03..2096-10-03 exact relative none"),
        ("엄마랑 일주 전에 다녀왔다", "2096-10-03..2096-10-03 exact relative none"),
        ("제주에서 일주 전에 왔다", "2096-10-03..2096-10-03 exact relative none"),
        ("나도 일주 전에 봤다", "2096-10-03..2096-10-03 exact relative none"),
        ("공연은 일주 전에 끝났다", "2096-10-03..2096-10-03 exact relative none"),
        ("다녀왔다. 일주 전에", "2096-10-03..2096-10-03 exact relative none"),
        ("앞으로 이주 안에 끝낸다", "ask:noExpression"),
        // 어찌씨는 이름씨가 아니다.
        ("사실 일주 전에 다쳤어", "2096-10-03..2096-10-03 exact relative none"),
        ("정말 일주 전에 다쳤어", "2096-10-03..2096-10-03 exact relative none"),
        ("진짜 일주 전에 다쳤어", "2096-10-03..2096-10-03 exact relative none"),
        ("원래 일주 전에 끝냈어야 했다", "2096-10-03..2096-10-03 exact relative none"),
        ("갑자기 일주 전에 연락이 왔다", "2096-10-03..2096-10-03 exact relative none"),
        ("우연히 일주 전에 마주쳤다", "2096-10-03..2096-10-03 exact relative none"),
        ("무려 일주 전에 주문했다", "2096-10-03..2096-10-03 exact relative none"),
        ("아까 말한 건데 일주 전에 다쳤어", "2096-10-03..2096-10-03 exact relative none"),
        // 느낌씨 · 풀이말 끝 · 토씨 없는 임자말
        ("응 일주 전에 다쳤어", "2096-10-03..2096-10-03 exact relative none"),
        ("나 다쳤어 일주 전에", "2096-10-03..2096-10-03 exact relative none"),
        ("했어요 일주 전에", "2096-10-03..2096-10-03 exact relative none"),
        ("아빠 일주 전에 수술했어", "2096-10-03..2096-10-03 exact relative none"),
        ("동생이 일주 전에 왔다", "2096-10-03..2096-10-03 exact relative none"),
        ("서울은 일주 전에 다녀왔다", "2096-10-03..2096-10-03 exact relative none"),
        ("힘들지만 일주 뒤에 낫는다", "2096-10-17..2096-10-17 exact relative none"),
        ("늦었지만 이주 전에 냈다", "2096-09-26..2096-09-26 exact relative none"),
        ("나만 일주 전에 왔다", "2096-10-03..2096-10-03 exact relative none"),
    ])
    func weeksStayWeeks(_ s: String, _ expect: String) { #expect(told(s, context: .empty) == expect, "\(s)") }

    /// 읽음이 없는 「앞으로 이주 안에」도 여행 · 이사로 가르지 않는다.
    @Test(arguments: ["앞으로 이주 안에 끝낸다", "지난 일주 전에 갔다", "딱 일주 뒤에 만나자", "시험 일주 전에 아팠다"])
    func openersAreNotTours(_ s: String) { #expect(DayReader.touchingWeek(s, Words.shared.patterns) == s, "\(s)") }
}
