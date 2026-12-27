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

    /// 했는지 묻거나 아직 하지 않은 일은 돈이 움직였는지 갈린다.
    @Test(arguments: [
        "내가 회비 3만 원 냈었나?", "조카 용돈 5만 원 줬던가 안 줬던가", "이번 달 후원금 1만 원 빠져나갔나?", "회식비 4만 원을 보냈는지 모르겠어", "회비 3만 원 냈어?", "3만 원 보냈는지 확인해 줘",
        "8만 원 돌려줘야 하는데", "관리비 14만 원 내야 되는데 까먹었다", "엄마한테 20만 원 부쳐야 하는데 자꾸 잊어", "전기료 3만 원 납부하는 걸 깜빡했어", "회비 3만 원 내는 걸 깜빡함",
    ]) func unsettled(_ s: String) { #expect(SpokenMoney.direction(s) == .unknown, "\(s)") }

    /// 그 이웃 — 묻는 말투나 해야 했다는 말이 붙어도 움직인 돈이다.
    @Test(arguments: [
        "회비 3만 원 냈어, 알지?", "월세 50만 원 방금 보냈는데 확인했어?", "용돈 5만 원 줬잖아, 기억 안 나?", "깜빡하고 있다가 오늘 20만 원 부쳤어", "내가 말했나? 어제 4만 원 냈어", "축의금 10만 원 했는데 너무 적었나?",
        "내가 3만 원 냈나 봐", "3만 원 내야 해서 냈다", "5만 원 갚아야 한다고 해서 보냈다", "3만 원 써야 했다", "이번 달 말까지 보증금 200만 원을 부쳐야 한다.", "낼 걸 깜빡하고 3만 원 두 번 냈다", "3만 원 납부하는 걸 잊어서 연체료 냈다",
    ]) func settled(_ s: String) { #expect(SpokenMoney.direction(s) == .outgoing && SpokenMoney.isMine(s), "\(s)") }
}
