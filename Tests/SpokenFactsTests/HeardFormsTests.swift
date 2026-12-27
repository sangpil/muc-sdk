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

    /// 되묻는 값 · 일하지 않은 날의 하루 값은 비운다.
    @Test(arguments: [
        "용돈 이십만원 드렸나 삼십만원 드렸나", "일당 10만 원인데 사흘 못벌었다", "하루 5만 원씩 받는데 이틀 못벌었다",
    ]) func unsettled(_ s: String) { #expect(SpokenMoney.amount(s) == nil, "\(s)") }

    /// 아직 쓰지 않은 돈을 묻는 말은 방향을 모른다.
    @Test(arguments: [
        "이거 어떻게 쓰는 거야?", "3만 원은 어떻게 쓰는 거야?", "5만 원 써야 해?", "5만 원 써도 돼?", "돈 3만 원 내야 하나",
    ]) func asked(_ s: String) { #expect(SpokenMoney.direction(s) == .unknown, "\(s)") }

    /// 내 돈이 남는 곁의 꼴 — 누가 갚고 받았는지와 받는 이가 어느 일의 것인지.
    @Test(arguments: [
        ("낮에 민수가 커피값 4천 원 갚았고 저녁엔 내가 민수한테 밥값 만 원 줬다", 4000, SpokenMoney.Direction.incoming), ("형이 받을 돈 5만 원 있었는데 혼자 갚았다", 50_000, .outgoing), ("3만 원 줬어, 나한테", 30_000, .incoming),
    ]) func mine(_ s: String, _ v: Int, _ way: SpokenMoney.Direction) {
        #expect(SpokenMoney.amount(s) == v, "\(s)")
        #expect(SpokenMoney.direction(s) == way, "\(s)")
        #expect(SpokenMoney.isMine(s), "\(s)")
    }
}
