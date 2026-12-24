import Testing
@testable import SpokenTime

// 때가 둘 선 글 — 이름씨에 딸린 때 · 거리 뒤에 말한 때 · 이어 센 앞일 · 사건 바로 뒤의 걸음. 날은 합성 값.

private let lived = SpokenReading.Context(birth: nil, anchors: [
    .init(key: "wedding", start: day("2084-05-19")), .init(key: "move", start: day("2092-02-29")), .init(key: "retirement", start: day("2094-06-30")),
])

extension SaidBaseTests {
    /// 「3년 전에 … 팔았다」가 풀이말의 때면 이름씨를 꾸미는 때는 답이 아니다 — 때의 차례 · 문장 나뉨이 달라도 같다.
    @Test(arguments: [
        ("2080년에 지은 집을 3년 전에 팔았다", "2093-01-01..2093-12-31 year relative none"),
        ("3년 전에 2080년에 지은 집을 팔았다", "2093-01-01..2093-12-31 year relative none"),
        ("2088년부터 다니던 회사를 1년 전에 그만뒀다", "2095-01-01..2095-12-31 year relative none"),
        ("2071년산 와인을 두 달 전에 땄다", "2096-08-01..2096-08-31 month relative none"),
        ("6년 전에 옆집 사는 분이 2071년산 와인을 주셨다", "2090-01-01..2090-12-31 year relative none"),
        ("석 달 전 우연히 2070년 사진 앨범을 찾았다", "2096-07-01..2096-07-31 month relative none"),
        ("할머니가 2048년에 쓰신 일기장을 다섯 달 전에 찾았다", "2096-05-01..2096-05-31 month relative none"),
        ("작년에 돌아가신 할머니 사진을 두 달 전에 찾았다", "2096-08-01..2096-08-31 month relative none"),
        ("작년에 간 식당을 두 달 전에 또 갔다", "2096-08-01..2096-08-31 month relative none"),
        ("작년에 온 손님이 두 달 전에 또 왔다", "2096-08-01..2096-08-31 month relative none"),
        ("2084년에 모은 돈을 석 달 전에 다 썼다", "2096-07-01..2096-07-31 month relative none"),
        ("작년에 바꾼 차를 두 달 전에 팔았다", "2096-08-01..2096-08-31 month relative none"),
        ("작년에 다친 다리를 두 달 전에 수술했다", "2096-08-01..2096-08-31 month relative none"),
        ("2080년부터 10년 동안 다닌 회사를 3년 전에 그만뒀다", "2093-01-01..2093-12-31 year relative none"),
        ("우리 집 개는 2085년생인데 1년 전에 세상을 떠났다", "2095-01-01..2095-12-31 year relative none"),
        ("1992년에 개교한 학교가 2080년에 문을 닫았고, 3년 뒤 도서관이 됐다", "2083-01-01..2083-12-31 circa relative soft"),
        ("한 달 전에 처음 들었어, 2080년 노래를", "2096-09-01..2096-09-30 month relative none"),
        ("두 달 전에 가게를 넘겼어. 2080년에 차린 가게를.", "2096-08-01..2096-08-31 month relative none"),
        ("2080년에 결혼했고 두 달 뒤에 1990년에 지은 집으로 이사했다", "2080-03-01..2081-02-28 circa relative soft"),
    ])
    func aTimeOfANounIsNotTheAnswerBesideADistanceAgo(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 때 뒤의 꾸밈말이 앞선 일 · 오래 한 일이거나 간 곳이면 그 때는 풀이말의 것이다 — 꾸밈말과 글자가 같은 말도 같고, 하지 않은 일은 셀 자리가 아니다.
    @Test(arguments: [
        ("작년에 잃어버린 우산을 찾았고 두 달 뒤에 또 잃어버렸다", "2095-03-01..2096-02-29 circa relative soft"),
        ("2085년 3월에 간 바닷가에서 만났다. 두 달 뒤에 결혼했다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 간 여행에서 만났다. 두 달 뒤에 결혼했다", "2085-05-01..2085-05-31 circa relative soft"),
        ("작년에 온 가족이 모였고 두 달 뒤에 흩어졌다", "2095-03-01..2096-02-29 circa relative soft"),
        ("작년에 어린 조카를 맡았고 두 달 뒤에 돌려보냈다", "2095-03-01..2096-02-29 circa relative soft"),
        ("2077년에 쓴 편지를 부치지 못하고 있다가 1년 뒤에야 보냈다", "2078-01-01..2078-12-31 circa relative soft"),
        ("2077년에 쓴 편지를 잃어버렸는데 1년 뒤에 이사했다", "ask:noExpression"),
        ("작년 3월에 10년 다닌 회사를 그만뒀고 두 달 뒤에 가게를 열었다", "2095-05-01..2095-05-31 circa relative soft"),
        ("2085년 3월에 10년 동안 다닌 회사를 그만뒀다. 두 달 뒤에 가게를 열었다", "2085-05-01..2085-05-31 circa relative soft"),
        ("작년 3월에 오래 사귄 사람과 헤어졌고 두 달 뒤에 이사했다", "2095-05-01..2095-05-31 circa relative soft"),
        ("2085년 3월에 그동안 모은 돈으로 가게를 열었는데 두 달 뒤에 문을 닫았다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 예전에 산 옷을 버렸고 두 달 뒤에 이사했다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 이사하고 한동안 바빴다. 두 달 뒤에 취직했다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2080년부터 10년 다닌 회사를 그만뒀는데 두 달 뒤에 이사했다", "ask:noExpression"),
    ])
    func aTimeBeforeAModifierMayStillBeTheDeeds(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 날을 낼 수 없는 앞 거리가 풀이말의 때면 이름씨를 꾸미는 때를 대신 내지 않는다 — 그 거리도 이름씨를 꾸미면 말한 때 그대로다.
    @Test(arguments: [
        ("2084년에 산 시계를 며칠 전에 잃어버렸다", "ask:noExpression"),
        ("얼마 전에 2080년에 지은 집을 팔았다", "2095-10-10..2096-10-10 period relative soft"),
        ("며칠 전에 2080년 앨범을 찾았다", "ask:noExpression"),
        ("2059년에 산 땅을 팔아 버린 지 이제 두 해 됐다", "ask:noExpression"),
        ("작년에 산 노트북을 잃어버린 지 일주일이 지났다", "ask:noExpression"),
        ("며칠 전에 산 책이 2080년에 나왔다", "2080-01-01..2080-12-31 year absolute none"),
        ("작년에 이사했고 며칠 전에 또 이사했다", "2095-01-01..2095-12-31 year relative none"),
    ])
    func aTimeOfANounDoesNotStandInForAnUnreadDistance(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 거리가 이름씨를 꾸미거나 다른 마디의 것이면 풀이말에 걸린 때가 답이다.
    @Test(arguments: [
        ("4년 전에 타던 배를 팔고 올해 새 배를 샀다", "2096-01-01..2096-12-31 year relative none"),
        ("1년 전에 결혼한 언니가 지난달 집을 샀다", "2096-09-01..2096-09-30 month relative none"),
        ("3년 전에 이사하고 올해 새 배를 샀다", "2096-01-01..2096-12-31 year relative none"),
        ("2080년에 결혼하고 두 달 뒤에 이사했다. 어제 새 차를 샀다.", "2096-10-09..2096-10-09 exact relative none"),
        ("2080년에 지은 집이 좋다", "2080-01-01..2080-12-31 year absolute none"),
    ])
    func aDistanceOfANounDoesNotHideTheOtherTime(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 앞 거리와 뒤의 때 사이에 조사 · 어림말이 아닌 말이 있으면 뒤의 때를 이름씨의 때로 가리지 않는다.
    @Test(arguments: [
        ("3년 전, 그리고 그저께 우물을 청소했다", "ask:conflict{2093-01-01..2093-12-31,2096-10-08..2096-10-08}"),
        ("3년 전 그리고 그저께 우물을 청소했다", "ask:conflict{2093-01-01..2093-12-31,2096-10-08..2096-10-08}"),
        ("3년 전, 그저께 약을 먹었다", "ask:conflict{2093-01-01..2093-12-31,2096-10-08..2096-10-08}"),
        ("3년 전 또 그저께 약을 먹었다", "ask:conflict{2093-01-01..2093-12-31,2096-10-08..2096-10-08}"),
        ("3년 전 및 그저께 약을 먹었다", "ask:conflict{2093-01-01..2093-12-31,2096-10-08..2096-10-08}"),
        ("3년 전·그저께 약을 먹었다", "ask:conflict{2093-01-01..2093-12-31,2096-10-08..2096-10-08}"),
        ("3년 전에 그리고 그저께 우물을 청소했다", "ask:conflict{2093-01-01..2093-12-31,2096-10-08..2096-10-08}"),
        ("3년 전, 2년 전, 그저께 약을 먹었다", "ask:conflict{2094-01-01..2094-12-31,2096-10-08..2096-10-08}"),
        ("3년 전과 그저께 우물을 청소했다", "2096-10-08..2096-10-08 exact relative none"),
        ("3년 전쯤과 그저께 우물을 청소했다", "2096-10-08..2096-10-08 exact relative none"),
        ("며칠 전, 그리고 어제 약을 먹었다", "2096-10-09..2096-10-09 exact relative none"),
        ("며칠 전과 어제 약을 먹었다", "2096-10-09..2096-10-09 exact relative none"),
        ("며칠 전, 그리고 작년 옷을 버렸다", "2095-01-01..2095-12-31 year relative none"),
        ("3년 전이랑 그저께 우물을 청소했다", "2096-10-08..2096-10-08 exact relative none"),
        ("3년 전 아니 그저께 우물을 청소했다", "2096-10-08..2096-10-08 exact relative none"),
        ("3년 전, 아니 그저께 약을 먹었다", "2096-10-08..2096-10-08 exact relative none"),
        ("3년 전이 아니라 그저께 우물을 청소했다", "2096-10-08..2096-10-08 exact relative none"),
        ("두 달 전 아니다 어제 약을 먹었다", "2096-10-09..2096-10-09 exact relative none"),
        ("3년 전이나 그저께 우물을 청소했다", "ask:conflict{2093-01-01..2093-12-31,2096-10-08..2096-10-08}"),
        ("3년 전 또는 그저께 우물을 청소했다", "ask:conflict{2093-01-01..2093-12-31,2096-10-08..2096-10-08}"),
        ("3년 전 아니면 그저께 우물을 청소했다", "ask:conflict{2093-01-01..2093-12-31,2096-10-08..2096-10-08}"),
        ("사흘 전인가 어제 약을 먹었다", "ask:conflict{2096-10-07..2096-10-07,2096-10-09..2096-10-09}"),
        ("3년 전 아니 10년 정도 전 우물을 청소했다", "2086-01-01..2086-12-31 circa relative soft"),
        ("3년 전 아니 12년 3개월 전 우물을 청소했다", "2084-07-01..2084-07-31 month relative none"),
        ("3년 전 아니 고등학교 때 사진을 버렸다", "ask:needsBirth"),
        ("3년 전에 이사한 뒤 어제 책을 샀다", "2096-10-09..2096-10-09 exact relative none"),
        ("3년 전 생각이 나서 그저께 앨범을 꺼냈다", "2096-10-08..2096-10-08 exact relative none"),
        ("3년 전에 비해 어제 비를 많이 맞았다", "2096-10-09..2096-10-09 exact relative none"),
        ("3년 전에 한 번, 어제 책을 샀다", "2096-10-09..2096-10-09 exact relative none"),
        ("3년 전에 또 그저께 우물을 청소했다", "ask:conflict{2093-01-01..2093-12-31,2096-10-08..2096-10-08}"),
    ])
    func aTimeApartFromADistanceIsNotTheNouns(_ sentence: String, _ expect: String) {
        #expect(told(sentence, context: .empty) == expect, "\(sentence)")
    }

    /// 앞 거리에 조사 · 어림말만으로 맞닿은 때, 수로 적은 해 · 연대와 「의」가 붙은 때는 이름씨의 때다.
    @Test(arguments: [
        ("3년 전에 그저께 우물을 청소했다", "2093-01-01..2093-12-31 year relative none"),
        ("며칠 전에 어제 약을 먹었다", "ask:noExpression"),
        ("며칠 전에 작년 옷을 버렸다", "ask:noExpression"),
        ("3년 전에 2020년 노래를 들었다", "2093-01-01..2093-12-31 year relative none"),
        ("3년 전, 그리고 2080년에 지은 집을 팔았다", "2093-01-01..2093-12-31 year relative none"),
        ("3년 전쯤에 작년 달력을 버렸다", "2093-01-01..2093-12-31 circa relative soft"),
        ("석 달 전 우연히 2080년 앨범을 찾았다", "2096-07-01..2096-07-31 month relative none"),
        ("3년 전에 수건, 아니 2020년의 수건을 버렸다", "2093-01-01..2093-12-31 year relative none"),
        ("며칠 전, 2020년의 달력을 버렸다", "ask:noExpression"),
        ("며칠 전 또 2080년 앨범을 찾았다", "ask:noExpression"),
        ("며칠 전인가 2080년 앨범을 찾았다", "ask:noExpression"),
        ("3년 전인가 2080년 노래를 들었다", "2093-01-01..2093-12-31 year relative none"),
        ("3년 전과 80년대 노래를 들었다", "2093-01-01..2093-12-31 year relative none"),
        ("3년 전, 그리고 그저께의 우물을 청소했다", "2093-01-01..2093-12-31 year relative none"),
        ("며칠 전, 2080년 후반 사진을 버렸다", "ask:noExpression"),
    ])
    func aTimeOfANounStaysAsItWas(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 앞날로 센 거리가 꾸밈말 · 옮긴 말이고 뒤에 지난 때를 따로 말했으면 그 때다 — 오늘 한 일도 오늘이다.
    @Test(arguments: [
        ("일주일 뒤에 있을 시험 공부를 어제 했어", "2096-10-09..2096-10-09 exact relative none"),
        ("일주일 뒤에 태어날 아이 방을 2085년 3월에 꾸몄어", "2085-03-01..2085-03-31 month absolute none"),
        ("일주일 뒤에 태어날 아이에게 어제 선물을 샀어", "2096-10-09..2096-10-09 exact relative none"),
        ("두 달 뒤에 결혼하는데 지난주에 청첩장을 돌렸어", "2096-10-01..2096-10-07 month relative none"),
        ("오늘 일주일 뒤에 있을 시험 공부를 했어", "2096-10-10..2096-10-10 exact relative none"),
        ("오늘 주문했는데 사흘 뒤에 온대", "2096-10-10..2096-10-10 exact relative none"),
        ("일주일 뒤에 볼 시험 공부를 며칠 전에 시작했어", "ask:noExpression"),
        ("2080년 3월 20일부터 일했고 사흘 뒤까지 쉬었다", "2080-03-20..2080-03-20 exact absolute none"),
    ])
    func aPastTimeWinsOverADistanceAhead(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 앞일은 이어 센다 — 사이에 풀이말이 없는 두 거리(고쳐 말함 · 고름)는 이어 센 것이 아니다.
    @Test(arguments: [
        ("사흘 뒤에 시작해서 이틀 뒤에 끝낼 거야", "2096-10-15..2096-10-15 exact relative soft"),
        ("다음 달에 시작해서 두 달 뒤에 끝낼 거야", "2097-01-01..2097-01-31 circa relative soft"),
        ("다음 달 5일에 계약하고 두 달 뒤에 입주할 거야", "2097-01-01..2097-01-31 circa relative soft"),
        ("다음 달 5일에 가게를 여는데 사흘 뒤에 잔치를 할 거야", "2096-11-08..2096-11-08 exact relative soft"),
        ("내년 3월에 결혼해. 두 달 뒤에 이사하기로 했어", "2097-05-01..2097-05-31 circa relative soft"),
        ("일주일 뒤, 아니 사흘 뒤에 갈 거야", "2096-10-13..2096-10-13 exact relative none"),
    ])
    func comingDeedsAreCountedOneAfterAnother(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 사건 낱말에 바로 붙은 「다음 날 · 이듬해 · 전날」은 그 사건의 날에서 한 걸음이다.
    @Test(arguments: [
        ("이사한 이튿날 몸살이 났다", "2092-03-01..2092-03-01 exact lifeEvent none"),
        ("이사 다음 날 비가 왔다", "2092-03-01..2092-03-01 exact lifeEvent none"),
        ("이사하기 전날 잠을 설쳤다", "2092-02-28..2092-02-28 exact lifeEvent none"),
        ("결혼한 이듬해에 첫째를 낳았다", "2085-01-01..2085-12-31 year lifeEvent none"),
        ("은퇴한 다음 달에 여행을 갔다", "2094-07-01..2094-07-31 month lifeEvent none"),
        ("이사했다. 이튿날 비가 왔다", "2092-03-01..2092-03-01 exact lifeEvent none"),
    ])
    func aNamedStepIsCountedFromTheEventBeforeIt(_ sentence: String, _ expect: String) {
        #expect(told(sentence, context: lived) == expect, "\(sentence)")
    }
    @Test func aNamedStepAsksForTheUnknownEvent() {
        #expect(told("이사한 이튿날 몸살이 났다", context: .empty) == "ask:needsAnchor:move")
        #expect(told("회사에 들어가고 열 달 뒤에 부서를 옮겼다", context: .empty) == "ask:needsAnchor:first-job")
        #expect(told("2085년 3월 5일에 이사한 다음 날 비가 왔다", context: .empty) == "2085-03-06..2085-03-06 exact relative soft")
        #expect(told("2080년에 입사한 이듬해에 그만뒀다", context: .empty) == "2081-01-01..2081-12-31 circa relative soft")
    }

    /// 돌은 사건의 해에서 센다 — 돌 앞에 말한 때는 돌이 든 때라 그대로다.
    @Test func anniversariesAreCountedFromTheEvent() {
        #expect(told("결혼 10주년에 여행을 갔다", context: lived) == "2094-01-01..2094-12-31 year lifeEvent none")
        #expect(told("작년 가을에 결혼 30주년을 맞은 부모님을 모시고 단풍을 봤다", context: lived) == "2095-09-01..2095-11-30 circa relative+season soft")
        #expect(told("작년에 결혼 40주년 사진을 찍어 드렸다", context: lived) == "2095-01-01..2095-12-31 year relative none")
    }

    /// 앞일을 읽을 때 — 계획의 거리는 지금에서 세고, 그 때에서 센 해가 앞날이면 그 해다.
    @Test(arguments: [
        ("작년에 이사했는데 두 달 뒤에 또 옮기기로 했어", "2096-12-01..2096-12-31 month relative none"),
        ("작년에 만난 친구랑 두 달 뒤에 여행 가기로 했어", "2096-12-01..2096-12-31 month relative none"),
        ("2080년에 졸업한 지 이십 년 되는 해에 다시 모이기로 했다", "2100-01-01..2100-12-31 circa relative soft"),
        ("2080년에 결혼하고 두 달 뒤에 여행 가기로 했어", "2096-12-01..2096-12-31 month relative none"),
    ])
    func readingAheadCountsAPlanFromNow(_ sentence: String, _ expect: String) {
        #expect(reading(sentence, direction: .future) == expect, "\(sentence)")
    }
}
