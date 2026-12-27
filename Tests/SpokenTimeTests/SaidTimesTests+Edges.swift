import Foundation
import Testing
@testable import SpokenTime

// 낱말의 자리 — 때 낱말은 원문의 낱말 경계에서 시작하고 끝난다(이웃한 두 낱말에 걸치거나 다른 낱말 속에 든 것은 때가 아니다).

extension SaidTimesTests {
    /// 「지난 · 이번 · 다음 · 올」 뒤에 띄어 쓴 낱말이 「주 · 달 · 해」로 시작만 하면 때가 아니다.
    @Test(arguments: [
        "이번 주문은 늦게 왔다", "이번 주문을 적었다", "이번 주식을 팔았다", "이번 주방 일을 마쳤다", "이번 주말농장에 들렀다",
        "지난 주인이 남긴 의자다", "지난 주행 기록을 적었다", "다음 주자가 달렸다", "다음 주간지를 골랐다", "이번 주의 사항을 읽었다",
        "이번 달걀은 작다", "이번 달리기는 길었다", "지난 달맞이 잔치에 갔다", "이번 달래 무침을 먹었다", "이번 해결책을 적었다",
        "지난 해외여행은 길었다", "지난 해변의 밤이 그립다", "지난 해일이 컸다", "올 해변은 조용하다", "올 해돋이는 흐렸다",
        "제작 년도를 적었다", "시작 년도를 적었다", "국내 년도별 표를 봤다",
    ])
    func aSpacedNounIsNotATime(_ s: String) { #expect(said(s) == "ask:noExpression", "\(s)") }

    /// 띄어 쓴 때 낱말은 토씨 · 이다 꼴 · 때를 좁히는 말이 붙어도 그대로 때다.
    @Test(arguments: [
        ("이번 주까지만 쉰다", "2040-10-08..2040-10-14 month relative none"),
        ("이번 주내내 비가 왔다", "2040-10-08..2040-10-14 month relative none"),
        ("이번 주월요일에 만났다", "2040-10-08..2040-10-08 exact relative none"),
        ("잔치가 다음 주래", "2040-10-15..2040-10-21 month relative none"),
        ("잔치가 다음 주잖아", "2040-10-15..2040-10-21 month relative none"),
        ("잔치가 다음 주인 줄 알았다", "2040-10-15..2040-10-21 month relative none"),
        ("지난 달이었어", "2040-09-01..2040-09-30 month relative none"),
        ("이번 달말일에 냈다", "2040-10-01..2040-10-31 month relative none"),
        ("이번 달들어 자주 걸었다", "2040-10-01..2040-10-31 month relative none"),
        ("지난 해보다 바쁘다. 만난 건 지난 해일 거야", "2039-01-01..2039-12-31 year relative none"),
        ("올 해까지 가꾼다", "2040-01-01..2040-12-31 year relative none"),
        ("작 년에 심었다", "2039-01-01..2039-12-31 year relative none"),
        ("재작 년에 심었다", "2038-01-01..2038-12-31 year relative none"),
        ("내 년이면 끝난다", "2041-01-01..2041-12-31 year relative none"),
        ("내후 년에 심는다", "2042-01-01..2042-12-31 year relative none"),
    ])
    func aSpacedTimeKeepsItsEndings(_ s: String, _ expect: String) { #expect(said(s) == expect, "\(s)") }

    /// 붙여 쓴 글에서도 다른 낱말 속에 든 때 낱말은 때가 아니다 — 앞이 토씨 · 사람 · 다른 때 낱말이면 때다.
    @Test(arguments: [
        ("이번주문은 늦게 왔다", "ask:noExpression"), ("지난해외여행은 길었다", "ask:noExpression"), ("올해변은 조용하다", "ask:noExpression"),
        ("국내일주를 마쳤다", "ask:noExpression"), ("실내일기를 적었다", "ask:noExpression"), ("교내일람표를 붙였다", "ask:noExpression"),
        ("언어제한을 풀었다", "ask:noExpression"), ("단어제출을 마쳤다", "ask:noExpression"), ("글을 이어제작했다", "ask:noExpression"),
        ("블로그제목을 지었다", "ask:noExpression"), ("태그제거를 마쳤다", "ask:noExpression"), ("댓글피해를 적었다", "ask:noExpression"),
        ("네모레고를 쌓았다", "ask:noExpression"), ("내일정을 적었다", "ask:noExpression"), ("내일자리를 얻었다", "ask:noExpression"),
        ("오늘날의 섬을 그렸다", "ask:noExpression"), ("그제야 웃었다", "ask:noExpression"), ("제작년도를 적었다", "ask:noExpression"),
        ("이번주에 만났다", "2040-10-08..2040-10-14 month relative none"), ("올해에 심었다", "2040-01-01..2040-12-31 year relative none"),
        ("동생이어제 왔다", "2040-10-09..2040-10-09 exact relative none"), ("삼촌이랑내일 만난다", "2040-10-11..2040-10-11 exact relative none"),
        ("동무가그제 갔다", "2040-10-08..2040-10-08 exact relative none"), ("내일자리 있나", "2040-10-11..2040-10-11 exact relative none"),
        ("모레부터 쉰다", "2040-10-12..2040-10-12 exact relative none"), ("글피부터 쉰다", "2040-10-13..2040-10-13 exact relative none"),
    ])
    func aTimeInsideAnotherWord(_ s: String, _ expect: String) { #expect(said(s) == expect, "\(s)") }

    /// 센 수 뒤의 「전 · 뒤 · 후」가 다른 낱말의 첫 글자면 거리가 아니다.
    @Test(arguments: [
        ("4년 후원했다", "ask:noExpression"), ("4년 후임을 가르쳤다", "ask:noExpression"), ("4년 후반에 접어들었다", "ask:noExpression"),
        ("사흘 뒤척였다", "ask:noExpression"), ("이틀 뒤늦게 알았다", "ask:noExpression"), ("한 달 뒤뜰을 가꿨다", "ask:noExpression"),
        ("세 달 전시를 열었다", "ask:noExpression"),
        ("4년 뒤에야 돌아온다", "2044-01-01..2044-12-31 year relative none"), ("사흘 뒤쯤 간다", "2040-10-13..2040-10-13 exact relative soft"),
        ("4년 뒤에 봄옷을 산다", "2044-01-01..2044-12-31 year relative none"), ("4년 전오늘 배를 탔다", "2036-10-10..2036-10-10 exact relative none"),
    ])
    func aWordAfterACountedNumber(_ s: String, _ expect: String) { #expect(said(s, direction: .future) == expect, "\(s)") }

    /// 「다다음 달」은 두 달 뒤다 · 달의 날도 그 달에 선다.
    @Test(arguments: [
        ("다다음 달에 배를 탄다", "2040-12-01..2040-12-31 month relative none"), ("다다음달 5일에 배를 탄다", "2040-12-05..2040-12-05 exact relative none"),
        ("다음 달에 배를 탄다", "2040-11-01..2040-11-30 month relative none"),
    ])
    func theMonthAfterNext(_ s: String, _ expect: String) { #expect(said(s, direction: .future) == expect, "\(s)") }

    /// 끝 날도 띄어 쓴 글에서 읽는다 — 「말」 뒤의 낱말 · 두 낱말에 걸친 날 · 끝 앞의 거리가 이웃 낱말에 묻히지 않고, 시작보다 앞선 때는 끝이 아니다.
    @Test(arguments: [
        ("2085년부터 2087년 말 우리 모임까지", "2087-10-01 circa"), ("2085년 3월부터 5월 말 우리 모임까지", "2085-05-21 circa"),
        ("2085년 3월 1일부터 사흘 뒤 그 제품이 나올 때까지", "2085-03-04 exact"), ("2085년부터 87 년에 연 잔치까지", "2087-01-01 year"),
        ("2085년 3월부터 2060년대까지", "-"),
    ])
    func theEndReadsTheSpacedText(_ s: String, _ expect: String) {
        let now = day("2090-10-10"), start = SpokenReading.day(s, now: now, zone: zone)
        #expect(SpokenReading.end(s, start: start, now: now, zone: zone).map(shown) ?? "-" == expect, "\(s)")
    }
}
