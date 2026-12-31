import Testing
@testable import SpokenTime

// 홀로 선 요일 · 주말(「금요일에 · 주말엔」) — 날짜로 읽지 않지만 때로 본다. 이 글의 일의 때가 그 요일이면 옆의 다른 때를 대신 내지 않고 묻는다.

extension SaidRolesTests {
    @Test(arguments: [
        Said("작년에 산 배를 토요일에 탔다", "ask:noExpression"),
        Said("작년에 산 옷 토요일 잔치에 입고 갔다", "ask:noExpression"),
        Said("어제 떡을 쪘고 토요일에 먹었다", "ask:noExpression"),
        Said("지난 토요일에 떠났다가 일요일에 돌아왔다", "ask:noExpression"),
        Said("어제 말고 토요일에 배를 탔다", "ask:noExpression"),
        Said("오늘은 바쁘고 토요일에 만나자", "ask:noExpression"),
        Said("3월분 세금을 금요일에 냈다", "ask:noExpression"),
        Said("작년 사진을 주말에 봤다", "ask:noExpression"),
        Said("작년에 평일반을 알아봤고 토요일에 배를 탔다", "ask:noExpression"),
        Said("토요일에 작년 여행 사진을 봤다", "ask:noExpression"),
        Said("지난주에 심었는데 금요일에 싹이 났다", "ask:noExpression"),
        Said("3월에 산 배다. 토요일에 탔다", "ask:noExpression"),
        Said("3월 2일이나 3일에 산 배를 토요일에 탔다", "ask:noExpression"),
        Said("오늘은 떡을 찌고 일요일에 배를 탈 거다", "ask:noExpression", direction: .future),
        Said("다음 달 잔치에 쓸 그릇은 토요일에 닦을 거다", "ask:noExpression", direction: .future),
        Said("토요일에 내년 달력을 살 거다", "ask:noExpression", direction: .future),
    ])
    func aLoneWeekdayOfTheDeedIsAsked(_ x: Said) { x.check() }

    /// 꾸미는 요일 · 앞의 일의 요일 · 같은 풀이말의 큰 때 안의 요일 · 때가 아닌 요일은 다른 때를 가리지 않는다.
    @Test(arguments: [
        Said("월요일에 산 책을 어제 읽었다", "2040-10-09..2040-10-09 exact relative none"),
        Said("일요일에 떡을 쪄 놓고 오늘 먹었다", "2040-10-10..2040-10-10 exact relative none"),
        Said("작년 여름 어느 토요일에 배를 탔다", "2039-06-01..2039-08-31 circa relative+season soft"),
        Said("작년 눈 오던 토요일에 배를 탔다", "2039-01-01..2039-12-31 year relative none"),
        Said("작년 토요일에 형과 5월에 배를 탔다", "2039-05-01..2039-05-31 month relative none"),
        Said("작년 토요일에 형과 5월에 만났고 헤어졌다", "2039-05-01..2039-05-31 month relative none"),
        Said("작년 주말에 형과 5월에 배를 탔고 떡을 먹었다", "2039-05-01..2039-05-31 month relative none"),
        Said("지난달 마지막 금요일에 배를 탔다", "2040-09-01..2040-09-30 month relative none"),
        Said("작년 잔치를 토요일에 했다", "2039-01-01..2039-12-31 year relative none"),
        Said("10월 3일 수요일에 배를 탔다", "2040-10-03..2040-10-03 exact absolute none"),
        Said("작년부터 토요일에도 배를 탄다", "2039-01-01..2039-12-31 year relative none"),
        Said("작년부터 주말 농장을 한다", "2039-01-01..2039-12-31 year relative none", direction: .future),
        Said("올해 들어 토요일에 세 번 배를 탔다", "2040-01-01..2040-12-31 year relative none"),
        Said("작년에 빌린 주말 농장에 갔다", "2039-01-01..2039-12-31 year relative none"),
        Said("어제는 화요일이라 떡을 쪘다", "2040-10-09..2040-10-09 exact relative none"),
        Said("주말을 기다리며 어제 떡을 쪘다", "2040-10-09..2040-10-09 exact relative none"),
        Said("토요일마다 타던 배를 어제 팔았다", "2040-10-09..2040-10-09 exact relative none"),
        Said("토요일에 다쳤다. 3년 전 일이다", "2037-01-01..2037-12-31 year relative none"),
        Said("이번 주 내내 떡을 쪄서 주말엔 그냥 잘 거다", "2040-10-08..2040-10-14 month relative none"),
        // 앞의 날과 고른 요일은 그 날 곁의 요일이다 — 둘을 후보로 묻는다
        Said("내일 아니면 일요일에 배를 탈 거다", "ask:conflict", ["2040-10-11..2040-10-11", "2040-10-14..2040-10-14"], direction: .future),
        Said("어제나 일요일에 배를 탔다", "ask:conflict", ["2040-10-09..2040-10-09", "2040-10-07..2040-10-07"]),
    ])
    func aWeekdayElsewhereLeavesTheOtherTime(_ x: Said) { x.check() }

    /// 날 낱말은 그날이 아닌 요일과 다툰다 — 그날의 요일이면 한 때다.
    @Test(arguments: [
        Said("어제 사진을 토요일에 봤다", "ask:conflict"),
        Said("어제 토요일에 배를 탔다", "ask:conflict"),
        Said("어제 토요일에 떡 먹었다", "ask:conflict"),
        Said("어제 토요일에 거기에 갔다", "ask:conflict"),
        Said("어제 화요일에 배를 탔다", "2040-10-09..2040-10-09 exact relative none"),
    ])
    func aDayWordAgainstItsWeekdayIsAsked(_ x: Said) { x.check() }

    /// 요일이 걸릴 다른 말이 있으면(까닭 마디 · 꾸밈말 · 옮긴 말 · 할지 · 해야 하는 것) 날 낱말이 그 일의 때다 — 꾸밈말을 못 알아봐도, 요일이 앞에 서도 같다.
    @Test(arguments: [
        Said("어제 토요일에 잔치라 떡을 쪘다", "2040-10-09..2040-10-09 exact relative none"),
        Said("어제 토요일에 떠나기 전에 동무를 만났다", "2040-10-09..2040-10-09 exact relative none"),
        Said("어제 토요일에 볶은 콩을 먹었다", "2040-10-09..2040-10-09 exact relative none"),
        Said("어제 토요일에 신을 신발을 샀다", "2040-10-09..2040-10-09 exact relative none"),
        Said("어제 토요일에 무엇을 할지 정했다", "2040-10-09..2040-10-09 exact relative none"),
        Said("어제 토요일에 누가 술래일지 정했다", "2040-10-09..2040-10-09 exact relative none"),
        Said("어제 금요일까지 내야 하는 글을 썼다", "2040-10-09..2040-10-09 exact relative none"),
        Said("어제 일요일엔 온다고 했다", "2040-10-09..2040-10-09 exact relative none"),
        Said("어제는 월요일 아침이라 바빴다", "2040-10-09..2040-10-09 exact relative none"),
        Said("토요일에 잔치 떡을 어제 샀다", "2040-10-09..2040-10-09 exact relative none"),
        Said("토요일에 물들인 옷을 어제 말렸다", "2040-10-09..2040-10-09 exact relative none"),
        Said("토요일에 시험인데 어제 글을 못 읽었다", "2040-10-09..2040-10-09 exact relative none"),
        Said("주말엔 쉬었는데 어제는 못 쉬었다", "2040-10-09..2040-10-09 exact relative none"),
        Said("어제 다음 주 금요일에 잔치라 떡을 쪘다", "2040-10-09..2040-10-09 exact relative none"),
        Said("내일 토요일에 잔치라 떡을 찔 거다", "2040-10-11..2040-10-11 exact relative none", direction: .future),
        Said("토요일에 볶은 콩을 내일 먹을 거다", "2040-10-11..2040-10-11 exact relative none", direction: .future),
    ])
    func aDayWordWinsWhenTheWeekdayHasItsOwnWord(_ x: Said) { x.check() }

    /// 한 일이 그 요일의 것이면 이름씨에 딸린 때를 대신 적지 않는다 — 「토요일부터」도, 요일 뒤에 「-지」로 끝나는 이름씨나 「-지만」이 와도 같다.
    @Test(arguments: [
        Said("지난달에 산 배를 토요일부터 탔다", "ask:noExpression"),
        Said("작년에 산 배를 토요일에 힘들지만 탔다", "ask:noExpression"),
        Said("작년에 산 붓으로 토요일에 일지를 썼다", "ask:noExpression"),
        Said("작년에 산 떡판을 토요일에 은지를 줬다", "ask:noExpression"),
        Said("작년에 산 떡판을 토요일에 김은지를 줬다", "ask:noExpression"),
        Said("작년에 산 붓으로 토요일에 업무일지를 썼다", "ask:noExpression"),
        Said("작년에 산 붓으로 토요일에 관찰일지 고쳤다", "ask:noExpression"),
        Said("작년에 산 배로 토요일에 출발지 확인했다", "ask:noExpression"),
    ])
    func aWeekdayOfTheDeedIsNotGivenAway(_ x: Said) { x.check() }

    /// 큰 때 안에서 요일끼리 견주거나 이으면 그 큰 때의 일이다.
    @Test(arguments: [
        Said("작년에 평일엔 떡을 찌고 주말엔 배를 탔다", "2039-01-01..2039-12-31 year relative none"),
        Said("지난주에 월요일엔 비가 오고 화요일엔 눈이 왔다", "2040-10-01..2040-10-07 month relative none"),
        Said("지난달에 화요일하고 목요일에 배를 탔다", "2040-09-01..2040-09-30 month relative none"),
        Said("지난달부터 화요일에 춤을 배운다", "2040-09-01..2040-09-30 month relative none", direction: .future),
    ])
    func weekdaysInsideALongerTime(_ x: Said) { x.check() }

    /// 낱말에 붙은 하루의 때와 달(「어제저녁에 · 3월달에」)도 다른 때와 겨룬다.
    @Test(arguments: [
        Said("그저께 배를 탔는데 어제저녁에 또 탔다", "2040-10-09..2040-10-09 exact relative none"),
        Said("작년에 산 배를 3월달에 탔다", "2040-03-01..2040-03-31 month absolute none"),
        Said("작년에 심었고 3월달에 거뒀다", "2039-03-01..2039-03-31 month relative none"),
    ])
    func aTimeWithAGluedWordCounts(_ x: Said) { x.check() }
}
