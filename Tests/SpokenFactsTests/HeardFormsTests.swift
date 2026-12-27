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
}
