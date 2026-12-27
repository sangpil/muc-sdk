import Foundation
import Testing
@testable import SpokenTime

// 말한 때 읽기 — 「전」의 경계 · 사건에서 · 지금에서 센 때.

extension SpokenReadingTests {
    /// 「전」이 다른 낱말의 첫 글자면 때가 아니다 — 앞의 날은 남는다.
    @Test(arguments: [
        ("세 달 전시를 봤다", "ask:noExpression"),
        ("세 달 전세를 살았다", "ask:noExpression"),
        ("세 달 전쟁 영화를 봤다", "ask:noExpression"),
        ("몇 달 전시를 준비했다", "ask:noExpression"),
        ("두 주 전국 일주를 했다", "ask:noExpression"),
        ("3일 전주에 다녀왔다", "ask:noExpression"),
        ("두 달 전부 정리했다", "ask:noExpression"),
        ("한 달 전화를 안 받았다", "ask:noExpression"),
        ("이틀 전시회를 열었다", "ask:noExpression"),
        ("일주일 전지훈련을 갔다", "ask:noExpression"),
        ("5월 3일 전시회에 갔다", "2040-05-03..2040-05-03 exact absolute none"),
        ("3일 전에 전시를 봤다", "2040-10-07..2040-10-07 exact relative none"),
    ])
    func beforeLetterOfAnotherWord(_ s: String, _ expect: String) { #expect(said(s) == expect, "\(s)") }

    /// 「전」 뒤가 끝 · 빈칸 · 조사 · 부호면 때 그대로다 · 곁의 다른 셈도 그대로다.
    @Test(arguments: [
        ("세 달 전에", "2040-07-01..2040-07-31 month relative none"),
        ("세달전", "2040-07-01..2040-07-31 month relative none"),
        ("석 달 전쯤", "2040-07-01..2040-07-31 circa relative soft"),
        ("이주 전에", "2040-09-26..2040-09-26 exact relative none"),
        ("이 주 전", "2040-09-26..2040-09-26 exact relative none"),
        ("사흘 전부터", "2040-10-07..2040-10-07 exact relative none"),
        ("1년 전의", "2039-01-01..2039-12-31 year relative none"),
        ("두 달 뒤에", "2040-12-01..2040-12-31 month relative none"),
        ("세 달 안에", "ask:noExpression"),
        ("앞으로 이 주 안에", "ask:noExpression"),
        ("세계 일주 후에", "ask:noExpression"),
        ("세 달 전이었다", "2040-07-01..2040-07-31 month relative none"),
        ("세 달 전부터 다녔다", "2040-07-01..2040-07-31 month relative none"),
        ("세 달 전, 처음 갔다", "2040-07-01..2040-07-31 month relative none"),
        ("세 달 전만 해도 몰랐다", "2040-07-01..2040-07-31 month relative none"),
        ("세 달 전인 7월에", "2040-07-01..2040-07-31 month absolute none"),
        ("세 달 전마다 그랬다", "2040-07-01..2040-07-31 month relative none"),
        ("세 달 전조차 그랬다", "2040-07-01..2040-07-31 month relative none"),
        ("세 달 전뿐 아니라", "2040-07-01..2040-07-31 month relative none"),
        ("세 달 전치고 선명하다", "2040-07-01..2040-07-31 month relative none"),
        ("3년 전마다 갔다", "2037-01-01..2037-12-31 year relative none"),
    ])
    func beforeWithAParticle(_ s: String, _ expect: String) { #expect(said(s) == expect, "\(s)") }

    /// 앞 사건에서 센 때는 기준 시각에서 세지 않는다 — 앞 사건을 날로 못 풀면 날을 내지 않고 키가 있으면 그 키를 묻는다.
    @Test(arguments: [
        ("결혼하고 세 달 뒤에 이사했다", "ask:needsAnchor:wedding"),
        ("결혼한 뒤 세 달 뒤에 이사했다", "ask:needsAnchor:wedding"),
        ("결혼하고, 세 달 뒤에 이사했다", "ask:needsAnchor:wedding"),
        ("결혼하고 두세 달 뒤에 이사했다", "ask:needsAnchor:wedding"),
        ("결혼하고 서너 달 뒤에 이사했다", "ask:needsAnchor:wedding"),
        ("결혼하고 1년 6개월 뒤에 이사했다", "ask:needsAnchor:wedding"),
        ("결혼하고 3년 뒤에 이사했다", "ask:needsAnchor:wedding"),
        ("아이를 낳고 3년 뒤에 이사했다", "ask:needsAnchor:childbirth"),
        ("결혼 3년 뒤에 옮겼다", "ask:needsAnchor:wedding"),
        ("졸업식 이후 두 달 뒤에 취직했다", "ask:noExpression"),
        ("그 이후 세 달 뒤에 이사했다", "ask:noExpression"),
        ("입영 세 달 뒤에 면회를 갔다", "ask:needsAnchor:military-enlist"),
        ("결혼하고 세 달 안에 이사했다", "ask:needsAnchor:wedding"),
        ("졸업하고 나서 1년 후에 취업했다", "ask:noExpression"),
        ("그 뒤 세 달 후에 이사했다", "ask:noExpression"),
        ("그로부터 세 달 뒤에 이사했다", "ask:noExpression"),
        ("입사 3개월 후에 승진했다", "ask:needsAnchor:first-job"),
        ("퇴사하고 두 주 뒤에 여행을 갔다", "ask:noExpression"),
        ("수술 받고 한 달 후에 회복했다", "ask:noExpression"),
        ("아이를 낳은 지 100일 뒤에 잔치를 했다", "ask:needsAnchor:childbirth"),
        ("이사 간 지 두 달 후에 고양이를 들였다", "ask:needsAnchor:move"),
        ("결혼식 3일 뒤에 여행을 갔다", "ask:needsAnchor:wedding"),
        ("결혼하기 세 달 전에 이사했다", "ask:needsAnchor:wedding"),
        ("이사 사흘 전부터 아팠다", "ask:needsAnchor:move"),
    ])
    func countedFromAnUnknownEvent(_ s: String, _ expect: String) {
        #expect(said(s) == expect, "\(s)")
        #expect(SpokenReading.day(s, now: day("2040-10-10"), zone: zone) == nil, "\(s)")
    }

    /// 앞 사건의 때만 말했으면 그 때를 센 거리만큼 민다 — 지난 일인데 오늘 뒤면 묻는다 · 센 토막 뒤의 제 날은 남는다.
    @Test(arguments: [
        ("작년에 결혼하고 세 달 뒤에 이사했다", "2039-04-01..2040-03-31 circa relative soft"),
        ("3월에 결혼하고 세 달 뒤에 이사했다", "2040-06-01..2040-06-30 circa relative soft"),
        ("5월 3일에 결혼하고 사흘 뒤에 떠났다", "2040-05-06..2040-05-06 exact relative soft"),
        ("어제 퇴원하고 3일 뒤에 다시 갔다", "ask:conflict"),
        ("올해 1월에 이사하기 사흘 전에 아팠다", "2039-12-29..2040-01-28 circa relative soft"),
        ("결혼하고 세 달 뒤인 5월 6일에 떠났다", "2040-05-06..2040-05-06 exact absolute none"),
        ("결혼하고 세 달 뒤에 작년에 만난 친구를 봤다", "ask:needsAnchor:wedding"),
    ])
    func countedFromADatedEvent(_ s: String, _ expect: String) { #expect(said(s) == expect, "\(s)") }

    /// 맥락의 기준 사건에서 센 때는 그 날에서 센 값이다.
    @Test func countedFromAContextEvent() {
        #expect(said("결혼하고 세 달 뒤에 이사했다", "full", now: later) == "2082-01-01..2082-01-31 month lifeEvent none")
        #expect(said("결혼하고 3년 뒤에 이사했다", "full", now: later) == "2084-01-01..2084-12-31 year lifeEvent none")
        #expect(said("결혼 1년 뒤에 옮겼다", "full", now: later) == "2082-01-01..2082-12-31 year lifeEvent none")
    }

    /// 앞 사건이 아닌 말 뒤의 셈은 기준 시각에서 센다.
    @Test(arguments: [
        ("지금부터 세 달 뒤에 만난다", "2041-01-01..2041-01-31 month relative none"),
        ("오늘부터 사흘 뒤에 간다", "2040-10-13..2040-10-13 exact relative none"),
        ("친구하고 3일 뒤에 만난다", "2040-10-13..2040-10-13 exact relative none"),
        ("엄마하고 3일 뒤에 여행 간다", "2040-10-13..2040-10-13 exact relative none"),
        ("내일 말고 3일 뒤에 만난다", "2040-10-13..2040-10-13 exact relative none"),
        ("오후 3일 뒤에 간다", "2040-10-13..2040-10-13 exact relative none"),
        ("사흘 뒤에 결혼한다", "2040-10-13..2040-10-13 exact relative none"),
        ("시간이 없어서 3일 뒤에 만나기로 했다", "2040-10-13..2040-10-13 exact relative none"),
        ("예약했는데 사흘 뒤에 간다", "2040-10-13..2040-10-13 exact relative none"),
        ("오늘은 바쁘고 3일 뒤에 만나자", "2040-10-10..2040-10-10 exact relative none"),   // 지난 일을 읽으면 앞날은 물러난다
        ("아침 먹고 3일 뒤에 병원에 간다", "2040-10-13..2040-10-13 exact relative none"),
        ("할머니하고 3일 뒤에 만난다", "2040-10-13..2040-10-13 exact relative none"),
        ("선생님하고 3일 뒤에 만난다", "2040-10-13..2040-10-13 exact relative none"),
        ("수술 3일 뒤에 받는다", "2040-10-13..2040-10-13 exact relative none"),
        ("수술 세 달 전에 받았다", "2040-07-01..2040-07-31 month relative none"),
        ("결혼 3년 전에 했다", "2037-01-01..2037-12-31 year relative none"),
        ("달리기 세 달 전에 시작했다", "2040-07-01..2040-07-31 month relative none"),
        ("소나기 사흘 전에 왔다", "2040-10-07..2040-10-07 exact relative none"),
    ])
    func countedFromNow(_ s: String, _ expect: String) { #expect(said(s) == expect, "\(s)") }
}
