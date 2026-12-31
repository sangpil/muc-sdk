import Foundation
import Testing
@testable import SpokenTime

// 때를 나타내는 낱말의 둘레 — 뒤에 붙은 토씨 · 어미, 세는 말이 아닌 말, 띈 빈칸의 수.

extension RewordedTests {
    /// 두 자리 해 뒤의 어림말 — 뒤에 무슨 토씨가 붙든 해다. 「10년 경력 · 10년쯤 전」은 해가 아니다.
    @Test(arguments: [
        Said("98년쯤인가 이사했다", "1998-01-01..1998-12-31 circa absolute soft"),
        Said("98년경인가 이사했다", "1998-01-01..1998-12-31 circa absolute soft"),
        Said("98년경 섬에 살았다", "1998-01-01..1998-12-31 circa absolute soft"),
        Said("98년쯤 전시를 열었다", "1998-01-01..1998-12-31 circa absolute soft"),
        Said("98년쯤으로 기억해", "1998-01-01..1998-12-31 year absolute none"),
        Said("98년 무렵은 섬에 살았다", "1998-01-01..1998-12-31 year absolute none"),
        Said("10년쯤 전에 이사했다", "2030-01-01..2030-12-31 circa relative soft"),
        Said("10년 경기를 봤다", "ask:noExpression"),
        Said("98년쯤 후배를 만났다", "1998-01-01..1998-12-31 circa absolute soft"),
        Said("우리 할아버지 98년 오늘 돌아가셨어", "1998-10-10..1998-10-10 exact relative none"),
        Said("떠난 지 30년 오늘 잔치했다", "2040-10-10..2040-10-10 exact relative none"),
        Said("30년쯤 뒤면 은퇴해", "2070-01-01..2070-12-31 circa relative soft", direction: .future),
        Said("20년쯤 후면 은퇴한다", "2060-01-01..2060-12-31 circa relative soft", direction: .future),
    ])
    func twoDigitYearsAbout(_ x: Said) { x.check() }

    /// 때 낱말에 붙은 토씨 · 어미는 그 때를 다른 낱말로 만들지 않는다 — 이름(「주말농장 · 주말부부」)이면 때가 아니다.
    @Test(arguments: [
        Said("지난 주말을 바닷가에서 보냈다", "2040-10-06..2040-10-06 exact relative none"),
        Said("지난 주말도 바닷가에서 보냈다", "2040-10-06..2040-10-06 exact relative none"),
        Said("지난 주말인데 비가 왔다", "2040-10-06..2040-10-06 exact relative none"),
        Said("이번 주말여행은 즐거웠다", "2040-10-13..2040-10-13 exact relative none"),
        Said("이번 주말부부 모임에 갔다", "ask:noExpression"),
        Said("이번 달치를 냈다", "2040-10-01..2040-10-31 month relative none"),
        Said("작년의 크리스마스는 눈이 왔다", "2039-12-25..2039-12-25 exact relative none"),
        Said("올해로 이사 온 지 10년이 됐다", "2040-01-01..2040-12-31 year relative none"),
        Said("작년에 이사 온 지 10년이 됐다", "2039-01-01..2039-12-31 year relative none"),
    ])
    func whatFollowsATimeWord(_ x: Said) { x.check() }

    /// 앞 낱말의 끝 글자는 때 낱말에 붙지 않는다(「편지 지난주」는 지지난주가 아니다) — 홀로 선 「다 다음 주」는 다다음 주다.
    @Test(arguments: [
        Said("편지 지난주에 부쳤다", "2040-10-01..2040-10-07 month relative none"),
        Said("강아지 지난달에 데려왔다", "2040-09-01..2040-09-30 month relative none"),
        Said("배 어디 둘지 지난주에 정했다", "2040-10-01..2040-10-07 month relative none"),
        Said("A4지 지난주에 샀다", "2040-10-01..2040-10-07 month relative none"),
        Said("편지를 지지난주에 부쳤다", "2040-09-24..2040-09-30 month relative none"),
        Said("바쁘다 다음 주에 보자", "2040-10-15..2040-10-21 month relative none", direction: .future),
        Said("잔치 끝났다 다음 주부터 쉴 거다", "2040-10-15..2040-10-21 month relative none", direction: .future),
        Said("다다음 주에 보자", "2040-10-22..2040-10-28 month relative none", direction: .future),
        Said("다 다음 주에 보자", "2040-10-22..2040-10-28 month relative none", direction: .future),
    ])
    func whatStandsBeforeATimeWord(_ x: Said) { x.check() }

    /// 쉬었던 주 · 사람을 세는 「분」 · 「미납액 이월」은 때를 센 말이 아니다.
    @Test(arguments: [
        Said("휴가로 쉰 주 전에 이사했다", "ask:noExpression"),
        Said("아파서 쉰 주 뒤에 돌아왔다", "ask:noExpression"),
        Said("그 집은 쉰 주 전에 팔았다", "2039-10-26..2039-10-26 exact relative none"),
        Said("저는 두 분 전에 말했어요", "ask:noExpression"),
        Said("미납액 이월에 동의했다", "ask:noExpression"),
        Said("열 시 지난 밤에 떠났다", "ask:noExpression"),
        Said("삼 일 지난 밤에 전화가 왔다", "ask:noExpression"),
        Said("손님 두 분 전에 전화했다", "ask:noExpression"),
    ])
    func notCounted(_ x: Said) { x.check() }

    /// 낱말 사이를 여러 칸 띄워도 같은 글이다.
    @Test(arguments: [
        Said("이  달 안에 끝낸다", "2040-10-01..2040-10-31 month relative none", direction: .future),
        Said("다음  달  5일에 떠난다", "2040-11-05..2040-11-05 exact relative none", direction: .future),
        Said("내일  모레 간다", "2040-10-12..2040-10-12 exact relative none", direction: .future),
    ])
    func wideSpaces(_ x: Said) { x.check() }

    /// 어림한 거리가 자정에 걸치면 어느 날인지 몰라 묻는다 — 또렷이 센 거리는 자정을 넘어도 그 날이다.
    @Test(arguments: [
        ("몇 분 전에 배가 떠났다", 0, 6, "ask:noExpression"),
        ("몇 분 전에 배가 떠났다", 0, 12, "2040-10-10..2040-10-10 exact relative none"),
        ("30분쯤 전에 배가 떠났다", 0, 29, "ask:noExpression"),
        ("30분쯤 전에 배가 떠났다", 0, 45, "2040-10-10..2040-10-10 exact relative none"),
        ("30분 전에 배가 떠났다", 0, 29, "2040-10-09..2040-10-09 exact relative none"),
        ("30분 전에 배가 떠났다", 0, 31, "2040-10-10..2040-10-10 exact relative none"),
    ])
    func aboutMidnight(_ s: String, _ hour: Int, _ minute: Int, _ expect: String) {
        #expect(clock(s, hour, minute) == expect, "\(hour):\(minute) \(s)")
    }
    @Test func laterTodayEndsAtMidnight() {
        #expect(clock("이따가 출발할게", 12, 0, .future) == "2040-10-10..2040-10-10 exact relative none")
        #expect(clock("이따가 출발할게", 23, 59, .future) == "ask:noExpression")
    }
    private func clock(_ s: String, _ hour: Int, _ minute: Int, _ direction: SpokenReading.Direction = .past) -> String {
        answer(SpokenReading.read(s, now: day("2040-10-10", hour: hour).addingTimeInterval(Double(minute) * 60), zone: zone, context: .empty, direction: direction))
    }

    /// 앞에 말한 날에서 센 「…째 되는 날」도 첫날을 넣는다.
    @Test(arguments: [
        Said("2040년 10월 1일에 떠났고 사흘째 되는 날 닿았다", "2040-10-03..2040-10-03 exact relative soft"),
        Said("2040년 10월 1일에 떠났고 두세 날째 되는 날 닿았다", "2040-10-02..2040-10-03 circa relative soft"),
    ])
    func ordinalDays(_ x: Said) { x.check() }
}
