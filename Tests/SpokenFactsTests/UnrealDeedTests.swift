import Testing
import SpokenFacts

/// 언제였는지 물은 일과 잊은 일은 움직인 돈으로 적지 않는다.
@Suite struct UnrealDeedTests {
    @Test(arguments: [
        "언제 3만 원 보냈지?", "내가 언제 3만 원 줬지", "3만 원 언제쯤 냈더라", "언제 3만 원 받았어?", "3만 원 언제 갚았지, 기억나?",
        "3만 원 납부를 깜빡했어", "회비 3만 원 결제 까먹었어", "카드값 3만 원 결제를 깜빡 잊고 있었어", "회비 3만 원 송금을 또 잊었다", "3만 원 이체 까먹고 안 했어", "3만 원 납부를 깜빡해서 연체료가 붙었다",
        "3만 원 빌려줄까 말까", "친구가 3만 원 빌려줄 수 있냐고 물었다",
        "언제 내가 3만 원 보냈어?", "언제 엄마한테 3만 원 보냈지", "3만 원 이체 깜빡했으니까 해야겠다", "회비 3만 원 결제하는 걸 깜빡하고 운동을 했어", "회비 3만 원 보내는 걸 깜빡하고 잤어",
    ]) func unmoved(_ s: String) { #expect(SpokenMoney.amount(s) == 30_000 && SpokenMoney.direction(s) == .unknown && SpokenMoney.isMine(s), "\(s)") }

    /// 약속한 돈은 누가 줄지 또렷하면 그 쪽으로 적는다.
    @Test(arguments: [
        ("내일 3만 원 갚을게", .outgoing), ("내일 3만 원 보내 줄게", .outgoing), ("언제든 3만 원 빌려줄게", .outgoing), ("모레 친구한테 빌린 돈 3만 원 갚기로 했다", .outgoing), ("내일 3만 원 보내 주기로 했다", .outgoing), ("3만 원 돌려줄 거야", .outgoing),
        ("엄마가 내일 3만 원 보내 주기로 했다", .incoming), ("친구가 내일 3만 원 갚기로 했다", .incoming), ("내일 3만 원 받기로 했다", .incoming),
    ] as [(String, SpokenMoney.Direction)]) func promised(_ s: String, _ way: SpokenMoney.Direction) { #expect(SpokenMoney.amount(s) == 30_000 && SpokenMoney.direction(s) == way && SpokenMoney.isMine(s), "\(s)") }

    /// 남이 언제 했는지 물은 것은 내 돈도 아니다.
    @Test(arguments: ["형이 언제 3만 원 보냈지?", "엄마가 언제 3만 원 줬지?"]) func theirs(_ s: String) { #expect(SpokenMoney.direction(s) == .unknown && !SpokenMoney.isMine(s), "\(s)") }

    /// 잊어서 낸 딴 돈은 얼마인지 말하지 않았으면 비우고, 말했으면 그 금액이다.
    @Test(arguments: [("3만 원 납부를 깜빡해서 연체료 냈어", nil), ("3만 원 내는 걸 까먹어서 벌금까지 냈다", nil), ("회비 3만 원 내는 걸 깜빡해서 연체료 3천 원 냈어", 3_000), ("전기료 3만 원 납부를 깜빡해서 연체료까지 3만 2천 원 냈어", 32_000)] as [(String, Int?)])
    func lateFee(_ s: String, _ v: Int?) { #expect(SpokenMoney.amount(s) == v && SpokenMoney.direction(s) == (v == nil ? .unknown : .outgoing) && SpokenMoney.isMine(s), "\(s)") }

    /// 그 이웃 — 때가 아닌 것을 물었거나, 때만 잊었거나, 잊지 않았거나, 잊었다가 했다.
    @Test(arguments: [
        "월세 3만 원 언제 보냈는지 기억이 안 나", "3만 원 언제 냈는지 까먹었어", "3만 원 누구한테 보냈는지 기억이 안 나", "내가 왜 3만 원 냈어?", "얼마 전에 3만 원 보냈지", "어제 3만 원 보냈지", "언제 한번 3만 원 보냈어", "언젠가 3만 원 보냈어", "언제 갚을지도 모르면서 3만 원 빌려줬어",
        "언제 먹어도 맛있는 케이크 3만 원에 샀어", "언제 다 먹지 싶은데 과자 3만 원어치 샀어", "언제 다시 올지 몰라 기념품 3만 원에 샀어", "언제 냈냐면 지난주에 3만 원 냈어",
        "3만 원 이체 잊지 않고 오늘 보냈어", "회비 3만 원 입금을 깜빡해서 오늘 보냈다", "3만 원 납부 깜빡했다가 어제 냈어", "관리비 3만 원 이체 까먹고 있다가 이제 했어", "우산을 깜빡해서 3만 원 주고 샀어", "3만 원 결제를 깜빡할 뻔했는데 냈어", "회비 3만 원 이체 까먹을까 봐 미리 했어",
        "회비 3만 원 결제하는 걸 깜빡하고 있다가 어제 결제했어", "회비 3만 원 결제하는 걸 깜빡하고 어제야 했어", "동생이 언제 올까 걱정돼 내가 3만 원 보냈어", "언제 올지 몰라 내가 3만 원 보냈어",
    ]) func moved(_ s: String) { #expect(SpokenMoney.amount(s) == 30_000 && SpokenMoney.direction(s) == .outgoing && SpokenMoney.isMine(s), "\(s)") }
}
