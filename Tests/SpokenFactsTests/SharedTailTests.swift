import Testing
import SpokenFacts

/// 쉼표로 벌여 부른 이름과 할지 묻는 말 — 뒤집히면 안 되는 이웃을 함께 붙든다.
@Suite struct SharedTailTests {
    /// 마지막 이름에 붙은 토씨는 앞 이름들의 것이다 — 앞의 「여울이,」는 돈을 준 사람이 아니라 받는 이다.
    @Test(arguments: [
        ("민재, 여울이, 지훈이한테 만 원씩 줬다", 30_000, ["민재", "여울", "지훈"]),
        ("미르, 여울이, 도담이한테 만 원씩 세뱃돈 줬다", 30_000, ["미르", "여울", "도담"]),
        ("여울이, 민재, 지훈이한테 만 원씩 줬다", 30_000, ["여울", "민재", "지훈"]),
        ("민재, 지훈이, 여울이한테 만 원씩 줬다", 30_000, ["민재", "지훈", "여울"]),
        ("여울이, 노을이, 나래한테 만 원씩 줬다", 30_000, ["여울", "노을", "나래"]),
        ("민재, 여울이, 지훈이에게 만 원씩 줬다", 30_000, ["민재", "여울", "지훈"]),
        ("민재, 여울이, 지훈이 셋한테 만 원씩 줬다", 30_000, ["민재", "여울", "지훈"]),
        ("여울이, 지훈이한테 만 원씩 줬다", 20_000, ["여울", "지훈"]),
        ("민재, 여울이, 지훈이한테 3만 원 줬다", 30_000, ["민재", "여울", "지훈"]),
    ] as [(String, Int, [String])]) func handed(_ s: String, _ amount: Int, _ names: [String]) {
        #expect(SpokenMoney.amount(s) == amount && SpokenMoney.direction(s) == .outgoing && SpokenMoney.isMine(s), "\(s)")
        #expect(SpokenPeople.names(s) == names, "\(s)")
    }

    /// 낱말이기도 한 이름이 가운데 서도 같은 답이다.
    @Test(arguments: ["나래", "노을이", "누리", "도담이", "마루", "미르", "별하", "새론이", "새별이", "여울이", "초롱이", "단비", "라온이", "새롬이", "송이", "예솔이", "은솔이", "한솔이"])
    func wordNames(_ name: String) {
        let s = "민재, \(name), 지훈이한테 만 원씩 줬다"
        #expect(SpokenMoney.amount(s) == 30_000 && SpokenMoney.direction(s) == .outgoing && SpokenMoney.isMine(s), "\(s)")
    }

    /// 사람 셈이 벌인 이를 다 세지 못해도 준 돈은 나간 돈이다.
    @Test(arguments: ["민재, 새봄이, 지훈이한테 만 원씩 줬다", "여울이, 루카스, 지훈이한테 만 원씩 줬다", "여울이, 엄마한테 만 원씩 줬다"])
    func uncounted(_ s: String) { #expect(SpokenMoney.direction(s) == .outgoing && SpokenMoney.isMine(s), "\(s)") }

    /// 이름 하나 뒤의 쉼표는 벌여 부른 것이 아니다.
    @Test func loneName() {
        let s = "여울이, 오늘 5만 원 냈다"
        #expect(SpokenMoney.amount(s) == 50_000 && SpokenMoney.direction(s) == .unknown && !SpokenMoney.isMine(s), "\(s)")
    }

    /// 앞 마디에 벌인 이름은 뒤 마디의 돈에 닿지 않는다.
    @Test(arguments: ["지훈이, 서연이랑 만나서 3만 원 냈다", "여울이, 지훈이한테 연락했어, 커피값 5만 원 냈어", "지훈이, 여울이랑 영화 봤는데 저녁값 3만 원 냈다"])
    func earlierClause(_ s: String) { #expect(SpokenMoney.direction(s) == .outgoing && SpokenMoney.isMine(s), "\(s)") }

    /// 마지막 이름이 임자면 앞 이름들도 준 사람이고, 받았다는 말은 그대로 들어온 돈이다.
    @Test(arguments: ["민재, 여울이, 지훈이가 만 원씩 줬다", "민재, 여울이, 지훈이가 만 원씩 보냈어", "민재, 여울이, 지훈이한테 만 원씩 받았다"])
    func received(_ s: String) {
        #expect(SpokenMoney.amount(s) == 30_000 && SpokenMoney.direction(s) == .incoming && SpokenMoney.isMine(s), "\(s)")
    }

    /// 이름 둘만 벌였고 「씩」이 없으면 앞 이름이 준 것인지 둘에게 준 것인지 갈린다.
    @Test(arguments: [
        "여울이, 지훈이한테 만 원 줬다", "지훈이, 여울이한테 만 원 줬다", "여울이, 지훈이한테 10,000원 줬다", "여울이, 지훈이한테 만 원을, 오늘 줬다",
        "여울이, 지훈이한테 밥값, 커피값 2만 원 줬다",
    ])
    func either(_ s: String) { #expect(SpokenMoney.direction(s) == .unknown && SpokenMoney.isMine(s), "\(s)") }

    /// 상대 토씨가 붙은 이름이 잇달아 서도 셋을 벌인 한 줄이고, 금액에 붙지 않은 「씩」은 나눠 준 말이 아니다.
    @Test func oneRow() {
        #expect(SpokenMoney.direction("여울이, 민재한테, 지훈이한테 만 원 줬다") == .outgoing)
        for s in ["여울이, 엄마한테 만 원 줬고 선물도 하나씩 골랐다", "여울이, 엄마한테 만 원 줬고 선물도 골랐다"] {
            #expect(SpokenMoney.direction(s) == .outgoing && SpokenMoney.isMine(s), "\(s)")
        }
    }

    /// 내가 준 것을 앞에서 말했으면 갈리지 않는다.
    @Test func saidByMe() {
        let s = "내가 여울이, 지훈이한테 만 원 줬다"
        #expect(SpokenMoney.direction(s) == .outgoing && SpokenMoney.isMine(s), "\(s)")
    }

    /// 할지 묻는 말은 움직인 돈이 아니다.
    @Test(arguments: [
        "저 신발을 12만 원이나 주고 사야 해?", "저 신발을 12만 원이나 주고 사야 돼?", "저 신발을 12만 원이나 주고 사야 하나?", "저 신발을 12만 원 주고 사야 할까",
        "5만 원을 내가 내야 해?", "이거 3만 원인데 지금 사야 될까?", "축의금 10만 원 보내야 하나", "학원비 30만 원을 또 내야 해?", "그 돈 5만 원 꼭 갚아야 돼?", "2만 원을 더 줘야 할까?",
        "5만 원 갚아야 하나 고민 중이야", "5만 원 송금해야 하나 고민 중이야", "5만 원 갚아야 할지 고민이야", "신발 3만 원 결제할까 고민 중이야",
        "5만 원 갚아야 하나, 고민 중이야", "5만 원 갚아야 하나 말아야 하나 고민 중이야", "5만 원 갚아야 할지 말지 고민이야",
    ]) func asked(_ s: String) { #expect(SpokenMoney.direction(s) == .unknown, "\(s)") }

    /// 세어 치른 것을 마음만 먹었으면 남이 산 것만 남는다.
    @Test func stillConsidering() {
        #expect(SpokenMoney.direction("한 장에 3천 원인데 형이 두 장 사고 나는 한 장 결제할까 고민 중이야") == .unknown)
        #expect(SpokenMoney.direction("한 장에 3천 원인데 형이 두 장 사고 나는 한 장 결제했어") == .outgoing)
    }

    /// 그 이웃 — 해야 해서 치렀거나 치른 뒤에 묻는 말이 붙었다.
    @Test(arguments: [
        "12만 원이나 주고 샀어, 말이 돼?", "급하게 사야 해서 12만 원 주고 샀어", "사야 할 것 같아서 12만 원 주고 샀어", "내야 해서 5만 원 냈어", "5만 원 냈어. 해야 할 게 많아",
        "갚아야 할 돈 5만 원 오늘 갚았어", "회비 2만 원 냈는데 이거 매달 내야 해?", "12만 원 주고 샀는데 환불해야 하나?", "월세 50만 원 보냈어. 관리비도 내야 해?",
        "신발 3만 원 결제할까 하다가 결제했어",
        "내가 왜 12만 원이나 주고 샀을까", "왜 5만 원을 냈을까", "5만 원 갚아야 하나 고민하다가 갚았어",
    ]) func paid(_ s: String) { #expect(SpokenMoney.direction(s) == .outgoing && SpokenMoney.isMine(s), "\(s)") }
}
