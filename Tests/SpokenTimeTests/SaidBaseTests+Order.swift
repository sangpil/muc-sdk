import Testing
@testable import SpokenTime

// 무엇에서 세는가의 차례 — 가장 가까운 앞의 때 · 지금 · 모르는 날(묻기). 날은 합성 값.

private let lived = SpokenReading.Context(birth: nil, anchors: [.init(key: "move", start: day("2092-02-29"))])
/// 2069년 2월에 고등학교를 마친 나이.
private let born = SpokenReading.Context(birth: day("2050-05-10"), anchors: [])

extension SaidBaseTests {
    /// 이름씨를 꾸미는 말에 든 때도 셀 자리가 그것뿐이면 거기서 센다.
    @Test(arguments: [
        ("2085년 3월에 시작한 일인데 6개월 뒤에야 적응했어", "2085-09-01..2085-09-30 circa relative soft"),
        ("2085년 3월에 만난 사람인데 2년 뒤에 결혼했어", "2087-01-01..2087-12-31 circa relative soft"),
        ("2085년 3월에 산 화분이 두 달 뒤에 꽃을 피웠어", "2085-05-01..2085-05-31 circa relative soft"),
        ("2080년에 심은 나무인데 5년 뒤에 처음 열매를 맺었어", "2085-01-01..2085-12-31 circa relative soft"),
        ("작년 5월에 빌린 책인데 석 달 뒤에야 돌려줬어", "2095-08-01..2095-08-31 circa relative soft"),
        ("3월 5일에 맡긴 옷이 사흘 뒤에 나왔어", "2096-03-08..2096-03-08 exact relative soft"),
        ("2085년 3월에 들어간 회사를 6개월 뒤에 그만뒀어", "2085-09-01..2085-09-30 circa relative soft"),
    ])
    func aTimeInsideAModifierIsCountedWhenItIsTheOnlyPlace(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 꾸미는 때와 거리 사이에 때를 말하지 않은 다른 일이 있으면 그 일에서 세야 한다 — 꾸미는 때를 내지 않고 묻는다.
    @Test(arguments: [
        ("1990년에 지은 집으로 이사했는데 두 달 뒤에 비가 샜어", "ask:needsAnchor:move"),
        ("2080년에 만난 사람과 결혼했는데 3년 뒤에 아이가 태어났어", "ask:needsAnchor:wedding"),
        ("1988년에 세운 회사에 취직했는데 1년 뒤에 문을 닫았어", "ask:needsAnchor:first-job"),
        ("작년에 산 가방을 잃어버렸는데 사흘 뒤에 찾았어", "ask:noExpression"),
    ])
    func anotherDeedWithoutItsDayIsAsked(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 그 일의 날이 기록에 있으면 거기서 센다.
    @Test func anotherDeedOnRecordIsCounted() {
        #expect(told("1990년에 지은 집으로 이사했는데 두 달 뒤에 비가 샜어", context: lived) == "2092-04-01..2092-04-30 month lifeEvent none")
        #expect(told("이사했어. 두 달 뒤에 병원에 갔다", context: lived) == "2092-04-01..2092-04-30 month lifeEvent none")
        #expect(told("2092년에 이사했어. 두 달 뒤에 병원에 갔다", context: lived) == "2092-04-01..2092-04-30 month lifeEvent none")
        #expect(told("2080년에 이사했어. 두 달 뒤에 병원에 갔다", context: lived) == "2080-03-01..2081-02-28 circa relative soft")
    }

    /// 뒤가 앞일이거나 「지금부터 · 앞으로」면 지금에서 · 앞의 때도 앞날이면 그 때에서 센다.
    @Test(arguments: [
        ("작년에 만난 친구가 두 달 뒤에 결혼할 거야", "2096-12-01..2096-12-31 month relative none"),
        ("작년에 산 차를 두 달 뒤에 팔 거야", "2096-12-01..2096-12-31 month relative none"),
        ("작년에 이사했는데 지금부터 두 달 뒤에 또 옮길 거야", "2096-12-01..2096-12-31 month relative none"),
        ("작년 3월에 작은 집으로 이사했고 두 달 뒤에 결혼할 거야", "2096-12-01..2096-12-31 month relative none"),
        ("2085년 3월에 이사했는데 앞으로 3년 뒤에 떠날 거야", "2099-01-01..2099-12-31 year relative none"),
        ("내년 3월에 결혼하고 두 달 뒤에 이사할 거야", "2097-05-01..2097-05-31 circa relative soft"),
        ("내년 3월에 결혼할 거야. 두 달 뒤에 이사할 거고.", "2097-05-01..2097-05-31 circa relative soft"),
    ])
    func aComingDeedIsCountedFromNowOrFromTheComingTime(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 문장이 나뉘어도 가장 가까운 앞의 때에서 센다 — 「그 이틀 전 · 이튿날 · 이듬해」도 같다.
    @Test(arguments: [
        ("2085년 3월 5일에 이사했다. 사흘 뒤 인터넷을 달았다.", "2085-03-08..2085-03-08 exact relative soft"),
        ("2085년 3월에 가게를 열었어. 두 달 뒤에 문을 닫았고.", "2085-05-01..2085-05-31 circa relative soft"),
        ("작년 5월에 회사를 그만두고 쉬었다. 석 달 뒤 새 회사에 들어갔다.", "2095-08-01..2095-08-31 circa relative soft"),
        ("2080년에 강릉으로 옮겼다. 그리고 3년 뒤에 가게를 냈다.", "2083-01-01..2083-12-31 circa relative soft"),
        ("2085년 3월에 학교를 옮겼고 두 달이 지나서야 친구가 생겼다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월 5일에 만났다. 그 이틀 전에는 비가 왔다.", "2085-03-03..2085-03-03 exact relative soft"),
        ("2085년 3월 5일에 이사했고 이튿날 출근했다", "2085-03-06..2085-03-06 exact relative soft"),
        ("2085년 3월 5일에 이사했고 다다음 날 출근했다", "2085-03-07..2085-03-07 exact relative soft"),
        ("2085년 3월 5일에 이사했다. 그다음 주에 집들이를 했다", "2085-03-12..2085-03-18 circa relative soft"),
        ("2085년 3월에 이사했고 다다음 달에 집들이를 했다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 산 화분이 다음 달에 꽃을 피웠다", "2085-04-01..2085-04-30 circa relative soft"),
        ("2080년에 결혼했고 이듬해 아이를 낳았다", "2081-01-01..2081-12-31 circa relative soft"),
        ("그끄저께 주문했는데 이틀 뒤에 받았다", "2096-10-09..2096-10-09 exact relative soft"),
        ("2085년 3월에 간 지 두 달 만에 이사했다", "2085-05-01..2085-05-31 circa relative soft"),
    ])
    func theNearestSaidTimeIsTheBase(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 달력의 걸음은 앞의 때가 든 해 · 달의 다음 것이다 — 해를 넘긴 겨울의 이듬해는 말한 해의 다음 해다.
    @Test(arguments: [
        ("작년 12월에 이사했고 이듬해 봄에 결혼했다", "2096-03-01..2096-05-31 circa relative soft"),
        ("2087년 겨울에 폐렴을 앓았고 이듬해 여름에 또 입원했다", "2088-06-01..2088-08-31 circa relative soft"),
        ("9월 20일에 이사했고 이듬달에 집들이를 했다", "2096-10-01..2096-10-31 circa relative soft"),
        ("재작년에 결혼했고 2년 뒤 12월에 아이를 낳았다", "ask:conflict"),
    ])
    func aNamedStepIsTheNextCalendarUnit(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }
    @Test func aNamedStepAfterARecordIsTheNextCalendarUnit() {
        let moved = SpokenReading.Context(birth: nil, anchors: [.init(key: "move", start: day("2095-12-20"))])
        #expect(told("이사했고 이듬해 봄에 결혼했다", context: moved) == "2096-03-01..2096-05-31 circa lifeEvent soft")
        #expect(told("이사하고 이듬달에 결혼했다", context: moved) == "2096-01-01..2096-01-31 month lifeEvent none")
    }

    /// 사흘 앞 · 나흘 뒤의 날을 이르는 낱말.
    @Test func wordsForDaysFartherAway() {
        #expect(reading("그끄저께 비가 왔다") == "2096-10-07..2096-10-07 exact relative none")
        #expect(reading("그끄제 비가 왔다") == "2096-10-07..2096-10-07 exact relative none")
        #expect(reading("그글피에 만나자", direction: .future) == "2096-10-14..2096-10-14 exact relative none")
    }

    /// 거리의 말끝이 달라도 같은 거리다 — 「넘게 · 가까이 · 남짓」은 흐림이다.
    @Test(arguments: ["넘게 지나서야", "가까이 돼서야", "이나 지나서", "있다", "있다가", "남짓 뒤에", "이나 뒤에", "후쯤", "지났을 즈음", "조금 넘어", "이 다 되어서야"])
    func theWordsThatEndADistanceDoNotChangeIt(_ end: String) {
        let gap = end.hasPrefix("이") ? "" : " "
        #expect(reading("작년 3월에 주문했는데 두 달\(gap)\(end) 받았다") == "2095-05-01..2095-05-31 circa relative soft", "\(end)")
    }
    @Test func aSoftDistanceAgoIsRead() { #expect(reading("두 달 남짓 전에 이사했다") == "2096-08-01..2096-08-31 circa relative soft") }

    /// 「A에 …한 지 N 만에」 — A 에서 센 날이 앞날이면 A 는 뒤의 일이 일어난 때다.
    @Test(arguments: [
        ("어제 헤어진 지 1년 만에 그 사람을 봤다", "2096-10-09..2096-10-09 exact relative none"),
        ("재작년에 입사 3년 만에 과장이 됐다", "2094-01-01..2094-12-31 year relative none"),
        ("2080년에 결혼한 지 3년 만에 이혼했다", "2083-01-01..2083-12-31 circa relative soft"),
        ("작년에 결혼하고 3년 만에 이혼했다", "ask:conflict:wedding"),
    ])
    func aSpanThatWouldReachAheadBelongsToTheLaterDeed(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 거리 뒤의 달 · 계절은 센 해 안에서 좁힌다 · 이어 센 거리는 앞 답에서 센다.
    @Test(arguments: [
        ("2080년 3월에 이사했고 3년 뒤 5월에 가게를 냈다", "2083-05-01..2083-05-31 circa relative soft"),
        ("2080년 5월에 결혼했고 이듬해 봄에 아이를 낳았다", "2081-03-01..2081-05-31 circa relative soft"),
        ("2085년 3월 5일에 입원해 사흘 뒤에 수술했고 이틀 뒤에 퇴원했다", "2085-03-10..2085-03-10 exact relative soft"),
    ])
    func theAnswerIsNarrowedAndCarriedOn(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 「A부터 …고 N 뒤」 · 「A로부터 N 뒤」 — A 에서 센다.
    @Test(arguments: [
        ("2080년 3월 20일부터 일했고 사흘 뒤에 그만뒀다", "2080-03-23..2080-03-23 exact relative soft"),
        ("2080년부터 일했고 3년 뒤에 그만뒀다", "2083-01-01..2083-12-31 circa relative soft"),
        ("어제로부터 사흘 뒤", "2096-10-12..2096-10-12 exact relative soft"),
        ("2080년으로부터 3년 뒤", "2083-01-01..2083-12-31 circa relative soft"),
        ("3월 5일로부터 사흘 뒤", "2096-03-08..2096-03-08 exact relative soft"),
        ("지금으로부터 사흘 뒤", "2096-10-13..2096-10-13 exact relative none"),
    ])
    func aDistanceAfterTheStartIsCountedFromIt(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 고름으로 이은 두 거리는 같은 자리에서 센다 — 떨어지면 그 둘을 묻고 맞닿으면 한 구간이다.
    @Test(arguments: [
        ("2080년 3월 20일부터 사흘 뒤인가 열흘 뒤에 그만뒀다", "ask:conflict{2080-03-23..2080-03-23,2080-03-30..2080-03-30}"),
        ("2080년 3월 20일부터 일했고 사흘 뒤인가 열흘 뒤에 그만뒀다", "ask:conflict{2080-03-23..2080-03-23,2080-03-30..2080-03-30}"),
        ("2080년 3월 20일부터 일했고 사흘 뒤인가 나흘 뒤에 그만뒀다", "2080-03-23..2080-03-24 circa relative soft"),
    ])
    func choicesAreCountedFromTheSameTime(_ sentence: String, _ expect: String) {
        #expect(told(sentence, context: .empty) == expect, "\(sentence)")
    }

    /// 「A은 … N 되는 날이다」의 A 가 곧 그 날이다 — 거리는 말하지 않은 일에서 센 것이라 A 에 더하지 않는다.
    @Test(arguments: [
        ("내일은 개업한 지 딱 1년 되는 날이다", "2096-10-11..2096-10-11 exact relative none"),
        ("어제가 할머니 돌아가신 지 10년 된 날이었다", "2096-10-09..2096-10-09 exact relative none"),
        ("지난달 3일이 가게 문 연 지 3년 되는 날이었다", "2096-09-03..2096-09-03 exact relative none"),
        ("작년은 우리가 만난 지 20년 되던 해였다", "2095-01-01..2095-12-31 year relative none"),
        ("작년에 결혼한 지 100일 되던 날 여행을 갔다", "2095-04-11..2096-04-09 circa relative soft"),
    ])
    func theDayThatADistanceNamesIsTheSaidTime(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 「…기 N 전」은 그 일에서 거꾸로 센다 — 그 날을 모르면 지금에서 세지 않고 묻는다.
    @Test(arguments: [
        ("초등학교 들어가기 두 달 전에 수두를 앓았다", "2057-01-01..2057-01-31 circa lifeEvent soft"),
        ("첫 회사에 들어가기 일주일 전에 정장을 맞췄다", "ask:needsAnchor:first-job"),
        ("가게 문을 열기 한 달 전에 간판을 달았다", "ask:noExpression"),
        ("시험을 보기 이틀 전에 배탈이 났다", "ask:noExpression"),
        ("작년 3월에 떠나기 사흘 전에 짐을 쌌다", "2095-02-26..2095-03-28 circa relative soft"),
        ("2085년 3월에 가꾸기 두 달 전에 이사했다", "2085-01-01..2085-01-31 circa relative soft"),
        ("딸기 이틀 전에 샀어", "2096-10-08..2096-10-08 exact relative none"),
    ])
    func aDistanceBeforeADeedIsCountedBackFromIt(_ sentence: String, _ expect: String) {
        #expect(told(sentence, context: born) == expect, "\(sentence)")
    }

    /// 길이 · 다시 만난 일의 「만에」 · 수를 모르는 거리는 말한 때다.
    @Test(arguments: [
        ("2080년 3월 20일부터 사흘 동안 일했고 이틀 뒤에 그만뒀다", "2080-03-20..2080-03-20 exact absolute none"),
        ("2085년 3월에 친구를 10년 만에 만났다", "2085-03-01..2085-03-31 month absolute none"),
        ("작년에 동창을 3년 만에 봤어", "2095-01-01..2095-12-31 year relative none"),
        ("2085년 3월에 이사했는데 몇 달 뒤에 또 옮겼어", "2085-03-01..2085-03-31 month absolute none"),
    ])
    func whatIsNotACountKeepsTheSaidTime(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 학교의 처음과 끝은 생년에서 — 3월에 들어가 2월에 마친다. 생년을 모르면 생년을 묻는다.
    @Test(arguments: [
        ("고등학교를 졸업하고 2년 뒤에 취직했다", "2071-01-01..2071-12-31 circa lifeEvent soft"),
        ("고등학교를 졸업했다. 두 달 뒤에 취직했다", "2069-04-01..2069-04-30 circa lifeEvent soft"),
        ("중학교에 입학하고 두 달 뒤에 이사했다", "2063-05-01..2063-05-31 circa lifeEvent soft"),
        ("초등학교에 들어가고 1년 뒤에 이사했다", "2058-01-01..2058-12-31 circa lifeEvent soft"),
    ])
    func schoolsAreCountedFromTheBirthYear(_ sentence: String, _ expect: String) {
        #expect(told(sentence, context: born) == expect, "\(sentence)")
        #expect(told(sentence, context: .empty) == "ask:needsBirth", "\(sentence)")
    }

    /// 나이 · 학년으로 말한 때에서도 센다 — 그 때에 일어난 사건은 제 날을 몰라도 셀 자리를 바꾸지 않는다. 지난 일인데 그 나이가 아직 앞이면 묻는다.
    @Test(arguments: [
        ("서른 살에 결혼했고 2년 뒤에 아이를 낳았다", "2081-01-01..2082-12-31 period relative soft"),
        ("서른 살에 결혼했다. 2년 뒤에 아이를 낳았다.", "2081-01-01..2082-12-31 period relative soft"),
        ("서른 살에 가게를 열었고 2년 뒤에 아이를 낳았다", "2081-01-01..2082-12-31 period relative soft"),
        ("고3 때 이사했다. 이듬해에 대학에 갔다.", "2069-03-01..2070-02-28 circa relative soft"),
        ("고3 때 만난 친구와 결혼했고 2년 뒤에 아이를 낳았다", "ask:needsAnchor:wedding"),
        ("서른 살에 이사했는데 두 달 뒤에 갈 걸 그랬어", "2079-01-01..2080-12-31 period age soft"),
        ("쉰 살에 결혼했고 2년 뒤에 아이를 낳았다", "ask:conflict:wedding"),
        ("쉰 살에 가게를 열었다. 2년 뒤에 문을 닫았다", "ask:conflict"),
        ("쉰 살에 가게를 열고 2년 뒤에 문을 닫을 거야", "2101-01-01..2102-12-31 period relative soft"),
    ])
    func agesAndGradesAreTimesToCountFrom(_ sentence: String, _ expect: String) {
        #expect(told(sentence, context: born) == expect, "\(sentence)")
    }

    /// 말한 때와 사건 낱말 사이에 다른 말이 서도 그 때에서 센다 — 그 때가 이름씨를 꾸미면 사건의 날을 묻는다.
    @Test(arguments: [
        ("작년 3월에 작은 집으로 이사하고 두 달 뒤에 취직했다", "2095-05-01..2095-05-31 circa relative soft"),
        ("2085년 3월 5일에 강남에 있는 회사에 입사했고 석 달 뒤에 그만뒀다", "2085-06-01..2085-06-30 circa relative soft"),
        ("작년 3월에 전세가 아니라 월세로 이사하고 두 달 뒤에 후회했다", "2095-05-01..2095-05-31 circa relative soft"),
        ("작년에 만난 친구와 결혼하고 두 달 뒤에 이사했다", "ask:needsAnchor:wedding"),
        ("작년에 타던 차를 팔고 결혼하고 두 달 뒤에 이사했다", "ask:needsAnchor:wedding"),
        ("어제, 아니 결혼하고 사흘 뒤", "ask:needsAnchor:wedding"),
        ("1990년에 지은 집으로 이사하고 두 달 뒤에 비가 샜다", "ask:needsAnchor:move"),
        ("작은 집으로 이사하고 두 달 뒤에 취직했다", "ask:needsAnchor:move"),
    ])
    func wordsBetweenTheTimeAndTheEventDoNotHideTheTime(_ sentence: String, _ expect: String) {
        #expect(told(sentence, context: .empty) == expect, "\(sentence)")
    }

    /// 거리가 되풀이돼도 읽는 시간은 글 길이의 제곱이 아니다 — 길이가 여덟 배면 시간도 여덟 배 안팎이다(제곱이면 예순네 배).
    @Test(.timeLimit(.minutes(1)), arguments: ["작년에 산 차를 씻었다. 두 달 뒤에 갈 걸 그랬다. ", "비가 왔다. 두 달 뒤에 눈이 왔다. ", "2080년 5월에 만났다. 몇 달 뒤에 헤어졌다. "])
    func longStoriesAreReadInTime(_ unit: String) {
        let took = { (n: Int) -> Double in
            let start = spent()
            _ = told(String(repeating: unit, count: n), context: .empty)
            return spent() - start
        }
        let limit = (0..<3).map { _ in took(120) }.min()! * 32
        #expect((0..<3).lazy.map { _ in took(960) }.contains { $0 < limit }, "120 마디의 32배(\(limit)초)를 넘는다")
    }
}
