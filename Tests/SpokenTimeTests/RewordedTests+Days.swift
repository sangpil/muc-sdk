import Foundation
import Testing
@testable import SpokenTime

// 이름 있는 날 · 해와 달의 처음과 끝 · 되짚는 해 · 해를 모르는 달.

extension RewordedTests {
    /// 양력으로 정해진 날 — 표 `fixedDays` 의 줄마다.
    @Test(arguments: [
        Said("작년 신정에 섬에 갔다", "2039-01-01..2039-01-01 exact relative none"),
        Said("작년 새해 첫날에 섬에 갔다", "2039-01-01..2039-01-01 exact relative none"),
        Said("작년 밸런타인데이에 섬에 갔다", "2039-02-14..2039-02-14 exact relative none"),
        Said("작년 삼일절에 섬에 갔다", "2039-03-01..2039-03-01 exact relative none"),
        Said("작년 3.1절에 섬에 갔다", "2039-03-01..2039-03-01 exact relative none"),
        Said("작년 화이트데이에 섬에 갔다", "2039-03-14..2039-03-14 exact relative none"),
        Said("작년 만우절에 섬에 갔다", "2039-04-01..2039-04-01 exact relative none"),
        Said("작년 식목일에 섬에 갔다", "2039-04-05..2039-04-05 exact relative none"),
        Said("작년 근로자의 날에 섬에 갔다", "2039-05-01..2039-05-01 exact relative none"),
        Said("작년 어린이날에 섬에 갔다", "2039-05-05..2039-05-05 exact relative none"),
        Said("작년 어버이날에 섬에 갔다", "2039-05-08..2039-05-08 exact relative none"),
        Said("작년 스승의 날에 섬에 갔다", "2039-05-15..2039-05-15 exact relative none"),
        Said("작년 현충일에 섬에 갔다", "2039-06-06..2039-06-06 exact relative none"),
        Said("작년 제헌절에 섬에 갔다", "2039-07-17..2039-07-17 exact relative none"),
        Said("작년 광복절에 섬에 갔다", "2039-08-15..2039-08-15 exact relative none"),
        Said("작년 국군의 날에 섬에 갔다", "2039-10-01..2039-10-01 exact relative none"),
        Said("작년 개천절에 섬에 갔다", "2039-10-03..2039-10-03 exact relative none"),
        Said("작년 한글날에 섬에 갔다", "2039-10-09..2039-10-09 exact relative none"),
        Said("작년 핼러윈에 섬에 갔다", "2039-10-31..2039-10-31 exact relative none"),
        Said("작년 빼빼로데이에 섬에 갔다", "2039-11-11..2039-11-11 exact relative none"),
        Said("작년 크리스마스이브에 섬에 갔다", "2039-12-24..2039-12-24 exact relative none"),
        Said("작년 크리스마스에 섬에 갔다", "2039-12-25..2039-12-25 exact relative none"),
    ])
    func namedDays(_ x: Said) { x.check() }

    /// 이름 있는 날이 서는 자리 — 오지 않은 날을 지난 일로 읽지 않고, 그 날의 앞뒤만 말하면 날이 아니다.
    @Test(arguments: [
        Said("어린이날에 섬에 갔다", "2040-05-05..2040-05-05 exact absolute none"),
        Said("이번 어린이날에 섬에 갔다", "2040-05-05..2040-05-05 exact absolute none"),
        Said("5월 어린이날에 섬에 갔다", "2040-05-05..2040-05-05 exact absolute none"),
        Said("5월 5일 어린이날에 섬에 갔다", "2040-05-05..2040-05-05 exact absolute none"),
        Said("어린이날(5월 5일)에 섬에 갔다", "2040-05-05..2040-05-05 exact absolute none"),
        Said("어린이날 아침에 섬에 갔다", "2040-05-05..2040-05-05 exact absolute none"),
        Said("2033년 어린이날에 섬에 갔다", "2033-05-05..2033-05-05 exact absolute none"),
        Said("4년 전 어린이날에 섬에 갔다", "2036-05-05..2036-05-05 exact relative none"),
        Said("지난 크리스마스에 섬에 갔다", "2039-12-25..2039-12-25 exact absolute none"),
        Said("지난 겨울 크리스마스에 섬에 갔다", "2039-12-25..2039-12-25 exact relative soft"),
        Said("작년에 이사했고 크리스마스에 섬에 갔다", "2039-12-25..2039-12-25 exact relative none"),
        Said("어린이날과 어버이날에 섬에 갔다", "ask:conflict", ["2040-05-05..2040-05-05", "2040-05-08..2040-05-08"]),
        Said("어린이날, 어버이날에 섬에 갔다", "ask:conflict", ["2040-05-05..2040-05-05", "2040-05-08..2040-05-08"]),
        Said("어린이날부터 어버이날까지 섬에 있었다", "2040-05-05..2040-05-08 month absolute none"),
        Said("크리스마스에 섬에 간다", "2040-12-25..2040-12-25 exact absolute none", direction: .future),
        Said("어린이날에 섬에 간다", "2041-05-05..2041-05-05 exact absolute none", direction: .future),
        Said("내년 어린이날에 섬에 간다", "2041-05-05..2041-05-05 exact relative none", direction: .future),
        Said("크리스마스에 섬에 갔다", "ask:noExpression"),
        Said("이번 크리스마스에 섬에 갔다", "ask:noExpression"),
        Said("어린이날 전에 배를 샀다", "ask:noExpression"),
        Said("어린이날 지나서 배를 샀다", "ask:noExpression"),
        Said("어린이날 며칠 뒤에 배를 샀다", "ask:noExpression"),
        Said("어린이날 노래를 불렀다", "ask:noExpression"),
        Said("크리스마스섬에 갔다", "ask:noExpression"),
        Said("매년 어린이날에 섬에 갔다", "recurring"),
        Said("어린이날마다 섬에 갔다", "recurring"),
        Said("어릴 때 어린이날에 섬에 갔다", "ask:needsBirth"),
        Said("9월 어린이날에 섬에 갔다", "2040-09-01..2040-09-30 month absolute none"),
        Said("작년 신정이라 떡국을 먹었다", "2039-01-01..2039-01-01 exact relative none"),
        Said("작년 신정과 어린이날에 쉬었다", "ask:conflict", ["2039-01-01..2039-01-01", "2039-05-05..2039-05-05"]),
        Said("작년 신정동에 살았다", "2039-01-01..2039-12-31 year relative none"),
        Said("작년 신정이가 놀러 왔다", "2039-01-01..2039-12-31 year relative none"),
    ])
    func namedDaysInSentences(_ x: Said) { x.check() }

    /// 이름 있는 날 · 말한 날에서 센 날.
    @Test(arguments: [
        Said("어린이날 전날 섬에 갔다", "2040-05-04..2040-05-04 exact relative soft"),
        Said("어린이날 다음 날 섬에 갔다", "2040-05-06..2040-05-06 exact relative soft"),
        Said("작년 어린이날 이틀 뒤에 섬에 갔다", "2039-05-07..2039-05-07 exact relative soft"),
        Said("5월 5일 전날 섬에 갔다", "2040-05-04..2040-05-04 exact relative soft"),
        Said("작년 5월 5일 이틀 전에 섬에 갔다", "2039-05-03..2039-05-03 exact relative soft"),
        Said("작년 크리스마스 일주일 전에 섬에 갔다", "2039-12-12..2039-12-18 circa relative soft"),
    ])
    func besideNamedDays(_ x: Said) { x.check() }

    /// 음력 명절은 해마다 날이 달라 그 해까지만 안다 — 올해의 그 날이 지났는지 모르면 읽지 않는다.
    @Test(arguments: [
        Said("지난 추석에 섬에 갔다", "2040-01-01..2040-12-31 year relative none"),
        Said("작년 추석에 섬에 갔다", "2039-01-01..2039-12-31 year relative none"),
        Said("이번 추석에 섬에 갔다", "2040-01-01..2040-12-31 year relative none"),
        Said("지난 설에 섬에 갔다", "2040-01-01..2040-12-31 year relative none"),
        Said("올 설에 섬에 갔다", "2040-01-01..2040-12-31 year relative none"),
        Said("다음 설에 섬에 간다", "2041-01-01..2041-12-31 year relative none", direction: .future),
        Said("이번 설에 섬에 간다", "2041-01-01..2041-12-31 year relative none", direction: .future),
        Said("지난 추석에 섬에 갔다", "2039-01-01..2039-12-31 year relative none", now: "2040-07-10"),
        Said("지난 추석에 섬에 갔다", "ask:noExpression", now: "2040-09-20"),
        Said("이번 추석에 섬에 갔다", "ask:noExpression", now: "2040-07-10"),
        Said("이번 추석에 섬에 간다", "2040-01-01..2040-12-31 year relative none", now: "2040-07-10", direction: .future),
        Said("설에 섬에 갔다", "ask:noExpression"),
        Said("추석에 섬에 갔다", "ask:noExpression"),
        Said("지난 설명은 길었다", "ask:noExpression"),
        Said("이번 추석에는 쉬고 다음 추석에 섬에 간다", "2041-01-01..2041-12-31 year relative none", now: "2040-07-10", direction: .future),
        Said("올 추석에는 쉬고 다음 추석에 섬에 간다", "2041-01-01..2041-12-31 year relative none", now: "2040-07-10", direction: .future),
        Said("이번 설에는 쉬고 다음 설에 섬에 간다", "2042-01-01..2042-12-31 year relative none", now: "2040-07-10", direction: .future),
    ])
    func lunarDaysKnowTheYear(_ x: Said) { x.check() }

    /// 해 · 달의 처음과 끝 — 지난 일이면 지나갔거나 지금인 것, 앞일이면 다가올 것이고 갈리면 읽지 않는다.
    @Test(arguments: [
        Said("연초에 섬에 갔다", "2040-01-01..2040-03-31 circa relative soft"),
        Said("올 초에 섬에 갔다", "2040-01-01..2040-03-31 circa relative soft"),
        Said("올 연초에 섬에 갔다", "2040-01-01..2040-03-31 circa relative soft"),
        Said("작년 연초에 섬에 갔다", "2039-01-01..2039-03-31 circa relative soft"),
        Said("작년 연말에 섬에 갔다", "2039-10-01..2039-12-31 circa relative soft"),
        Said("연말에 섬에 갔다", "ask:noExpression"),
        Said("지난 연말에 섬에 갔다", "2039-10-01..2039-12-31 circa relative soft"),
        Said("월초에 섬에 갔다", "2040-10-01..2040-10-10 circa relative soft"),
        Said("월말에 섬에 갔다", "2040-09-21..2040-09-30 circa relative soft"),
        Said("연말에 섬에 간다", "2040-10-01..2040-12-31 circa relative soft", direction: .future),
        Said("연초에 섬에 간다", "2041-01-01..2041-03-31 circa relative soft", direction: .future),
        Said("월말에 섬에 간다", "2040-10-21..2040-10-31 circa relative soft", direction: .future),
        Said("월초에 섬에 간다", "ask:noExpression", direction: .future),
        Said("5월 말일에 섬에 갔다", "2040-05-31..2040-05-31 exact absolute none"),
        Said("삼월 말일에 이사했다", "2040-03-31..2040-03-31 exact absolute none"),
        Said("지난달 말일에 섬에 갔다", "2040-09-30..2040-09-30 exact relative none"),
        Said("2월 말일에 섬에 갔다", "2040-02-21..2040-02-29 circa absolute soft"),
        Said("2036년 2월 말일에 섬에 갔다", "2036-02-29..2036-02-29 exact absolute none"),
        Said("이번 달 말일에 섬에 간다", "2040-10-31..2040-10-31 exact relative none", direction: .future),
        Said("매년 연초에 섬에 갔다", "recurring"),
        Said("연초를 피웠다", "ask:noExpression"),
        Said("연초에 섬에 갔다", "2040-01-01..2040-03-31 circa relative soft", now: "2040-03-10"),
        Said("연초에 섬에 간다", "ask:noExpression", now: "2040-03-10", direction: .future),
        Said("월말에 섬에 갔다", "ask:noExpression", now: "2040-10-22"),
    ])
    func startsAndEnds(_ x: Said) { x.check() }

    /// 「그해 · 같은 해 · 그달 · 그 주」는 앞에 말한 때의 것이고, 「오늘」은 말한 해의 오늘이다.
    @Test(arguments: [
        Said("2033년에 배를 샀다. 그해 여름에 팔았다", "2033-06-01..2033-08-31 circa absolute soft"),
        Said("작년에 배를 샀고 그해 5월에 팔았다", "2039-05-01..2039-05-31 circa relative soft"),
        Said("작년에 배를 샀고 그해 말에 팔았다", "2039-10-01..2039-12-31 circa relative soft"),
        Said("작년 3월에 배를 샀고 그달 말에 팔았다", "2039-03-21..2039-03-31 circa relative soft"),
        Said("2033년 봄에 심었고 같은 해 가을에 거뒀다", "2033-09-01..2033-11-30 circa absolute+season soft"),
        Said("지난주에 떠났고 그 주말에 돌아왔다", "2040-10-06..2040-10-07 circa relative soft"),
        Said("지난주에 떠났고 그 주 금요일에 돌아왔다", "2040-10-05..2040-10-05 exact relative soft"),
        Said("2033년에 배를 샀다. 그해 오늘 팔았다", "2033-10-10..2033-10-10 exact absolute soft"),
        Said("2033년에 배를 샀다. 이듬해 오늘 팔았다", "2034-10-10..2034-10-10 exact relative soft"),
        Said("작년 오늘 배를 샀다", "2039-10-10..2039-10-10 exact relative none"),
        Said("작년의 바로 오늘 배를 샀다", "2039-10-10..2039-10-10 exact relative none"),
        Said("우리 1년 뒤 오늘 만나자", "2041-10-10..2041-10-10 exact relative none", direction: .future),
        Said("33년 오늘 배를 샀다", "2033-10-10..2033-10-10 exact relative none"),
        Said("2036년 5월 3일에 떠났고 두 달째 되는 날 돌아왔다", "2036-07-01..2036-07-31 circa relative soft"),
        Said("2036년 5월 3일에 떠났고 사흘째 되는 날 돌아왔다", "2036-05-05..2036-05-05 exact relative soft"),
        Said("그해 여름에 배를 팔았다", "ask:noExpression"),
        Said("그 주말에 돌아왔다", "ask:noExpression"),
        Said("두 달째 되는 날 돌아왔다", "ask:noExpression"),
    ])
    func saidYearsLookBack(_ x: Said) { x.check() }

    /// 앞에 선 해를 모르면 그 달 · 그 날은 올해가 아니다 — 묻는다.
    @Test(arguments: [
        Said("어느 해 5월에 우물을 팠다", "ask:noExpression"),
        Said("어느 5월에 우물을 팠다", "ask:noExpression"),
        Said("첫 5월에 우물을 팠다", "ask:noExpression"),
        Said("마지막 5월에 우물을 팠다", "ask:noExpression"),
        Said("그 5월에 우물을 팠다", "ask:noExpression"),
        Said("옛날 5월에 우물을 팠다", "ask:unbounded"),
        Said("언젠가 5월 5일에 우물을 팠다", "ask:unbounded"),
        Said("언젠가 어린이날에 우물을 팠다", "ask:unbounded"),
        Said("섬을 떠난 해 5월에 우물을 팠다", "ask:noExpression"),
        Said("언젠가 5월에 우물을 판다", "ask:unbounded", direction: .future),
        Said("결혼한 해 5월에 우물을 팠다", "ask:needsAnchor:wedding"),
        Said("결혼하고 첫 5월에 우물을 팠다", "ask:needsAnchor:wedding"),
        Said("결혼하고 이듬해 5월에 우물을 팠다", "ask:needsAnchor:wedding"),
        Said("신혼 때 5월에 우물을 팠다", "ask:needsAnchor:wedding"),
        Said("언젠가 연초에 우물을 팠다", "ask:unbounded"),
        Said("결혼한 해 5월에 우물을 팠다", "2081-05-01..2081-05-31 circa lifeEvent soft", in: "full", now: later),
        Said("결혼하고 첫 5월에 우물을 팠다", "2082-05-01..2082-05-31 month lifeEvent none", in: "full", now: later),
        Said("결혼하고 이듬해 5월에 우물을 팠다", "2082-05-01..2082-05-31 circa lifeEvent soft", in: "full", now: later),
        Said("신혼 때 5월에 우물을 팠다", "2082-05-01..2082-05-31 circa lifeEvent soft", in: "full", now: later),
        Said("반년 전, 5월에 우물을 팠다", "2090-05-01..2090-05-31 month absolute none", now: later),
        Said("1년 반 전, 5월에 우물을 팠다", "2089-05-01..2089-05-31 month relative none", now: later),
        Said("1년 6개월 전에, 5월에 우물을 팠다", "2089-05-01..2089-05-31 month relative none", now: later),
        Said("작년 어느 5월에 우물을 팠다", "2039-05-01..2039-05-31 month relative none"),
        Said("4년 전 어느 5월에 우물을 팠다", "2036-05-01..2036-05-31 month relative none"),
        Said("5월 어느 날 우물을 팠다", "2040-05-01..2040-05-31 month absolute none"),
        Said("2033년에 떠났다. 그 5월에 우물을 팠다", "2033-01-01..2033-12-31 year absolute none"),
        Said("일본에 갔을 때 5월에 눈이 왔다", "ask:noExpression"),
        Said("신입생 때 5월에 배를 탔다", "ask:noExpression"),
        Said("회사 다닐 때 5월에 배를 탔다", "ask:noExpression"),
        Said("태풍 때 9월 6일에 정전됐다", "2040-09-06..2040-09-06 exact absolute soft"),
    ])
    func monthsOfAnUnknownYear(_ x: Said) { x.check() }

    /// 달 없이 말한 날 · 연말 — 앞의 일 뒤로 처음 오는 것이고, 앞의 일의 해나 달을 모르면 둘을 묻는다.
    @Test(arguments: [
        Said("4월 2일에 맡겼는데 9일에 돌려받았다", "2040-04-09..2040-04-09 exact absolute none"),
        Said("4월 28일에 떠나서 3일에 돌아왔다", "2040-05-03..2040-05-03 exact absolute none"),
        Said("3월에 이사했고 연말에 배를 샀다", "2040-10-01..2040-12-31 circa absolute soft"),
        Said("작년 봄에 이사했고 연말에 배를 샀다", "2039-10-01..2039-12-31 circa relative soft"),
        Said("어제 신청했고 3일에 떠난다", "2040-11-03..2040-11-03 exact relative none", direction: .future),
        Said("어제 산 떡을 30일에 먹을 거다", "2040-10-30..2040-10-30 exact relative none", direction: .future),
        Said("작년에 이사했고 연말에 떠난다", "2040-10-01..2040-12-31 circa relative soft", direction: .future),
        Said("지난달에 맡겼는데 9일에 돌려받았다", "ask:conflict", ["2040-09-01..2040-09-30", "2040-09-09..2040-09-09"]),
        Said("4년 전에 이사했고 연말에 배를 샀다", "ask:conflict", ["2036-01-01..2036-12-31", "2036-10-01..2036-12-31"]),
        Said("3월 5일과 9일에 섬에 갔다", "ask:conflict", ["2040-03-05..2040-03-05", "2040-03-09..2040-03-09"]),
        Said("어제 표를 샀고 3일에 한 번 물을 줬다", "2040-10-09..2040-10-09 exact relative none"),
    ])
    func smallTimesFollowTheDeed(_ x: Said) { x.check() }

    /// 앞일을 말하는 짧은 끝말과 「…기로 한」.
    @Test(arguments: [
        Said("내년 장부를 다음 달에 살 거임", "2040-11-01..2040-11-30 month relative none", direction: .future),
        Said("내년 장부를 다음 달에 살 거거든", "2040-11-01..2040-11-30 month relative none", direction: .future),
        Said("지난주에 이사했고 두 달 뒤에 떠날 거라서 바쁘다", "2040-12-01..2040-12-31 month relative none", direction: .future),
        Said("지난주에 하기로 한 청소를 어제 끝냈다", "2040-10-09..2040-10-09 exact relative none"),
        Said("지난주에 하려던 청소를 어제서야 끝냈다", "2040-10-09..2040-10-09 exact relative none"),
        Said("내일 아니면 화요일에 떠난다", "ask:conflict", ["2040-10-11..2040-10-11", "2040-10-16..2040-10-16"], direction: .future),
        Said("작년에 결혼했고 두 달 뒤에 이사할 거고요", "2040-12-01..2040-12-31 month relative none"),
        Said("작년에 결혼했고 두 달 뒤에 이사할 거라네", "2040-12-01..2040-12-31 month relative none"),
        Said("작년에 결혼했고 두 달 뒤에 이사할 거라잖아", "2040-12-01..2040-12-31 month relative none"),
        Said("작년에 결혼했고 두 달 뒤에 이사할까 한다", "2040-12-01..2040-12-31 month relative none"),
        Said("작년에 결혼했고 두 달 뒤에 이사할래거든", "2040-12-01..2040-12-31 month relative none"),
    ])
    func aheadEndings(_ x: Said) { x.check() }
}
