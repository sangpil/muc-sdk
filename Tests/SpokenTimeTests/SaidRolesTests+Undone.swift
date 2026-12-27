import Foundation
import Testing
@testable import SpokenTime

// 하지 않은 일 · 빼고 말한 때 · 풀이말과 글자가 같은 이름씨 · 때를 모르는 뒤의 일 — 기대 글의 꼴은 `Said` 와 같다.

extension SaidRolesTests {
    /// 하지 않은 일의 때는 한 일의 때에 진다 — 다 하지 않았으면 뒤의 것이고, 하나뿐이면 그 때다.
    @Test(arguments: [
        Said("그저께 갔고 어제는 못 갔다", "2040-10-08..2040-10-08 exact relative none"),
        Said("그저께는 갔고 어제는 안 갔다", "2040-10-08..2040-10-08 exact relative none"),
        Said("그저께 갔고 어제는 가지 못했다", "2040-10-08..2040-10-08 exact relative none"),
        Said("그저께는 가지 않았고 어제 갔다", "2040-10-09..2040-10-09 exact relative none"),
        Said("작년에는 못 갔고 올해는 갔다", "2040-01-01..2040-12-31 year relative none"),
        Said("작년엔 갔고 올해는 못 갔다", "2039-01-01..2039-12-31 year relative none"),
        Said("어제 못 간 섬에 오늘 갔다", "2040-10-10..2040-10-10 exact relative none"),
        Said("그저께는 못 갔고 어제도 못 갔다", "2040-10-09..2040-10-09 exact relative none"),
        Said("어제 방 안 청소를 했고 오늘 쉬었다", "2040-10-10..2040-10-10 exact relative none"),   // 「방 안」은 하지 않은 것이 아니다
        Said("내일은 가고 모레는 못 간다", "2040-10-11..2040-10-11 exact relative none", direction: .future),
        Said("내일은 못 가고 모레 간다", "2040-10-12..2040-10-12 exact relative none", direction: .future),
        Said("내일은 안 가고 모레 갈 거야", "2040-10-12..2040-10-12 exact relative none", direction: .future),
        Said("내일은 못 간다", "2040-10-11..2040-10-11 exact relative none", direction: .future),
        Said("내일은 못 만나고 다음 주에 만나자", "2040-10-15..2040-10-21 month relative none", direction: .future),
    ])
    func undoneDeedsYield(_ x: Said) { x.check() }

    /// 「보고 · 사고 · 신고」는 목적어 뒤에 서면 풀이말이다 — 이름씨(「사고 소식 · 낸 보고」)면 그대로 이름씨다.
    @Test(arguments: [
        Said("어제 그림을 보고 오늘 글을 썼다", "2040-10-10..2040-10-10 exact relative none"),
        Said("어제 책을 사고 오늘 읽었다", "2040-10-10..2040-10-10 exact relative none"),
        Said("그저께 새 신발을 신고 어제 뛰었다", "2040-10-09..2040-10-09 exact relative none"),
        Said("작년에 땅을 사고 올해 집을 지었다", "2040-01-01..2040-12-31 year relative none"),
        Said("3월에 책을 사고 두 달 뒤에 팔았다", "2040-05-01..2040-05-31 circa relative soft"),
        Said("3월에 연극을 보고 두 달 뒤에 책을 샀다", "2040-05-01..2040-05-31 circa relative soft"),
        Said("3월에 바빠서 쉬고 두 달 뒤에 배를 사고 한 달 뒤에 떠났다", "2040-06-01..2040-06-30 circa relative soft"),
        Said("어제 사고 소식을 듣고 오늘 갔다", "2040-10-10..2040-10-10 exact relative none"),
        Said("작년 사고 뒤에 올해 배를 바꿨다", "ask:conflict", ["2039-01-01..2039-12-31", "2040-01-01..2040-12-31"]),
        Said("어제 낸 보고를 오늘 고쳤다", "2040-10-10..2040-10-10 exact relative none"),
        Said("작년 3월에 사고가 났고 두 달 뒤에 나았다", "2039-05-01..2039-05-31 circa relative soft"),
    ])
    func verbsSpelledLikeNouns(_ x: Said) { x.check() }

    /// 빼고 말한 때(「3월 말고 · 봄이 아니라」)는 다른 때와 겨루지 않는다.
    @Test(arguments: [
        Said("3월 말고 5월에 갔다", "2040-05-01..2040-05-31 month absolute none"),
        Said("어제 말고 그저께 갔다", "2040-10-08..2040-10-08 exact relative none"),
        Said("작년 말고 재작년에 갔다", "2038-01-01..2038-12-31 year relative none"),
        Said("작년 봄이 아니라 그저께 갔다", "2040-10-08..2040-10-08 exact relative none"),
        Said("3월 말고 5월에 갈래", "2041-05-01..2041-05-31 month absolute none", direction: .future),
        Said("내일 말고 모레 갈래", "2040-10-12..2040-10-12 exact relative none", direction: .future),
        Said("다음 주 말고 다음 달에 갈래", "2040-11-01..2040-11-30 month relative none", direction: .future),
    ])
    func timesSetAside(_ x: Said) { x.check() }

    /// 오늘의 형편을 말하고 이은 앞일은 지금에서 센 그 때다.
    @Test(arguments: [
        Said("오늘은 바쁘니까 3일 뒤에 만나자", "2040-10-13..2040-10-13 exact relative none"),
        Said("오늘은 바빠서 다음 주에 만나자", "2040-10-15..2040-10-21 month relative none"),
        Said("오늘은 쉬고 내일 갈 거야", "2040-10-11..2040-10-11 exact relative none"),
        Said("오늘 고기를 사서 내일 굽는다", "2040-10-11..2040-10-11 exact relative none"),
        Said("어제는 비가 오고 오늘은 맑았다", "2040-10-10..2040-10-10 exact relative none"),
    ])
    func plansAfterToday(_ x: Said) { x.check() }

    /// 뒤의 일의 때를 모르면 앞의 일의 때를 대신 내지 않는다 — 뒤의 때를 알면 그것이다.
    @Test(arguments: [
        Said("작년에 이사했고 며칠 전에 취직했다", "ask:noExpression"),
        Said("3월에 이사했고 며칠 전에 취직했다", "ask:noExpression"),
        Said("작년에 심었고 5월에 거뒀고 며칠 전에 먹었다", "ask:noExpression"),
        Said("작년에 심었고 5월에 거뒀고 어제 먹었다", "2040-10-09..2040-10-09 exact relative none"),
        Said("반 년 뒤에 갔다", "ask:noExpression"),
        Said("집을 사고 한 달 뒤에 이사했다", "ask:noExpression"),
        Said("4월 28일에 떠나서 1일에 돌아왔다", "2040-05-01..2040-05-01 exact absolute none", now: "2040-05-01"),
        Said("4월 28일에 떠나서 3일에 돌아왔다", "ask:conflict", ["2040-04-28..2040-04-28", "2040-04-03..2040-04-03"], now: "2040-05-01"),
        Said("3년 전 그리고, 그저께 갔다", "ask:conflict", ["2037-01-01..2037-12-31", "2040-10-08..2040-10-08"]),
        Said("지난 금요일 아니면 토요일에 갔다", "2040-10-05..2040-10-06 circa relative soft"),
    ])
    func unknownTimesAreNotReplaced(_ x: Said) { x.check() }
}
