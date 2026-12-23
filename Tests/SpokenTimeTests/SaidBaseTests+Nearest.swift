import Foundation
import Testing
@testable import SpokenTime

// 가장 가까운 앞의 때 — 때가 여럿인 글 · 해 없이 말한 때 · 이어 센 걸음 · 고쳐 말한 거리 · 맥락의 사건. 날은 합성 값.

extension SaidBaseTests {
    /// 말한 때가 여럿이면 가장 가까운 앞의 때에서 센다 — 해 없이 말한 달 · 계절 · 날 · 요일은 바로 앞에 말한 때 뒤로 처음 오는 그때다.
    @Test(arguments: [
        ("2085년 3월에 이사하고 4월에 취직했는데 두 달 뒤에 그만뒀다", "2085-06-01..2085-06-30 circa relative soft"),
        ("2085년 3월 5일에 출국했다. 3월 20일에 귀국했다. 사흘 뒤에 출근했다", "2085-03-23..2085-03-23 exact relative soft"),
        ("2085년 3월 5일에 이사했고 20일에 짐을 풀었다. 사흘 뒤에 출근했다", "2085-03-23..2085-03-23 exact relative soft"),
        ("2085년 11월에 이사했고 2월에 취직했다. 두 달 뒤에 그만뒀다", "2086-04-01..2086-04-30 circa relative soft"),
        ("작년 봄에 이사했고 여름에 취직했다. 두 달 뒤에 그만뒀다", "2095-08-01..2095-10-31 circa relative soft"),
        ("2085년 3월 5일에 이사했고 금요일에 출근했다. 이틀 뒤에 그만뒀다", "2085-03-11..2085-03-11 exact relative soft"),
        ("2085년 3월에 이사했고 연말에 취직했다. 두 달 뒤에 그만뒀다", "2085-12-01..2086-02-28 circa relative soft"),
        ("2080년에 결혼했고 2083년에 아이를 낳았다. 2년 뒤에 이사했다", "2085-01-01..2085-12-31 circa relative soft"),
        ("재작년에 결혼해서 작년에 아이를 낳고 한 달 뒤에 복직했다", "2095-02-01..2096-01-31 circa relative soft"),
        ("작년 3월에 이사했는데 지난달에 또 이사했고 이틀 뒤에 짐을 풀었다", "2096-09-03..2096-10-02 circa relative soft"),
        ("작년 3월 이사. 5월 취직. 두 달 뒤 전근.", "2095-07-01..2095-07-31 circa relative soft"),
        ("2085년 3월에 이사했고 두 달 뒤에 취직했다. 8월에 그만뒀다", "2085-05-01..2085-05-31 circa relative soft"),
    ])
    func theNearestOfSeveralTimesIsTheBase(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 문장이 나뉘어도 해 없이 말한 때의 해는 앞의 때를 잇는다 — 바로 앞이 걸음이면(「이듬해 5월」) 그 걸음이 닿은 해다.
    @Test(arguments: [
        ("2085년 3월에 이사했다. 5월에 취직했고 두 달 뒤에 그만뒀다", "2085-07-01..2085-07-31 circa relative soft"),
        ("2085년 3월에 이사했다. 이듬해 5월에 취직했고 두 달 뒤에 그만뒀다", "2086-07-01..2086-07-31 circa relative soft"),
        ("작년 가을에 이사했고 1월에 취직했다. 두 달 뒤에 그만뒀다", "2096-03-01..2096-03-31 circa relative soft"),
        ("2085년에 이사했다. 12월에 취직했고 사흘 뒤에 그만뒀다", "2085-12-04..2086-01-03 circa relative soft"),
        ("2085년 3월에 이사했다. 늦가을에 취직했다. 두 달 뒤에 그만뒀다", "2085-11-01..2086-01-31 circa relative soft"),
        ("2085년 3월에 이사했다. 여름이 되자 취직했다. 두 달 뒤에 그만뒀다", "2085-08-01..2085-10-31 circa relative soft"),
        ("2085년 3월에 이사했다. 여름 무렵에 취직했다. 두 달 뒤에 그만뒀다", "2085-08-01..2085-10-31 circa relative soft"),
        ("2085년 3월에 이사했다. 그해 말에 취직했다. 두 달 뒤에 그만뒀다", "2085-12-01..2086-02-28 circa relative soft"),
    ])
    func aYearlessTimeTakesTheYearBeforeIt(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 앞의 때에 이어 붙은 요일 · 계절 · 연말은 그 때를 좁힌다 — 날과 요일이 어긋나면 날이 또렷하다.
    @Test(arguments: [
        ("2085년 3월 5일 월요일에 이사했고 이틀 뒤에 출근했다", "2085-03-07..2085-03-07 exact relative soft"),
        ("2085년 3월 5일 일요일에 이사했고 이틀 뒤에 출근했다", "2085-03-07..2085-03-07 exact relative soft"),
        ("2주 전 금요일에 이사했고 이틀 뒤에 출근했다", "2096-09-30..2096-09-30 exact relative soft"),
        ("3년 전 여름에 이사했고 두 달 뒤에 취직했다", "2093-08-01..2093-10-31 circa relative soft"),
        ("작년 어느 가을날 이사했고 두 달 뒤에 취직했다", "2095-11-01..2096-01-31 circa relative soft"),
        ("작년 연말에 이사했고 두 달 뒤에 취직했다", "2095-12-01..2096-02-29 circa relative soft"),
    ])
    func aTimeRightAfterAnotherNarrowsIt(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 다른 낱말이 붙은 때(「여름휴가 때 · 5월달에 · 그저께저녁에」)도 셀 자리다.
    @Test(arguments: [
        ("작년 여름휴가 때 만났고 두 달 뒤에 헤어졌다", "2095-08-01..2095-10-31 circa relative soft"),
        ("작년 겨울캠프에서 만났고 두 달 뒤에 헤어졌다", "2096-02-01..2096-04-30 circa relative soft"),
        ("작년 5월달에 이사했고 두 달 뒤에 취직했다", "2095-07-01..2095-07-31 circa relative soft"),
        ("그저께저녁에 앓았고 하루 뒤에 나았다", "2096-10-09..2096-10-09 exact relative soft"),
    ])
    func aTimeJoinedToAnotherWordIsATime(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 앞의 때가 이름씨를 꾸미면 그 해를 잇지 않고, 달의 날과 요일은 앞의 때가 그만큼 좁을 때만 안다.
    @Test(arguments: [
        ("2080년에 산 차를 5월에 팔았다. 두 달 뒤에 새 차를 샀다", "2096-07-01..2096-07-31 circa relative soft"),
        ("2085년 3월에 이사했고 주말에 친구를 만났다. 이틀 뒤에 여행을 갔다", "2085-03-03..2085-04-02 circa relative soft"),
        ("2085년에 이사했고 20일에 짐을 풀었다. 사흘 뒤에 출근했다", "2085-01-01..2085-12-31 year absolute none"),
    ])
    func aSmallTimeNeedsAClearOneBeforeIt(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 사이에 날을 모르는 일이 있으면(「한참 뒤 · 몇 달 뒤 · 추석」) 말한 때 그대로다 — 달로 세면 「며칠 뒤」는 없는 것과 같다.
    @Test(arguments: [
        ("2085년 3월에 이사했다. 한참 뒤에 취직했다. 두 달 뒤에 그만뒀다", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월에 이사했다. 몇 달 뒤에 취직했고 1년 뒤에 그만뒀다", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월에 이사했다. 추석에 청혼했다. 두 달 뒤에 결혼했다", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월에 이사했다. 스무 살에 취직했다. 두 달 뒤에 그만뒀다", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월 5일에 이사했다. 며칠 뒤에 앓았다. 이틀 뒤에 나았다", "2085-03-05..2085-03-05 exact absolute none"),
        ("2085년 3월에 이사했다. 며칠 뒤에 앓았다. 두 달 뒤에 취직했다", "2085-05-01..2085-05-31 circa relative soft"),
    ])
    func aDeedAtAnUnknownTimeBetweenKeepsTheSaidTime(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 사건의 때가 앞의 때에서 간 걸음이면(「두 달 뒤에 · 이듬해에 취직하고」) 그 걸음에서 이어 센다.
    @Test(arguments: [
        ("2085년 3월에 이사했다. 두 달 뒤에 취직하고 1년 뒤에 그만뒀다", "2086-01-01..2086-12-31 circa relative soft"),
        ("2085년 3월에 이사했고 두 달 뒤에 개업했다. 석 달 뒤에 취직하고 1년 뒤에 그만뒀다", "2086-01-01..2086-12-31 circa relative soft"),
        ("2085년 3월에 이사했다. 이듬해에 결혼하고 1년 뒤에 아이를 낳았다", "2087-01-01..2087-12-31 circa relative soft"),
        ("2085년 3월 5일에 이사하고 이듬해에 결혼하고 두 달 뒤에 여행을 갔다", "2086-03-01..2087-02-28 circa relative soft"),
        ("작년 3월에 이사했다. 다음 달에 취직하고 두 달 뒤에 그만뒀다", "2095-06-01..2095-06-30 circa relative soft"),
        ("작년 3월 5일에 이사했다. 이튿날 결혼하고 두 달 뒤에 헤어졌다", "2095-05-01..2095-05-31 circa relative soft"),
        ("내후년에 막내가 제대하면 1년 뒤에는 우리도 시골로 갈 거야", "2099-01-01..2099-12-31 circa relative soft"),
    ])
    func aStepBeforeTheDeedIsCountedFirst(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 고쳐 말한 거리는 앞 거리와 같은 자리에서 센다.
    @Test(arguments: [
        ("2085년 3월에 이사했는데 두 달 뒤가 아니라 석 달 뒤에 취직했다", "2085-06-01..2085-06-30 circa relative soft"),
        ("2085년 3월에 이사했고 두 달 뒤, 아니 석 달 뒤에 취직했다", "2085-06-01..2085-06-30 circa relative soft"),
        ("2085년 3월에 이사했고 두 달 뒤 말고 석 달 뒤에 취직했다", "2085-06-01..2085-06-30 circa relative soft"),
        ("2085년 3월에 이사했고 두 달 뒤에 취직했어. 아니, 석 달 뒤에 취직했어", "2085-06-01..2085-06-30 circa relative soft"),
        ("작년 3월에 결혼하고 두 달 뒤가 아니라 석 달 뒤에 이사했다", "2095-06-01..2095-06-30 circa relative soft"),
        ("2085년 3월에 이사했고 두 달 뒤, 아니 석 달 뒤에 취직하고 1년 뒤에 그만뒀다", "2086-01-01..2086-12-31 circa relative soft"),
        ("2085년 3월 5일에 이사했다. 사흘 뒤가 아니라 한 열흘 뒤에 만났다", "2085-03-15..2085-03-15 exact relative soft"),
        ("2085년 3월에 이사했고 두 달 뒤에 취직했어. 아니 한 석 달 뒤에 했어", "2085-06-01..2085-06-30 circa relative soft"),
    ])
    func aCorrectedDistanceStartsWhereTheFirstDid(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 아니라고 한 거리는 이 글의 때가 아니다.
    @Test(arguments: [
        ("작년 3월에 이사했다. 두 달 뒤가 아니었다", "2095-03-01..2095-03-31 month relative none"),
        ("2085년 3월 5일에 이사했다. 사흘 뒤가 아니라 그날 만났다", "2085-03-05..2085-03-05 exact absolute none"),
        ("2085년 3월 5일에 이사했다. 사흘 뒤가 아니라 한참 뒤에 만났다", "2085-03-05..2085-03-05 exact absolute none"),
    ])
    func aDeniedDistanceIsNoTime(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 맞세운 때(「3월이 아니라 · 3월 말고」) 뒤의 지난 일은 그 때에서 센다 — 앞일은 아니다.
    @Test(arguments: [
        ("작년 3월이 아니라 두 달 뒤에 이사했다", "2095-05-01..2095-05-31 circa relative soft"),
        ("작년 3월 말고 두 달 뒤 출국", "2095-05-01..2095-05-31 circa relative soft"),
        ("2085년 3월 5일 말고 그 전날 만났다", "2085-03-04..2085-03-04 exact relative soft"),
        ("2085년 3월이 아니라 다음 달에 이사했다", "2085-04-01..2085-04-30 circa relative soft"),
        ("작년 3월에 이사한 게 아니라 다음 달에 결혼했다", "2095-04-01..2095-04-30 circa relative soft"),
        ("2085년 3월 말고 두 달 뒤에 갈래", "2085-03-01..2085-03-31 month absolute none"),
        ("내일 말고 사흘 뒤에 만난다", "2096-10-13..2096-10-13 exact relative none"),
    ])
    func aContrastedTimeIsStillTheBase(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 앞에 말한 때보다 뒤로 센 때가 답이다 — 옛일을 떠올린 말에서 센 때와 지난 일의 앞날은 답이 아니다.
    @Test(arguments: [
        ("지난주에 옛집에 갔다. 그 집은 2050년에 지어서 2년 뒤에 고쳤다", "2096-10-01..2096-10-07 month relative none"),
        ("작년 3월에 이사했다. 내년 3월에 결혼하고 두 달 뒤에 이사한다", "2095-03-01..2095-03-31 month relative none"),
        ("2080년에 지은 집이 있었다. 며칠 전에 팔았다", "ask:noExpression"),
        ("올봄에 산 화분이 있었어. 두 달 전에 죽었어", "2096-08-01..2096-08-31 month relative none"),
        ("2080년에 지은 집이 며칠 전 사진에 찍혔다", "ask:noExpression"),
    ])
    func aLookBackIsNotTheAnswer(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 나이 · 해 · 철처럼 두 달이 넘는 때를 한 달에 못 미치게 가면 그 때를 벗어나지 않는다 — 구간을 밀지 않고 말한 때가 답이다.
    @Test(arguments: [
        ("2085년에 입원했는데 사흘 뒤에 퇴원했어", "2085-01-01..2085-12-31 year absolute none"),
        ("2085년 여름에 이사했고 이튿날 취직했다", "2085-06-01..2085-08-31 circa absolute+season soft"),
        ("2080년대에 이사했고 그 이틀 뒤에 취직했다", "2080-01-01..2089-12-31 period absolute soft"),
        ("2085년 여름에 이사했다. 이튿날 개업했다. 이틀 뒤에 문을 닫았다", "2085-06-01..2085-08-31 circa absolute+season soft"),
        ("작년에 입학했는데 일주일 뒤 전학을 갔다", "2095-01-01..2095-12-31 year relative none"),
        ("2085년에 이사했고 두 달 뒤에 취직했다", "2085-03-01..2086-02-28 circa relative soft"),
        ("2085년 3월에 이사했고 사흘 뒤에 취직했다", "2085-03-04..2085-04-03 circa relative soft"),
        ("2085년 여름으로부터 이틀 뒤", "2085-06-03..2085-09-02 circa relative soft"),
    ])
    func aShortStepStaysInAWideTime(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 나이 · 학교 시절 뒤의 걸린 시간은 그 나이 · 시절 그대로다.
    @Test func aShortStepStaysInTheAge() {
        let adult = SpokenReading.Context(birth: day("1995-05-20"), anchors: [])
        #expect(told("열여덟에 가출 시도했는데 하루 만에 돌아옴", context: adult) == "2012-01-01..2013-12-31 period age soft")
        let pupil = SpokenReading.Context(birth: day("2070-05-20"), anchors: [])
        #expect(told("고등학교 때 입원했는데 일주일 뒤 퇴원했다", context: pupil) == "2086-03-01..2089-02-28 period schoolStage soft")
    }

    /// 걸음에 맞닿은 기록의 사건(「이듬해에 결혼하고」)은 그 때 안의 날에서 세고, 그 때 밖이면 말한 걸음에서 센다.
    @Test func aRecordedDeedInsideTheStepIsTheBase() {
        let wed = SpokenReading.Context(birth: nil, anchors: [.init(key: "wedding", start: day("2084-05-19"))])
        let month = "2084-07-01..2084-07-31 month lifeEvent none"
        for sentence in ["2083년 3월에 이사했다. 이듬해에 결혼하고 두 달 뒤에 여행을 갔다", "2083년 3월에 이사했고 이듬해에 결혼했다. 두 달 뒤에 여행을 갔다", "2083년 3월에 이사하고 열네 달 뒤에 결혼했다. 두 달 뒤에 여행을 갔다"] {
            #expect(told(sentence, context: wed) == month, "\(sentence)")
        }
        #expect(told("2085년 3월에 이사했고 이듬해에 결혼했다. 두 달 뒤에 여행을 갔다", context: wed) == "2086-03-01..2087-02-28 circa relative soft")
        #expect(told("결혼하고 두 달 뒤가 아니라 석 달 뒤에 이사했다", context: wed) == "2084-08-01..2084-08-31 month lifeEvent none")
        #expect(told("결혼하고 두 달 뒤가 아니라 한 석 달 뒤에 이사했다", context: wed) == "2084-08-01..2084-08-31 month lifeEvent none")
        #expect(told("결혼하고 두 달 뒤가 아니라 석 달 뒤에 이사했다", context: .empty) == "ask:needsAnchor:wedding")
    }

    /// 남의 일에서 센 거리 뒤의 거리는 앞의 때에 더하지 않는다 — 앞일을 읽으면 지금에서 센다.
    @Test func aDistanceAfterSomeoneElsesDeed() {
        let story = "2096년 3월에 이사했다. 사흘 뒤에 집안 청소. 친구가 결혼하고 두 달 뒤 집들이. 이틀 뒤에 출국할 거야"
        #expect(reading(story) == "2096-03-04..2096-04-03 circa relative soft")
        #expect(reading(story, direction: .future) == "2096-10-12..2096-10-12 exact relative none")
    }

    /// 앞 글을 끊어 보는 자리는 문장의 처음이다 — 때의 낱말이 잘려 다른 때(「재작년」의 「작년」)가 되지 않는다.
    @Test func windowsDoNotCutATime() {
        let plain = String(repeating: "날이 맑고 바람이 불었다. ", count: 14)
        for word in ["재작년", "작년"] {
            for pad in 0..<14 {
                let story = word + " 3월에 이사했다. " + String(repeating: "참 ", count: pad) + plain + "두 달 뒤에 취직했다"
                #expect(reading(story) == (word == "작년" ? "2095" : "2094") + "-05-01.." + (word == "작년" ? "2095" : "2094") + "-05-31 circa relative soft", "\(word) \(pad)")
            }
        }
    }
}
