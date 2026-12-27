import Foundation
import Testing
@testable import SpokenTime

// 낱말 하나 · 글자 하나가 가르는 자리 — 비슷한 꼴의 다른 말을 때나 계획으로 읽지 않는다. 날은 합성 값.

private func anchors(_ rows: [(String, String)]) -> SpokenReading.Context {
    .init(birth: nil, anchors: rows.map { .init(key: $0.0, start: day($0.1)) })
}

extension SaidBaseTests {
    /// 다른 낱말의 토막(「예정표 · 5월호 · 있으면서」)이나 다른 뜻(「죽을 고비 · 현직 검사 · 끝까지 봤다」)은 계획 · 때 · 거리의 끝 · 다시 만남이 아니다.
    @Test(arguments: [
        ("2085년 3월 5일에 이사하고 사흘 뒤에 죽을 고비를 넘겼다", "2085-03-08..2085-03-08 exact relative soft"),
        ("2085년 3월 5일에 도착하고 열흘 뒤에 예정표를 받았다", "2085-03-15..2085-03-15 exact relative soft"),
        ("2085년 3월 5일에 새 담당자를 만났다. 사흘 뒤에 그가 현직 검사라서 놀랐다", "2085-03-08..2085-03-08 exact relative soft"),
        ("2085년 3월 5일에 영화를 보기 시작했다. 사흘 만에 끝까지 봤다", "2085-03-08..2085-03-08 exact relative soft"),
        ("2085년에 이사했다. 이듬해 5월호 봤다", "2086-01-01..2086-12-31 circa relative soft"),
        ("2085년 3월 5일에 섬에 도착했다. 사흘 있으면서 섬을 둘러봤다", "2085-03-05..2085-03-05 exact absolute none"),
        ("2085년 3월 5일에 이사하고 사흘, 거의 잠을 못 잤다", "2085-03-05..2085-03-05 exact absolute none"),
        ("2085년 3월 5일에 입원했는데 열흘 뒤에 받는 검사가 벌써 걱정됐어", "2085-03-05..2085-03-05 exact absolute none"),
        ("2085년 3월에 이사했고 다음 달 99일에 취직했다", "2085-04-01..2085-04-30 circa relative soft"),
        ("2085년 3월 5일에 입원했는데 열흘 뒤에 받는 검사에서 이상이 발견됐다", "2085-03-15..2085-03-15 exact relative soft"),
        ("2085년 3월 5일에 발령받았다. 사흘 뒤에 부장 회의라서 긴장했다", "2085-03-05..2085-03-05 exact absolute none"),
        ("2085년 3월 5일에 입원했다. 사흘 뒤에 있을 고비가 걱정됐다", "2085-03-05..2085-03-05 exact absolute none"),
        ("2085년 3월에 가게를 열었고 2년 만에 가족을 모두 봤다", "2085-03-01..2085-03-31 month absolute none"),
    ])
    func aWordThatOnlyLooksAlike(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 앞의 때를 다른 꼴로 다시 말했다 — 「인」으로 이은 요일은 그 날이고, 날수로 센 날과 요일이 어긋나면 날수가 또렷하다. 센 달 안의 날을 밝히면 그 날이다.
    @Test(arguments: [
        ("2085년 3월 5일인 월요일에 출국했다. 이틀 뒤에 출근했다", "2096-10-10", "2085-03-07..2085-03-07 exact relative soft"),
        ("7일 전 금요일에 이사했고 이틀 뒤에 출근했다", "2096-10-10", "2096-10-05..2096-10-05 exact relative soft"),
        ("1주 전 금요일에 이사했고 이틀 뒤에 출근했다", "2096-10-10", "2096-10-07..2096-10-07 exact relative soft"),
        ("2085년 3월에 가게를 열었다. 두 달 뒤에, 정확히 5월 1일에 문을 닫았다", "2085-10-10", "2085-05-01..2085-05-01 exact relative none"),
        ("2084년 1월에 출국했다. 2월 28일에 귀국했다. 이틀 뒤에 출근했다", "2095-10-10", "2084-03-01..2084-03-01 exact relative soft"),
        ("2085년 3월에 이사하고 두 달이 지나, 5월에 결혼하고 사흘 뒤에 여행을 갔다", "2096-10-10", "2085-05-04..2085-06-03 circa relative soft"),
    ])
    func aTimeSaidAgain(_ sentence: String, _ now: String, _ expect: String) {
        #expect(reading(sentence, now: now) == expect, "\(sentence)")
    }

    /// 글자 꼴이 달라도 같은 글이다 — 전각 숫자 · 거듭 띈 빈칸 · 줄 바꿈.
    @Test(arguments: [
        ("\u{FF12}\u{FF10}\u{FF18}\u{FF15}년 \u{FF13}월 \u{FF15}일에 이사했다", "2085-03-05..2085-03-05 exact absolute none"),
        ("2085년 3월 5일에 이사했고 \u{FF12}\u{FF10}일에 짐을 풀었다. 사흘 뒤에 출근했다", "2085-03-23..2085-03-23 exact relative soft"),
        ("2085년에 이사했는데 전  해에 결혼했다", "2084-01-01..2084-12-31 circa relative soft"),
        ("2085년 3월에 이사했다.\n두 달 뒤에 취직했다", "2085-05-01..2085-05-31 circa relative soft"),
    ])
    func theSameTextInOtherShapes(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 문장이 아주 길어 한 번에 다 보지 못해도 때를 말한 낱말이 잘리지 않는다(「재작년」 ⟂ 「작년」).
    @Test func aLongSentenceKeepsItsWordsWhole() {
        let sentence = String(repeating: "정말 ", count: 100) + "재작년 3월에 " + String(repeating: "아주 ", count: 75) + "깊이 잠들었고 두 달 뒤에 취직했다"
        #expect(reading(sentence) == "2094-05-01..2094-05-31 circa relative soft")
        // 해 없이 말한 때의 해는 한 번에 보는 데보다 앞에 있어도 잇는다
        #expect(reading("2085년 3월에 이사했고 " + String(repeating: "아주 ", count: 100) + "깊이 잠들었고 5월에 결혼하고 두 달 뒤에 취직했다") == "2085-07-01..2085-07-31 circa relative soft")
    }

    /// 거리가 길게 이어져도 걸음마다 잇는다 — 스물넷을 넘으면 스물넷째 걸음의 때고, 지금에서 세지 않는다. 사건에 맞닿아 한 번에 더한 토막들은 한 걸음이다.
    @Test func manyDistancesInARow() {
        let wedding = anchors([("wedding", "2085-03-05")])
        #expect(reading("2085년 3월 5일에 이사했다. " + String(repeating: "하루 뒤에 앓았다. ", count: 9)) == "2085-03-14..2085-03-14 exact relative soft")
        #expect(reading("2085년 3월 5일에 이사했다. " + String(repeating: "하루 뒤에 앓았다. ", count: 30)) == "2085-03-29..2085-03-29 exact relative soft")
        #expect(reading("2085년 3월 5일에 이사했다. " + String(repeating: "하루 뒤에 앓았다. ", count: 6) + "다음 달 15일에 검진을 받았다") == "2085-04-15..2085-04-15 exact relative soft")
        #expect(told("결혼하고 " + String(repeating: "하루 뒤에 ", count: 9) + "이사했다", context: wedding) == "2085-03-06..2085-03-06 exact lifeEvent none")
        #expect(told("결혼하고 " + String(repeating: "하루 뒤에 산책하고 ", count: 6) + "하루 뒤에 이사했다", context: wedding) == "2085-03-12..2085-03-12 exact lifeEvent none")
        #expect(told("결혼하고 " + String(repeating: "하루 뒤에 산책하고 ", count: 14) + "하루 뒤에 이사했다", context: wedding) == "2085-03-20..2085-03-20 exact lifeEvent soft")
    }

    /// 앞일의 글에서 빼고 말한 때(「3월 말고」)는 셀 자리도 답도 아니다 — 어느 쪽으로 읽어도 지금에서 센다.
    @Test(arguments: ["2085년 3월 말고 두 달 뒤에 갈래", "3월 말고 두 달 뒤에 갈래"], [SpokenReading.Direction.past, .future])
    func aTimeSetAsideLookingAhead(_ sentence: String, _ direction: SpokenReading.Direction) {
        #expect(reading(sentence, direction: direction) == "2096-12-01..2096-12-31 month relative none", "\(sentence)")
    }

    /// 기록의 사건에서 센다 — 해를 넘긴 겨울의 이듬해는 겨울이 시작한 해의 다음 해 · 붙여 쓴 「갔다왔다」는 다녀온 날 · 첫 기록만 오늘보다 앞이면 새 회사에 들어간 날을 모른다 · 주년 앞의 일에는 주년의 해를 붙이지 않는다.
    @Test func eventsInTheRecords() {
        #expect(told("2085년 겨울에 결혼했고 이듬해에 이사했다", context: anchors([("wedding", "2086-01-15")])) == "2086-01-01..2086-12-31 year lifeEvent none")
        #expect(told("군대 갔다왔다. 두 달 뒤에 여행을 갔다", context: anchors([("military-enlist", "2080-01-05"), ("military-discharge", "2081-05-05")])) == "2081-07-01..2081-07-31 month lifeEvent none")
        #expect(told("새 회사에 들어가고 사흘 뒤에 이사했다", context: anchors([("first-job", "2094-01-10"), ("first-job", "2096-10-09")])) == "ask:conflict:first-job")
        #expect(told("새 회사에 들어가고 한 달 뒤에 이사했다", context: anchors([("first-job", "2096-09-05"), ("first-job", "2096-09-20")])) == "ask:conflict:first-job")
        #expect(told("2096년에 새 회사에 들어가고 사흘 뒤에 이사했다", context: anchors([("first-job", "2094-01-10"), ("first-job", "2096-09-01"), ("first-job", "2096-10-09")])).hasPrefix("2096-09-04..2096-09-04 exact"))
        #expect(told("결혼한 지 사흘, 못 오던 친구가 드디어 찾아왔다", context: anchors([("wedding", "2085-03-05")])).hasPrefix("2085-03-08..2085-03-08 exact"))
        for sentence in ["결혼 10주년이 되기 전에 여행을 갔다", "결혼 10주년 전에 여행을 갔다"] {
            #expect(told(sentence, context: anchors([("wedding", "2084-05-10")])) == "ask:noExpression", "\(sentence)")
        }
    }

    /// 날을 내지 못한 남의 일이 뒤에 서도 앞 문장의 일은 제 때를 지킨다 — 일이 일어난 자리를 꾸민 때는 그 일의 때다. 점수(「20대 3」)는 나이가 아니다.
    @Test func whatStandsAroundTheDeed() {
        #expect(reading("어제 열린 대회에서 우승했다. 형은 전역하고 두 달 뒤에 취직했다. 2080년에는 학생이었다") == "2096-10-09..2096-10-09 exact relative none")
        #expect(reading("2080년에 산 차를 팔았다. 판 지 엿새 됐다") == "ask:noExpression")
        let born = SpokenReading.Context(birth: day("2055-06-01"))
        #expect(told("고3 때 축구 경기에서 20대 3으로 이겼다. 이틀 뒤에 다시 뛰었다", context: born) == "2073-03-01..2074-02-28 year grade none")
        #expect(told("20대 100곳에 지원했다", context: born).contains(" period "))
        #expect(told("20대에 이사했다. 두 달 뒤에 취직했다", context: born) == "2074-03-01..2085-02-28 period relative soft")
    }
}
