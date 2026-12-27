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
        Said("내일은 가고 모레는 못 간다", "2040-10-11..2040-10-11 exact relative none", direction: .future),
        Said("내일은 못 가고 모레 간다", "2040-10-12..2040-10-12 exact relative none", direction: .future),
        Said("내일은 안 가고 모레 갈 거야", "2040-10-12..2040-10-12 exact relative none", direction: .future),
        Said("내일은 못 간다", "2040-10-11..2040-10-11 exact relative none", direction: .future),
        Said("내일은 못 만나고 다음 주에 만나자", "2040-10-15..2040-10-21 month relative none", direction: .future),
        Said("3월에 갔고 5월에는 못 갔다", "2040-03-01..2040-03-31 month absolute none"),
        Said("3월에는 못 갔고 5월에 갔다", "2040-05-01..2040-05-31 month absolute none"),
        Said("3월 5일에 갔고 9일에는 못 갔다", "2040-03-05..2040-03-05 exact absolute none"),
        Said("작년 봄에 갔고 가을에는 못 갔다", "2039-03-01..2039-05-31 circa relative+season soft"),
        Said("작년에 심었는데 3월에 못 거뒀다", "2039-01-01..2039-12-31 year relative none"),
        Said("그저께 쉬었고 어제 방 안 청소를 했다", "2040-10-09..2040-10-09 exact relative none"),   // 「방 안」은 하지 않은 것이 아니다
        Said("작년에 이사했고 어제는 밤새 안 자고 짐을 쌌다", "2040-10-09..2040-10-09 exact relative none"),
        Said("지난달에 책장을 샀고 어제는 쉬지 않고 조립했다", "2040-10-09..2040-10-09 exact relative none"),
        Said("그저께 갔고 어제는 그 말을 문서에 못박았다", "2040-10-09..2040-10-09 exact relative none"),
        Said("그저께 쉬었고 어제 방 안 사진 정리를 했다", "2040-10-09..2040-10-09 exact relative none"),
        Said("어제 못 본 그림을 오늘 봤다", "2040-10-10..2040-10-10 exact relative none"),
        Said("작년에 비가 안 온 마을에 어제 비가 왔다", "2040-10-09..2040-10-09 exact relative none"),
        Said("작년에 못 산 배를 올해 샀다", "2040-01-01..2040-12-31 year relative none"),
        Said("어제 밥 안 먹은 아이를 오늘 만났다", "2040-10-10..2040-10-10 exact relative none"),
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
        Said("어제 대신 오늘 갔다", "2040-10-10..2040-10-10 exact relative none"),
        Said("그저께 부탁받고 어제 대신 갔다", "2040-10-09..2040-10-09 exact relative none"),
        Said("작년에 다친 동무 때문에 어제는 대신 장을 봤다", "2040-10-09..2040-10-09 exact relative none"),
    ])
    func timesSetAside(_ x: Said) { x.check() }

    /// 견주거나 되짚은 마디(「작년에 그랬듯이 · 어제 말했다시피 · 작년에 산 것보다」)의 때는 다른 때에 진다 — 그 때뿐이면 그 때다.
    @Test(arguments: [
        Said("작년에 그랬듯이 오늘의 날씨를 적었다", "2040-10-10..2040-10-10 exact relative none"),
        Said("작년에도 그랬듯이 어제 케이크를 구웠다", "2040-10-09..2040-10-09 exact relative none"),
        Said("어제 말했듯이 작년에 이사했다", "2039-01-01..2039-12-31 year relative none"),
        Said("어제 말했다시피 작년에 이사했다", "2039-01-01..2039-12-31 year relative none"),
        Said("작년에 한 것처럼 어제 생일을 챙겼다", "2040-10-09..2040-10-09 exact relative none"),
        Said("작년에 산 것보다 어제 산 게 크다", "2040-10-09..2040-10-09 exact relative none"),
        Said("작년에 배웠듯이 3월에 씨앗을 뿌렸다", "2040-03-01..2040-03-31 month absolute none"),
        Said("작년 봄에 그랬듯이 가을에 떠났다", "ask:conflict", ["2039-03-01..2039-05-31", "2040-09-01..2040-11-30"]),
        Said("작년에 그랬듯이 섬에 갔다", "2039-01-01..2039-12-31 year relative none"),
        Said("작년에 아무 일 없던 것처럼 지냈다", "2039-01-01..2039-12-31 year relative none"),
        Said("작년엔 늘 그랬듯이 3월에 떠났다", "2039-03-01..2039-03-31 month relative none"),
        Said("작년에 물 쓰듯이 돈을 썼다", "2039-01-01..2039-12-31 year relative none"),
        Said("작년에 그랬듯이 다음 주에 여행을 간다", "2040-10-15..2040-10-21 month relative none", direction: .future),
    ])
    func comparedClausesYield(_ x: Said) { x.check() }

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
        Said("4월 28일에 떠나서 3일에 돌아왔다", "ask:conflict", now: "2040-05-01"),   // 5월 3일은 아직 오지 않았다
        Said("3년 전 그리고, 그저께 갔다", "ask:conflict", ["2037-01-01..2037-12-31", "2040-10-08..2040-10-08"]),
        Said("지난 금요일 아니면 토요일에 갔다", "2040-10-05..2040-10-06 circa relative soft"),
        Said("지난 월요일 아니면 일요일에 갔다", "2040-10-07..2040-10-08 circa relative soft"),
        Said("3월 2일 아니면 9일에 심었다. 배를 판 지 두 해 됐다.", "ask:conflict", ["2040-03-02..2040-03-02", "2040-03-09..2040-03-09"]),
        Said("작년 12월에 심었고 3년 전 그림을 봤다", "ask:conflict", ["2039-12-01..2039-12-31", "2037-01-01..2037-12-31"]),
    ])
    func unknownTimesAreNotReplaced(_ x: Said) { x.check() }
}
