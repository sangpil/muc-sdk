import Foundation
import Testing
@testable import SpokenFacts

// 말한 되풀이 · 돈이 움직인 쪽. 문장은 모두 지은 것이다.

@Suite struct CadenceTests {
    static let said: [(String, SpokenMoney.Cadence?)] = [
        ("2주마다 5만 원씩 낸다", nil), ("두 달마다 3만 원 낸다", nil), ("3달마다 9만 원", nil), ("매해 30만 원 낸다", .yearly), ("토요일마다 8만 원 받는다", .weekly),
        ("공연마다 3만 원 쓴다", nil), ("생일날마다 5만 원 받는다", nil), ("그네를 매달았다. 3만 원 들었다", nil), ("풍선을 매달고 3만 원 냈다", nil), ("매달 아빠에게 30만 원 보낸다", .monthly),
        ("매달30만원 낸다", .monthly), ("달마다 3만 원 낸다", .monthly), ("매 달 3만 원", .monthly), ("주마다 2만 원", .weekly), ("한 달에 3만 원씩 낸다", .monthly),
        ("일주일에 2만 원씩 준다", .weekly), ("한 달에 36만 원 썼다", nil), ("영상 구독 월 17,000원", .monthly), ("3월 3만 원 썼다", nil), ("도매주문 30만 원 넣었다", nil),
        ("매년 1월에 72만 원을 낸다", .yearly), ("6개월에 36만 원 한 번에 냈다", nil), ("한 달에 두 번 5만 원씩", nil), ("한 달에 한 번 5만 원", .monthly), ("일주일에 세 번 만 원씩", nil),
        ("하루에 5천 원씩", .daily),
        // 여러 단위를 센 되풀이
        ("열두 달마다 3만 원 낸다", nil), ("열 두 달마다 3만 원 낸다", nil), ("이 주마다 3만 원 낸다", nil), ("삼 주마다 3만 원 낸다", nil), ("육 개월마다 3만 원", nil), ("두세 달마다 3만 원", nil),
        ("일주일마다 3만 원 낸다", .weekly), ("한 달마다 3만 원 낸다", .monthly), ("하루에 열두 번 만 원씩", nil),
        // 센 달과 날을 모두 합한 값은 되풀이되지 않는다
        ("한 달에 3만 원씩 여섯 달 냈다", nil), ("월 3만 원 석 달 치 결제했다", nil), ("월 3만 원씩 6개월 총 18만 원 냈다", nil), ("월 5만 원짜리 6개월권 25만 원에 결제했다", nil), ("하루에 만 원씩 닷새 냈다", nil),
        ("매달 전기세 3만 원 가스비 2만 원 합쳐서 5만 원 낸다", .monthly), ("매달 조카 둘한테 만 원씩 준다", .monthly), ("매달 3만 원씩 여섯 달 냈다", .monthly), ("매달 5만 원 내다가 3년 만에 4만 원으로 내렸다", .monthly),
    ]

    @Test(arguments: said) func cadence(_ s: String, _ v: SpokenMoney.Cadence?) { #expect(SpokenMoney.cadence(s) == v, "\(s)") }

    /// 저장 낱말 — 앱의 기록이 이 글자로 남는다.
    @Test func words() { #expect(SpokenMoney.Cadence.allCases.map(\.rawValue) == ["daily", "weekly", "monthly", "yearly"]) }
}

@Suite struct DirectionTests {
    static let said: [(String, SpokenMoney.Direction)] = [
        ("알바비 9만 원 받음", .incoming), ("이자 3만 원 들어옴", .incoming), ("어제 잇몸 관리를 받았다. 3만 원", .unknown), ("처음으로 상담을 받았다. 상담비 8만 원", .unknown),
        ("월급에서 5만 원 보냄", .outgoing), ("세뱃돈 5만 원 받음", .incoming), ("마사지 받고 7만 원 나왔다", .unknown), ("환불받은 3만 원", .incoming), ("3만 원 냄", .outgoing),
        ("상금 100만 원 받음", .incoming), ("3년 전 교정받은 이를 다시 손봤다. 400만 원", .unknown), ("용돈 3만 원 받았다", .incoming), ("아빠가 용돈 5만 원 주셨다", .incoming),
        ("할머니 댁에서 지냈는데 용돈 3만 원 받았다", .incoming), ("일기를 썼다. 용돈 3만 원 받았다", .incoming), ("자전거가 10만 원에 팔렸다", .incoming), ("보증금 500만 원 입금했다", .outgoing),
        ("집에 들어온 뒤 치킨 2만 원", .unknown), ("택시비 3만 원", .unknown), ("일을 끝냈다. 월급 200만 원 받았다", .incoming), ("가방을 꺼냈다. 용돈 3만 원 받았다", .incoming),
        ("드디어 해냈다! 상금 10만 원 받았다", .incoming), ("월급날 치킨 2만 원", .unknown), ("중고로 의자를 3만 원에 팔았다", .incoming), ("친구한테 3만 원 받았다", .incoming),
        ("친구한테 3만 원 보냈다", .outgoing), ("회비 3만 원 걷었다", .unknown), ("주차비 3만 원 나왔다", .unknown), ("용돈 3만 원 받아서 5천 원 썼다", .incoming),
        ("3만 원 냈는데 2만 원 돌려받았다", .outgoing), ("알바비 8만 원 받고 3만 원 썼다", .incoming), ("원고를 썼고 원고료 30만 원을 받았다", .incoming),
        ("화를 냈는데 용돈 3만 원 받았다", .incoming), ("한턱 냈다. 8만 원", .outgoing), ("축의금 냈다 10만 원", .outgoing), ("엄마가 5만 원 줬다", .incoming),
        ("엄마가 용돈 5만 원을 보냈다", .incoming), ("아빠가 10만 원 보내 줬다", .incoming), ("친구가 3만 원 갚았다", .incoming), ("동생한테 5만 원 줬다", .outgoing),
        ("엄마가 동생한테 5만 원 줬다", .unknown), ("내가 5만 원 보냈다", .outgoing), ("엄마가 아파서 3만 원 보냈다", .outgoing), ("엄마가 준 용돈 3만 원으로 책을 샀다", .outgoing),
        ("할머니께서 용돈 10만 원 주셨다", .incoming), ("할머니한테 5만 원을 용돈으로 받았다", .incoming), ("3만 원 친구한테 받았다", .incoming), ("만 원짜리 세 장 받았다", .incoming),
        ("10만원권 상품권 받았다", .incoming), ("10만 원짜리 상품권 두 장 받았다", .incoming), ("3만 원 내고 마사지 받았다", .outgoing), ("50% 할인받아 3만 원", .unknown),
        ("3만 원 할인받았다", .unknown),
        // 금액마다의 방향
        ("월세 94만 냈고 보너스 5만 원 받았다", .outgoing), ("용돈 5만 원 받았고 점심에 3만 썼다", .incoming), ("3만 원짜리 상품권 한 장 받는 대신 2만 원에 샀다", .outgoing),
        ("3만 원짜리 가방을 2만 원에 팔았고 5만 원 썼다", .incoming), ("이모가 5만 원을 조카한테 줬다", .unknown), ("이모가 5만 원을 나한테 줬다", .incoming),
        ("이모가 5만 원 줬고 나도 냈다", .incoming), ("이모가 5만 원 주고 갔다", .incoming), ("이모가 5만 원을 함께 줬다", .incoming), ("3만 원 주고 샀다", .outgoing),
        ("3만 원 주고 왔다", .outgoing), ("택시비 3만 원 쓰고 용돈 5만 원 받았다", .outgoing), ("택시비 3만 원, 용돈 5만 원 받았다", .unknown), ("택시비 3만 원. 용돈 5만 원 받았다", .unknown),
        ("이모가 보낸 3만 원이 통장에 들어왔다", .incoming), ("이모가 보낸 3만 원", .incoming), ("만 원짜리 두 개 사 먹었다", .outgoing), ("이모가 나한테 3만 원 보냈다", .incoming),
        ("이모가 어제 저한테 5만 원 주셨다", .incoming), ("이모가 조카한테 5만 원 보냈다", .unknown),
        // 벌여 말한 금액 · 이은 말 뒤의 받는 이
        ("택시비 3만 원, 월급 5만 원 받았다", .unknown), ("택시비 3만 원과 통행료 5천 원을 냈다", .outgoing), ("10만 원짜리 코트를 입고 5만 원에 팔았다", .incoming),
        ("이모가 용돈 5만 원 줬고 조카한테 3만 원 줬다", .incoming), ("이모가 용돈 5만 원 줬어 조카한테", .unknown),
        // 벌여 말한 물건 — 함께 치른 값 · 다른 물건의 값
        ("3만 원짜리 책과 5만 원짜리 가방을 샀다", .outgoing), ("3만 원짜리 책, 5만 원짜리 가방을 샀다", .outgoing), ("3만 원짜리 밥 먹고, 5만 원 받았다", .unknown),
    ]

    @Test(arguments: said) func direction(_ s: String, _ v: SpokenMoney.Direction) { #expect(SpokenMoney.direction(s) == v, "\(s)") }

    /// 저장 낱말 — 들어옴 · 나감은 앱의 기록과 같은 글자다.
    @Test func words() { #expect(SpokenMoney.Direction.allCases.map(\.rawValue) == ["in", "out", "unknown"]) }
}
