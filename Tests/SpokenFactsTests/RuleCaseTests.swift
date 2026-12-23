import Foundation
import Testing
@testable import SpokenFacts

// 소비자의 규칙 시험과 같은 꼴의 문장 — 한 줄에서 금액 · 되풀이 · 방향 · 사람을 함께 잰다. 문장은 모두 지은 것이다.
// 방향 칸은 말한 그대로다: 말하지 않은 방향은 unknown 이다(소비자는 그것을 나간 돈으로 센다).

@Suite struct RuleCaseTests {
    struct Case: Sendable, CustomTestStringConvertible {
        let text: String
        var amount: Int?
        var cadence: SpokenMoney.Cadence?
        var direction = ""
        var people: [String] = []
        var testDescription: String { text }
        init(_ text: String, _ amount: Int? = nil, _ cadence: SpokenMoney.Cadence? = nil, _ direction: String = "", _ people: [String] = []) {
            (self.text, self.amount, self.cadence, self.direction, self.people) = (text, amount, cadence, direction, people)
        }
    }

    static let cases: [Case] = [
        Case("어제 회사 동료 태윤이랑 저녁 먹었다.", nil, nil, "", ["태윤"]),
        Case("지난주 목요일에 아빠랑 바다 가서 국수 먹었다. 13만 원 냈다.", 130_000, nil, "out", ["아빠"]),
        Case("열흘 전에 첫 월급 받았다. 250만 원.", 2_500_000, nil, "in"),
        Case("지난달에 수영장을 등록했다. 6개월에 43만 원 한 번에 냈다.", 430_000, nil, "out"),
        Case("작년에 가족들이랑 섬에 다녀왔다.", nil, nil, "", ["가족"]),
        Case("재작년 첫눈 오던 날 은채한테 고백했다.", nil, nil, "", ["은채"]),
        Case("매달 20일에 월세 55만 원이 나간다.", 550_000, .monthly, "out"),
        Case("어제 중고 거래로 책상 팔고 31만 원 받았다.", 310_000, nil, "in"),
        Case("9월 마지막 주에 3박 4일 출장을 다녀왔다."),
        Case("오늘 아침 준호 선배한테 차를 샀다. 5천5백 원.", 5_500, nil, "out", ["준호"]),
        Case("매년 2월에 자전거 보험료 62만 원을 낸다.", 620_000, .yearly, "out"),
        Case("삼 주 전에 새 동네로 이사를 했다."),
        Case("다다음 주 화요일에 시험이 있다."),
        Case("이번 달 말까지 보증금 200만 원을 부쳐야 한다.", 2_000_000, nil, "out"),
        Case("나흘 전에 장터에서 만 원짜리 두 개를 주고 모자를 샀다.", 20_000, nil, "out"),
        Case("2억 3천에 전세 계약을 했다.", 230_000_000, nil, "unknown"),
        Case("다음 주 수요일에 민재와 서진이랑 연극을 보기로 했다.", nil, nil, "", ["민재", "서진"]),
        Case("매주 일요일 삼촌 가게에서 알바로 7만 원씩 받는다.", 70_000, .weekly, "in", ["삼촌"]),
        Case("반년 전에 이직했다"),
        Case("3년 전에 상혁이랑 같이 대학 졸업함", nil, nil, "", ["상혁"]),
        Case("재작년 6월 아파트 샀다. 4억 3천만 원", 430_000_000, nil, "out"),
        Case("어제 천 원짜리 네 개로 붕어빵 사 먹음", 4_000, nil, "out"),
        Case("나흘 전 실장님한테 보너스 백만 원 받음", 1_000_000, nil, "in", ["실장님"]),
        Case("이번 주말 아람 누나랑 산에 2박 3일", nil, nil, "", ["아람"]),
        Case("다음 달에 유빈이랑 섬 여행 간다. 배표 44만 원 결제했다.", 440_000, nil, "out", ["유빈"]),
        Case("어제 조카 소희한테 용돈 5만 원 보냈다.", 50_000, nil, "out", ["소희"]),
        Case("매달 25일에 월급 280만 원이 들어온다.", 2_800_000, .monthly, "in"),
        Case("매달 5일 월세 50만 원 낸다", 500_000, .monthly, "out"),
        Case("매주 토요일 알바비 8만 원 들어옴", 80_000, .weekly, "in"),
        Case("내년 3월부터 매달 보험료 45만 원", 450_000, .monthly, "unknown"),
        Case("다음 달부터 매달 5일 적금 10만 원", 100_000, .monthly, "unknown"),
        Case("오늘부터 매일 만 보 걷기"),
        // 돈 · 사람처럼 생긴 말
        Case("10월 3일 원고 마감했다"), Case("회사원 모임에 나갔다"), Case("3일 만에 책을 다 읽었다"), Case("몇 달 전에 이직했다"), Case("2주일 전에 이사했다"), Case("내년 3월 5일 결혼식"),
        Case("어제 귤 2 박스 샀다"), Case("10월 3일에 2박스 주문했다"),
        Case("카페 커피 1.5만 원 결제", 15_000, nil, "out"), Case("1.5억에 집을 샀다", 150_000_000, nil, "out"),
        Case("작년 12월 25일 가족 모임", nil, nil, "", ["가족"]),
        Case("철봉에 매달려 10분 버텼다. 3만 원 냈다", 30_000, nil, "out"),
        Case("매일 커피값 5천 원", 5_000, .daily, "unknown"),
        Case("민수 씨랑 점심 먹었다", nil, nil, "", ["민수"]), Case("민수씨랑 점심 먹었다", nil, nil, "", ["민수"]),
        Case("카페랑 병원 들렀다"),
        Case("아빠랑\n지훈이랑 저녁 먹었다", nil, nil, "", ["아빠", "지훈"]),
        Case("아빠랑 형이랑 같이 등산을 시작했다.", nil, nil, "", ["아빠", "형"]),
        Case("엊그제 마트에서 3만 5천 원 썼다.", 35_000, nil, "out"),
        Case("매일 커피 4천 원", 4_000, .daily, "unknown"), Case("매달 월세 65만 원", 650_000, .monthly, "unknown"),
    ]

    @Test(arguments: cases) func readsEveryColumn(_ c: Case) {
        let amount = SpokenMoney.amount(c.text)
        #expect(amount == c.amount)
        if amount != nil {
            #expect(SpokenMoney.cadence(c.text) == c.cadence)
            #expect(SpokenMoney.direction(c.text).rawValue == c.direction)
        }
        #expect(SpokenPeople.names(c.text) == c.people)
    }

    @Test(arguments: [("12만 원", 120_000), ("4천5백 원", 4_500), ("280만 원.", 2_800_000), ("1,890,000원", 1_890_000), ("6개월에 36만 원 한 번에 냈다", 360_000),
                      ("매달 25일에 월세 65만 원이 나간다", 650_000), ("3만원", 30_000), ("만 원짜리 두 개를 주고", 20_000), ("1억 3천에 전세", 130_000_000), ("3억 2천만 원", 320_000_000), ("백만 원", 1_000_000),
                      // 값표 뒤의 개수
                      ("만 원짜리 일곱 개", 70_000), ("5천원짜리 일곱 개", 35_000), ("6만 원짜리 신발 한 켤레", 60_000), ("5천원짜리 열한 개", 55_000), ("5천원짜리 열두 개", 60_000), ("5천원짜리 스무 개", 100_000),
                      ("5천원짜리 서른 개", 150_000), ("5천원짜리 열 두 개", 60_000), ("3천원짜리 열 개", 30_000), ("한 그릇 8천원짜리", 8_000), ("두 개에 만 원", 10_000), ("8천원짜리 샀다", 8_000),
                      ("5천원짜리 양말 두 켤레 샀다", 10_000), ("천원짜리 열두 개", 12_000), ("만원짜리 스무 장", 200_000), ("3천원짜리 서른한 개", 93_000), ("3만 원짜리 일곱 개", 210_000)] as [(String, Int)])
    func amounts(_ s: String, _ v: Int) { #expect(SpokenMoney.amount(s) == v, "\(s)") }

    /// 개수를 하나로 읽지 못하면 단가를 내지 않는다.
    @Test func piecesUnread() { #expect(SpokenMoney.amount("5천원짜리 몇 개 샀다") == nil) }
}
