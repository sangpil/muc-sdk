import Testing
@testable import SpokenFacts

// 말의 꼴이 갈리는 문장 — 모은 돈 · 임자 · 하지 않은 일 · 값표 · 거스름돈 · 글자의 꼴 · 이름을 끊는 자리. 문장은 모두 지은 것이다.

@Suite struct HeardFormsTests {
    /// 여럿이 모은 돈은 내 돈이 아니고 뒤에 댄 내 몫이 답이다. 다른 것들을 모은 합이 앞의 금액도 셌는지 갈리면 비운다.
    @Test(arguments: [
        ("선물값 90만 원 모았는데 나는 35만 원 보탰어", 350_000), ("선물값 90만 원 모았는데 나는 35만 원 냈어", 350_000), ("회비 60만 원 걷었는데 내가 5만 원 냈다", 50_000),
        ("택시비 3만 원 냈다. 교회와 복지관 몫을 합쳐 총 5만 원 기부했다", nil), ("택시비 3만 원 냈다. 정산을 해서 총 5만 원 줬다", nil), ("택시비 3만 원 냈다. 수수료까지 합쳐 총 5만 원 냈다", 50_000),
    ] as [(String, Int?)]) func pooled(_ s: String, _ v: Int?) {
        #expect(SpokenMoney.amount(s) == v, "\(s)")
        #expect(SpokenMoney.direction(s) == .outgoing, "\(s)")
    }

    /// 남의 돈 — 끝 글자가 풀이말과 같은 이름 · 문장 끝으로 뺀 받는 이 · 「갚을 돈 … 혼자 갚았다」.
    @Test(arguments: [
        "이준하는 3만 원 냈다", "정지선이 정말 3만 원 냈다", "나한테 줬고 엄마가 5만 원을 보냈어, 동생에게", "형이 갚을 돈 5만 원 있었는데 혼자 갚았다", "형이 받을 돈 5만 원 있었는데 혼자 받았다",
    ]) func others(_ s: String) {
        #expect(SpokenMoney.isMine(s) == false, "\(s)")
        #expect(SpokenMoney.direction(s) == .unknown, "\(s)")
    }

    /// 값표 · 견적과 치른 값 — 뒤에 댄 값이 치른 값이고, 쓰지 않은 행사와 받지 못한 할인은 셈에 넣지 않는다.
    @Test(arguments: [
        ("견적 40만 원 받고 새 에어컨을 샀다", 400_000), ("견적 40만 원 받고 어제 에어컨을 샀다", 400_000), ("견적 40만 원 받고 에어컨을 주문했다", 400_000), ("견적 200만 원 받고 절반만 먼저 결제했다", nil), ("견적 200만 원 받고 조금을 결제했다", nil),
        ("3천 원을 반액 할인권 값으로 지불했다", 3000), ("배송비 3천 원 별도로 2만 원 냈다", 20_000), ("정가 10만 원짜리를 반값에 샀는데 추가 20% 할인은 못 받고 10% 할인도 못 받았다", 50_000),
        ("5천 원짜리 1+1안줘서 두 잔 샀다", 10_000), ("5천 원짜리 1+1안된대서 두 잔 샀다", 10_000), ("5천 원짜리 1+1행사 끝났대서 두 잔 샀다", 10_000),
    ] as [(String, Int?)]) func priced(_ s: String, _ v: Int?) { #expect(SpokenMoney.amount(s) == v, "\(s)") }

    @Test func quoteBoughtElsewhereIsNotPaid() { #expect(!SpokenMoney.isMine("견적 40만 원 받고 다른 데서 샀다")) }

    @Test(arguments: ["택시 안 타서 3만 원 굳었다", "점심 안 사 먹어서 만 원 굳음"]) func savedMoneyDidNotMove(_ s: String) { #expect(!SpokenMoney.isMine(s), "\(s)") }

    /// 거스름돈은 같은 곳의 거래에서만 빼고, 낱값은 값을 매긴 물건을 센 수만 곱한다.
    @Test(arguments: [
        ("편의점 가기 전에 카페에서 커피값 3만 원을 카드로 결제했다. 편의점에서 거스름돈 2천 원을 받았다", 30_000),
        ("편의점 가기 전에 카페에서 커피값 3만 원을 카드로 결제했다. 저 편의점에서 거스름돈 2천 원을 받았다", 30_000),
        ("편의점에서 동생이랑 먹을 삼각김밥하고 컵라면하고 우유하고 과자 몇 봉지를 골라 담고 계산대에 올려놓은 다음 만 원을 냈다. 편의점에서 거스름돈 2천 원을 받았다", 8000),
        ("커피 한 잔에 5천 원인데 점심 두 개랑 커피 한 잔을 주문했다", nil), ("커피 한 잔에 5천 원인데 형은 두 잔 샀고 나는 커피 한 잔 냈다", 5000),
    ] as [(String, Int?)]) func changeAndPieces(_ s: String, _ v: Int?) {
        #expect(SpokenMoney.amount(s) == v, "\(s)")
        #expect(SpokenMoney.direction(s) == .outgoing, "\(s)")
    }

    /// 되묻는 값 · 일하지 않은 날의 하루 값은 비운다.
    @Test(arguments: [
        "용돈 이십만원 드렸나 삼십만원 드렸나", "일당 10만 원인데 사흘 못벌었다", "하루 5만 원씩 받는데 이틀 못벌었다",
    ]) func unsettled(_ s: String) { #expect(SpokenMoney.amount(s) == nil, "\(s)") }

    /// 아직 쓰지 않은 돈을 묻는 말은 방향을 모른다.
    @Test(arguments: [
        "이거 어떻게 쓰는 거야?", "3만 원은 어떻게 쓰는 거야?", "5만 원 써야 해?", "5만 원 써도 돼?", "돈 3만 원 내야 하나",
    ]) func asked(_ s: String) { #expect(SpokenMoney.direction(s) == .unknown, "\(s)") }

    /// 「3만」처럼 단위가 빠진 수는 치름이 바로 이어져도 셈 이름 뒤에서는 값이 아니고, 전각 쉼표는 쉼표로 읽는다.
    @Test(arguments: [
        ("좋아요 3만 보냈다", nil), ("조회 수 3만 나왔다", nil), ("승객이 3만 냈다", 30_000), ("구독자 3만 넘어서 2만 원 썼다", 20_000),
        ("1，234원 냈다", 1234), ("3，000원 냈다", 3000), ("3，4만 원 냈다", nil),
    ] as [(String, Int?)]) func tallies(_ s: String, _ v: Int?) { #expect(SpokenMoney.amount(s) == v, "\(s)") }

    /// 낱말이기도 한 성명은 쉼표로 벌이고 수를 말하면 이름이다. 「…하고」 뒤의 풀이말과 수에 말한 이가 낄 수 있는 「…랑」 벌임은 이름을 더하지 않는다.
    @Test(arguments: [
        ("이슬비, 알렉스 둘이서 작업했다", ["이슬비", "알렉스"]), ("이모가 퇴원하고 만났다", ["이모"]), ("민수랑 치킨 둘이서 먹었다", ["민수"]),
    ]) func names(_ s: String, _ v: [String]) { #expect(SpokenPeople.names(s) == v, "\(s)") }

    /// 내 돈이 남는 곁의 꼴 — 누가 갚고 받았는지와 받는 이가 어느 일의 것인지.
    @Test(arguments: [
        ("낮에 민수가 커피값 4천 원 갚았고 저녁엔 내가 민수한테 밥값 만 원 줬다", 4000, SpokenMoney.Direction.incoming), ("형이 받을 돈 5만 원 있었는데 혼자 갚았다", 50_000, .outgoing), ("3만 원 줬어, 나한테", 30_000, .incoming),
    ]) func mine(_ s: String, _ v: Int, _ way: SpokenMoney.Direction) {
        #expect(SpokenMoney.amount(s) == v, "\(s)")
        #expect(SpokenMoney.direction(s) == way, "\(s)")
        #expect(SpokenMoney.isMine(s), "\(s)")
    }
}
