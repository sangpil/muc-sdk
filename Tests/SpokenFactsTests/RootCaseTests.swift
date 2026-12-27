import Testing
import SpokenFacts

/// 같은 뜻의 여러 말투와 뒤집히면 안 되는 이웃을 갈래마다 함께 붙든다 — 한 쪽만 넓히는 규칙은 이웃에서 걸린다.
@Suite struct RootCaseTests {
    /// 돌려받은 돈 — 앞의 꾸미는 말(「산 · 보낸 · 결제된」)은 어떤 돈인지를 댄 것이고 돌려받았다는 말이 방향을 정한다.
    @Test(arguments: [
        ("지난주에 산 운동화 환불받았어 6만 9천 원", 69_000, .incoming), ("산 운동화 환불받았어 6만 9천 원", 69_000, .incoming), ("잘못 보낸 3만 다시 받았어", 30_000, .incoming), ("나래한테 잘못 보낸 3만 다시 받았어", 30_000, .incoming),
        ("두 번 결제된 8,900원 하나 취소돼서 도로 들어옴", 8_900, .incoming), ("카드 승인 취소돼서 빠졌던 3만 5천 원이 되돌아왔어", 35_000, .incoming), ("결제 취소해서 3만 원 돌아왔어", 30_000, .incoming), ("3만 원이 돌아왔어", 30_000, .incoming),
        ("가게에서 3만 원 환불해 줬어", 30_000, .incoming), ("환불 신청했는데 3만 원 들어왔어", 30_000, .incoming), ("환불 신청해서 3만 원 받았어", 30_000, .incoming),
        ("3만 원 환불해 줬어", 30_000, .outgoing), ("산 신발 5만 원 환불해 줬어", 50_000, .outgoing), ("환불받은 3만 원으로 저녁 샀다", 30_000, .outgoing), ("받은 용돈 3만 원 다시 돌려줬어", 30_000, .outgoing),
        ("회사에 다시 들어와서 3만 원 결제했어", 30_000, .outgoing), ("환불이 안 돼서 5만 원 더 냈어", 50_000, .outgoing),
    ] as [(String, Int, SpokenMoney.Direction)]) func returned(_ s: String, _ amount: Int, _ way: SpokenMoney.Direction) {
        #expect(SpokenMoney.amount(s) == amount && SpokenMoney.direction(s) == way && SpokenMoney.isMine(s), "\(s)")
    }

    /// 아직 돌려받지 않은 돈이다.
    @Test(arguments: [
        "산 운동화 6만 원 환불 신청했어", "지난주에 산 운동화 6만 원 환불 신청했어", "산 운동화 6만 원 환불이 안 된대", "산 옷 2만 원 반품 신청했어", "3만 원 환불 안 됨",
        "4만 5천 원 환불 신청했어", "환불받을 3만 원 있어", "2만 원 환불받을 수 있는지 물어봤어", "7만 원짜리인데 환불이 안 된대",
    ]) func notReturned(_ s: String) { #expect(SpokenMoney.direction(s) == .unknown, "\(s)") }
}
