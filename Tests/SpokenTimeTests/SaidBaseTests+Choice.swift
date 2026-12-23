import Testing
@testable import SpokenTime

// 나란한 때 — 고른 두 때 · 늘어놓은 걸음 · 일의 끝(「…까지」) · 지난 일과 앞일이 함께 있는 글. 날은 합성 값.

extension SaidBaseTests {
    /// 고름으로 이은 두 때는 함께 낸다 — 앞의 것은 말한 때거나 센 때고, 맞닿으면 합친 구간이다.
    @Test(arguments: [
        ("2085년 3월인가 그다음 달에 이사했다", "2085-03-01..2085-04-30 circa absolute soft"),
        ("2085년이나 그 이듬해에 이사했다", "2085-01-01..2086-12-31 period absolute soft"),
        ("2085년인가 이듬해에 이사했다", "2085-01-01..2086-12-31 period absolute soft"),
        ("2085년 3월 5일이나 이튿날 이사했다", "2085-03-05..2085-03-06 circa absolute soft"),
        ("작년 말인가 그 이듬해 초에 이사했다", "2095-10-01..2096-03-31 circa relative soft"),
        ("2085년 3월에 이사했다. 다음 달이나 그다음 달에 취직했다", "2085-04-01..2085-05-31 circa relative soft"),
        ("작년 3월에 이사했다. 두 달 뒤나 그다음 달에 취직했다", "2095-05-01..2095-06-30 circa relative soft"),
        ("작년 3월 5일에 이사했다. 다음 주나 그다음 주에 귀국했다", "2095-03-07..2095-03-20 circa relative soft"),
        ("2085년 3월 5일에 이사했다. 이튿날이나 다음다음 날 취직했다", "2085-03-06..2085-03-07 circa relative soft"),
        ("다음 주나 그다음 주에 시험을 본다", "2096-10-15..2096-10-28 circa relative soft"),
    ])
    func chosenTimesAreReadTogether(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 고른 두 때가 떨어졌으면 그 둘을 묻는다 — 앞날은 후보가 아니다.
    @Test(arguments: [
        ("2085년 3월 5일이나 사흘 뒤에 출국했다", "ask:conflict{2085-03-05..2085-03-05,2085-03-08..2085-03-08}"),
        ("2085년 여름이나 이듬해 봄에 이사했다", "ask:conflict{2085-06-01..2085-08-31,2086-03-01..2086-05-31}"),
        ("2085년 3월에 이사했다. 이튿날이나 두 달 뒤에 취직했다", "ask:conflict{2085-03-02..2085-04-01,2085-05-01..2085-05-31}"),
        ("결혼하고 두 달 뒤나 그다음 달에 이사했다", "ask:needsAnchor:wedding"),
    ])
    func chosenTimesApartAreAsked(_ sentence: String, _ expect: String) {
        #expect(told(sentence, context: .empty) == expect, "\(sentence)")
    }

    /// 고른 두 때는 한 셀 자리다.
    @Test(arguments: [
        ("작년 3월이나 4월에 이사했고 두 달 뒤에 취직했다", "2095-05-01..2095-06-30 circa relative soft"),
        ("작년 봄인가 여름에 이사했고 두 달 뒤에 취직했다", "2095-05-01..2095-10-31 circa relative soft"),
        ("2085년인가 2086년에 이사했고 2년 뒤에 취직했다", "2087-01-01..2088-12-31 period relative soft"),
        ("2085년 3월 5일이나 6일에 출국했고 사흘 뒤에 귀국했다", "2085-03-08..2085-03-09 circa relative soft"),
    ])
    func aChoiceOfSaidTimesIsOneBase(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 사이에 일이 없이 늘어놓은 걸음은 앞 걸음과 같은 자리에서 센다 — 「그다음 …」과 이름씨로 맺은 일 뒤의 걸음은 앞 걸음에서다.
    @Test(arguments: [
        ("2085년 3월 5일에 이사했다. 사흘 뒤에도 열흘 뒤에도 비가 왔다", "2085-03-15..2085-03-15 exact relative soft"),
        ("2085년 3월에 이사했다. 다음 달, 다다음 달에도 비가 왔다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 이사했다. 다음 달에도 그다음 달에도 비가 왔다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 이사했고 다음 달과 그다음 달은 가물었다", "2085-05-01..2085-05-31 circa relative soft"),
        ("작년에 결혼하고 두 달 뒤에도 석 달 뒤에도 비가 왔다", "2095-04-01..2096-03-31 circa relative soft"),
        ("작년 3월에 이사하고 사흘 뒤에도 열흘 뒤에도 앓았고 두 달 뒤에 나았다", "2095-05-11..2095-06-10 circa relative soft"),
        ("2085년 3월 5일 출국. 사흘 뒤 파리, 이틀 뒤 런던", "2085-03-10..2085-03-10 exact relative soft"),
    ])
    func listedStepsShareTheBase(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 「…까지」는 일의 끝이다 — 말한 때가 답이고 다음 거리는 그 끝에서 센다. 「A부터 B까지」는 그대로 구간이다.
    @Test(arguments: [
        ("2085년 3월에 이사하고 다음 달까지 쉬었다", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월에 이사하고 다음 달까지 쉬고 두 달 뒤에 취직했다", "2085-06-01..2085-06-30 circa relative soft"),
        ("2085년 3월 5일에 이사하고 다음 달 5일까지 쉬고 사흘 뒤에 취직했다", "2085-04-08..2085-04-08 exact relative soft"),
        ("2085년 3월에 이사했다. 사흘 뒤까지 쉬고 몇 달 뒤에 여행을 갔다", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월에 산 차를 다음 달까지 탔다", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월 5일부터 사흘 뒤까지 쉬었다", "2085-03-05..2085-03-08 month absolute none"),
    ])
    func aStepThatEndsADeedIsTheNextBase(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 센 때에서 시작한 거리(「두 달 뒤부터 사흘 뒤에」)는 그 때에서 이어 센다.
    @Test(arguments: [
        ("2085년 3월에 이사했다. 두 달 뒤부터 사흘 뒤에 취직했다", "2085-05-04..2085-06-03 circa relative soft"),
        ("2085년 3월에 이사했고 두 달 뒤부터 일했다. 사흘 뒤에 그만뒀다", "2085-05-04..2085-06-03 circa relative soft"),
        ("결혼하고부터 두 달 뒤에 이사했다", "ask:needsAnchor:wedding"),
    ])
    func aCountedStartIsTheNextBase(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 이름씨를 꾸미는 때에서 간 걸음의 일(「3월에 만난 친구와 두 달 뒤에 결혼하고」)에서 이어 센다.
    @Test(arguments: [
        ("2085년 3월에 만난 친구와 두 달 뒤에 결혼하고 사흘 뒤에 헤어졌다", "2085-05-04..2085-06-03 circa relative soft"),
        ("2085년 3월에 산 집에 다음 달에 이사하고 두 달 뒤에 취직했다", "2085-06-01..2085-06-30 circa relative soft"),
        ("2085년 3월에 만난 친구와 이듬해에 결혼하고 두 달 뒤에 이사했다", "2086-01-01..2086-12-31 circa relative soft"),
    ])
    func aStepFromADescribingTimeCarriesOn(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 앞 일의 날을 모르면 그 뒤의 지난 일도 지금에서 세지 않는다.
    @Test(arguments: [
        ("1990년에 지은 집에 세를 들었는데 두 달 뒤에 비가 샜고 사흘 뒤에 고쳤다", "ask:noExpression"),
        ("1990년에 지은 집에 세를 들었는데 두 달 뒤에 비가 샜다. 그 이틀 뒤에 고쳤다", "ask:noExpression"),
        ("2085년 3월 5일에 이사하고 몇 달 뒤에 앓고 두 달 뒤에 취직했다. 사흘 뒤에 그만뒀다", "2085-03-05..2085-03-05 exact absolute none"),
    ])
    func distancesAfterAnUnknownDeedAreNotFromNow(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 지난 일의 글에서 앞날은 말한 때에서 센 지난 때에 진다.
    @Test(arguments: [
        ("작년 3월에 이사했다. 두 달 뒤에 취직했다. 내년 5월에 결혼한다", "2095-05-01..2095-05-31 circa relative soft"),
        ("작년 3월에 이사했다. 두 달 뒤에 취직했다. 다음 주에 결혼할 거야", "2095-05-01..2095-05-31 circa relative soft"),
        ("작년 3월에 이사했다. 두 달 뒤에 취직했고 다음 달에 결혼한다", "2095-05-01..2095-05-31 circa relative soft"),
        ("작년 3월에 이사했다. 두 달 뒤에 취직했고 그다음 달에 결혼할 거야", "2095-05-01..2095-05-31 circa relative soft"),
        ("재작년에 이사했고 이듬해에 결혼할 거야", "2094-01-01..2094-12-31 year relative none"),
    ])
    func whatIsToComeYieldsToThePast(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 앞일로 읽으면 앞날이 답이다 — 「그다음 …」은 오늘이 든 때에서도 센다.
    @Test(arguments: [
        ("작년 3월에 이사했다. 두 달 뒤에 취직했다. 내년 5월에 결혼한다", "2097-05-01..2097-05-31 month relative none"),
        ("다음 달이나 그다음 달에 이사할 거야", "2096-11-01..2096-12-31 circa relative soft"),
        ("내년이나 그다음 해에 결혼할 거야", "2097-01-01..2098-12-31 period relative soft"),
        ("오늘은 쉬고 그다음 날 출근할 거야", "2096-10-11..2096-10-11 exact relative soft"),
        ("지난달에 이사했고 그다음 달에 결혼할 거야", "2096-10-01..2096-10-31 circa relative soft"),
    ])
    func whatIsToComeIsTheAnswerWhenLookingAhead(_ sentence: String, _ expect: String) {
        #expect(reading(sentence, direction: .future) == expect, "\(sentence)")
    }

    /// 지난 일만 말한 글은 묻는 후보까지 오늘을 넘지 않는다 — 앞의 때 · 잇는 말 · 걸음을 어떻게 섞어도 같다. 날을 내지 않는 글은 묻는다.
    @Test(arguments: ["2085년 3월에 이사했다. ", "2085년 3월 5일에 이사하고 ", "2080년 여름에 만난 친구와 "])
    func pastStoriesNeverReachTheFuture(_ head: String) {
        for join in ["", "사흘 뒤나 ", "두 달 뒤에도 ", "다음 달이나 ", "이튿날, ", "다음 주까지 쉬고 ", "다음 달과 ", "두 달 뒤가 아니라 ", "이듬해에 결혼하고 ", "몇 달 뒤에 앓았고 "] {
            for end in ["열흘 뒤에 취직했다", "그다음 달에 취직했다", "다음 주에 취직했다", "석 달 뒤 전근", "다음 달까지 쉬었다", "이듬해에 취직했다"] {
                let story = head + join + end, found = told(story, context: .empty), days = found.split { !$0.isNumber && $0 != "-" }.map(String.init).filter { $0.count == 10 }
                #expect(days.isEmpty ? found.hasPrefix("ask:") : days.allSatisfy { $0 < "2096-10-10" }, "\(story)")
            }
        }
    }
}
