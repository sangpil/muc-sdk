import Testing
import SpokenFacts

/// 셈한 금액은 셈의 재료가 글에 다 있을 때만 · 남의 돈은 남의 돈 · 남이 건넨 돈은 들어온 돈 — 뒤집히면 안 되는 이웃을 함께 붙든다.
@Suite struct ConditionTests {
    /// 내 몫을 따로 말했거나 재료가 다 있으면 그 값이다.
    @Test(arguments: [
        ("합쳐서 30만 원짜리 샀는데 난 12만 원 보탰어", 120_000),
        ("둘이 6만 원을 반씩 나눴고 둘 다 자기 몫을 냈어", 30_000),
        ("숙소 1박 15만 원에 이틀 잤는데 내가 낸 건 10만 원", 100_000),
        ("월세 55만 원에 관리비 7만 원 합쳐서 이체함", 620_000),
        ("점심 만 원이랑 커피 5천 원", 10_000),
        ("한 개에 3천 원인데 네 개", 12_000),
        ("한 시간에 만 5천 원짜리 과외 네 시간 해 주고 받음", 60_000),
        ("감자 5kg에 만 원 주고 샀는데 1kg은 썩었어", 10_000),
        ("엄마, 여울이, 지훈이한테 만 원씩 줬다", 30_000),
    ]) func computed(_ s: String, _ amount: Int) { #expect(SpokenMoney.amount(s) == amount, "\(s)") }

    /// 재료가 빠지거나 갈리면 금액을 비운다 — 한 사람 몫이나 낱값을 대신 내지 않는다.
    @Test(arguments: [
        "새봄이, 루카스, 민재한테 만 원씩 줬다",
        "150만 원에서 200만 원은 든다던데",
        "두 시간에 3만 원인데 네 시간 놀았어",
        "필라테스 한 번에 3만 5천 원짜리 이번 달 다닌 횟수만큼 결제함",
        "은찬이랑 택시비 2만 4천 원 나눠 냈는데 내가 좀 더 냄",
        "회식비 18만 6천 원 나온 거 엔빵해서 내 몫 태오한테 보냄",
        "점심 5만 2천 원 넷이 똑같이 나눠서 내 몫 민서한테 보냄",
        "한 장에 7만 원쯤 한다던데 암튼 공연 표 세 장 결제함",
        "마트에서 삼겹살 2만 3천 원어치랑 딸기도 한 팩 담아서 같이 계산함",
    ]) func blank(_ s: String) { #expect(SpokenMoney.amount(s) == nil, "\(s)") }

    /// 내 돈이 아니라고 말했거나 남들끼리의 일이면 내 돈이 아니다.
    @Test(arguments: [
        "법카로 3만 원 긁은 거라 내 돈은 아닌데",
        "법카로 긁은 거라 내 돈은 아닌데",
        "별하랑 소담이가 지들끼리 5만 원 주고받는 거 봤어",
        "형이 엄마한테 용돈 20만 원 드리는 거 옆에서 봤어",
        "나래가 3만 원짜리 케이크 사 왔더라",
        "슬기, 보람, 나래가 3만 원짜리 케이크 사 왔더라",
        "누나가 동생한테 2만 원 쥐여줬어",
    ]) func othersMoney(_ s: String) {
        #expect(!SpokenMoney.isMine(s) && SpokenMoney.direction(s) == .unknown, "\(s)")
    }

    /// 아니라고 한 것이 딴 돈이면 내가 낸 돈은 내 돈이다.
    @Test func anotherMoney() {
        let s = "법카는 내 돈은 아닌데 이건 내가 만 원 냈어"
        #expect(SpokenMoney.amount(s) == 10_000 && SpokenMoney.direction(s) == .outgoing && SpokenMoney.isMine(s), "\(s)")
    }

    /// 남이 임자이고 건네는 말로 끝나면 들어온 돈이다.
    @Test(arguments: [
        "누나가 택시 타고 가라고 2만 원 쥐여줬어",
        "누나가 택시 타고 가라고 2만 원 건네줬어",
        "누나가 택시 타고 가라고 2만 원 찔러줬어",
        "누나가 택시 타고 가라고 2만 원 부쳐줬어",
        "누나가 택시 타고 가라고 2만 원 보태줬어",
        "까먹지 말라고 했더니 나윤이가 장본 거 2만 원 입금해 줬음",
    ]) func handedToMe(_ s: String) {
        #expect(SpokenMoney.amount(s) == 20_000 && SpokenMoney.direction(s) == .incoming && SpokenMoney.isMine(s), "\(s)")
    }

    /// 내가 건넸거나 남이 달라고 해서 준 돈은 나간 돈이다.
    @Test(arguments: [
        "누나한테 2만 원 쥐여줬어",
        "누나가 사 달라고 해서 2만 원 줬어",
        "내가 동생한테 택시 타고 가라고 2만 원 쥐여줬어",
    ]) func handedByMe(_ s: String) {
        #expect(SpokenMoney.amount(s) == 20_000 && SpokenMoney.direction(s) == .outgoing && SpokenMoney.isMine(s), "\(s)")
    }
}
