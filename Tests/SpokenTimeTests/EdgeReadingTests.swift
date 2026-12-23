import Foundation
import Testing
@testable import SpokenTime

// 말의 가장자리 — 띄어쓰기 · 붙여 씀 · 어림수 뒤의 다른 낱말 · 이어 센 차례 · 오늘 뒤 판정 · 끝 날 · 남의 것 · 군 복무 · 꾸밈 마디. 기준 날 2040-10-10(글) · 2096-10-10(앞 사건에서 센 때) · 날은 합성 값.

private func anchored(_ rows: [(String, String)]) -> SpokenReading.Context {
    .init(birth: nil, anchors: rows.map { .init(key: $0.0, start: day($0.1)) })
}

private let bornAndMarried = SpokenReading.Context(birth: day("2060-03-02"), anchors: [
    .init(key: "wedding", start: day("2095-01-31")), .init(key: "move", start: day("2094-03-05")), .init(key: "first-job", start: day("2093-04-01")),
])

@Suite struct EdgeReadingTests {
    /// 띄어 쓴 「반 년」 · 붙여 쓴 「전떠났」은 때다.
    @Test(arguments: [
        ("반 년 전", "2040-04-01..2040-04-30 month relative none"),
        ("한 반 년 전에 왔다", "2040-04-01..2040-04-30 month relative none"),
        ("반 년 뒤에 갔다", "2041-04-01..2041-04-30 month relative none"),
        ("사흘전떠났어", "2040-10-07..2040-10-07 exact relative none"),
        ("사흘 전떠났어", "2040-10-07..2040-10-07 exact relative none"),
        ("일주일전만났던 사람", "2040-10-03..2040-10-03 exact relative none"),
        ("온천이 십 년 전에 문을 닫았다", "2030-01-01..2030-12-31 year relative none"),
        ("인천이 십 년 전에는 조용했다", "2030-01-01..2030-12-31 year relative none"),
        ("두세 해 전 3월 말", "2037-03-21..2038-03-31 period relative soft"),
        ("두세 해 전 3월 초", "2037-03-01..2038-03-10 period relative soft"),
    ])
    func spacedAndGlued(_ s: String, _ expect: String) { #expect(said(s) == expect, "\(s)") }

    /// 어림수 · 「반」 뒤의 다른 낱말(「전시 · 전화 · 후배 · 뒤풀이」)과 띄어 쓴 큰 겹수(「백이 십 년」)는 때가 아니다.
    @Test(arguments: [
        "두어 달 전시회를 열었다", "서너 달 전화를 받았다", "여남은 날 전시", "두 달 반 전시를 준비했다", "석 달 반 전화를 받았다",
        "두어 달 후배가 왔다", "서너 달 뒤풀이를 했다", "세 달 뒤풀이를 했다", "백이 십 년 전", "백 이 십 년 전", "삼백 이 십 년 전", "이백이 십 년 전",
    ])
    func otherWords(_ s: String) {
        #expect(said(s) == "ask:noExpression", "\(s)")
        #expect(SpokenReading.day(s, now: day("2040-10-10"), zone: zone) == nil, "\(s)")
    }

    /// 어림수 거리가 두 해에 닿으면 이른 해부터 늦은 해까지다.
    @Test(arguments: [
        ("두세 해 전 3월 5일", "2037-03-05..2038-03-05 period relative soft"),
        ("두어 해 전 3월", "2037-03-01..2038-03-31 period relative soft"),
    ])
    func approximateYearsWithAMonth(_ s: String, _ expect: String) { #expect(said(s) == expect, "\(s)") }

    /// 「…의」가 가리키는 남의 학년 · 나이는 내 것이 아니다.
    @Test(arguments: ["그의 초등학교 때", "그 사람의 30살 때 사진", "옆집의 초등학교 3학년 때", "모두의 중학교 때", "김 씨의 고등학교 때", "남의 스무 살 때",
                      "아들이 세 살 때와 다섯 살 때", "딸이 중학교 때와 고등학교 때", "형은 고3 때였고 스무 살 때 떠났다"])
    func ownedByOthers(_ s: String) { #expect(said(s, "full", now: later) == "ask:noExpression", "\(s)") }

    /// 나 · 때 · 곳 · 것을 가리키는 말 뒤의 「의」는 임자가 아니고, 새 문장 · 「나」 뒤의 나이 · 학년은 내 것이다.
    @Test(arguments: ["나의 중학교 때", "그 시절의 중학교 때", "내 인생의 서른 살", "추억의 학창 시절", "시골의 초등학교 때", "강남의 초등학교 때",
                      "형이 고3 때였다. 나는 스무 살 때 떠났다", "아들이 세 살 때 나는 다섯 살 때처럼 놀았다"])
    func ownedByMe(_ s: String) { #expect(said(s, "full", now: later).hasSuffix("soft"), "\(s) → \(said(s, "full", now: later))") }

    /// 군 복무 「뒤 · 직후 · 끝나고 · 다녀온」은 전역 날에서, 「때 · 간 뒤」는 입대 날에서다.
    @Test(arguments: [
        ("군대 뒤", "2092-06-01..2093-05-31 circa lifeEvent soft"),
        ("군대 다녀온 뒤", "2092-06-01..2093-05-31 circa lifeEvent soft"),
        ("군대 끝나고 갔다", "2092-06-01..2093-05-31 circa lifeEvent soft"),
        ("군대 직후", "2092-06-01..2092-08-31 circa lifeEvent soft"),
        ("군대 간 뒤", "2090-04-01..2091-03-31 circa lifeEvent soft"),
        ("군대 때", "2090-04-01..2092-06-01 period lifeEvent soft"),
    ])
    func militaryService(_ s: String, _ expect: String) {
        let c = anchored([("military-enlist", "2090-04-01"), ("military-discharge", "2092-06-01")])
        #expect(told(s, context: c) == expect, "\(s)")
    }

    /// 되풀이를 꾸밈에 쓴 마디의 때는 다른 문장의 되풀이가 있어도 문장 때가 아니다.
    @Test func modifierClauseStaysHidden() {
        let two = "2090년 5월에 아침마다 달리던 사람이 있었다. 나는 아침마다 쉰다."
        #expect(said(two, now: later) == "recurring")
        #expect(said(two + " 지난달에 갔다.", now: later) == "2090-09-01..2090-09-30 month relative none")
        #expect(said("아침마다 달리던 친구가 있다. 나는 매일 수영한다.", now: later) == "recurring")
    }

    /// 앞 사건에서 센 때가 든 문장 — 꾸미는 때(자원 `adnominal` 의 말 + 이름씨)는 그 이름씨의 때라, 때와 꾸밈을 뺀 문장과 답이 같다.
    @Test(arguments: [
        ("산", "집으로 이사하고 세 달 뒤에 팔았다"), ("준", "집으로 이사하고 세 달 뒤에 팔았다"), ("만난", "친구와 결혼하고 세 달 뒤에 이사했다"),
        ("빌린", "돈으로 결혼하고 세 달 뒤에 갚았다"), ("만든", "회사에 입사하고 세 달 뒤에 옮겼다"), ("보낸", "편지를 받고 결혼하고 세 달 뒤에 이사했다"),
        ("남긴", "돈으로 이사하고 세 달 뒤에 팔았다"), ("버린", "집으로 이사하고 세 달 뒤에 팔았다"), ("잃어버린", "친구를 만나고 결혼하고 세 달 뒤에 이사했다"),
        ("잊어버린", "약속을 지키고 결혼하고 세 달 뒤에 이사했다"), ("내버린", "차를 고치고 결혼하고 세 달 뒤에 이사했다"), ("시킨", "일을 끝내고 결혼하고 세 달 뒤에 이사했다"),
        ("걸린", "병을 고치고 결혼하고 세 달 뒤에 이사했다"), ("내린", "역에서 만나 결혼하고 세 달 뒤에 이사했다"), ("떠난", "친구와 결혼하고 세 달 뒤에 이사했다"),
        ("생긴", "회사에 입사하고 세 달 뒤에 옮겼다"), ("끝난", "자리에서 만나 결혼하고 세 달 뒤에 이사했다"), ("타던", "차를 팔고 결혼하고 세 달 뒤에 이사했다"),
        ("다니던", "회사에 입사하고 세 달 뒤에 옮겼다"), ("살던", "동네로 이사하고 세 달 뒤에 팔았다"), ("읽던", "책을 덮고 결혼하고 세 달 뒤에 이사했다"),
        ("쓰던", "가구를 버리고 이사하고 세 달 뒤에 팔았다"), ("먹던", "약을 끊고 결혼하고 세 달 뒤에 이사했다"), ("입던", "옷을 버리고 결혼하고 세 달 뒤에 이사했다"),
        ("보던", "집으로 이사하고 세 달 뒤에 팔았다"), ("가던", "가게를 접고 결혼하고 세 달 뒤에 이사했다"), ("오던", "손님과 결혼하고 세 달 뒤에 이사했다"),
        ("놀던", "친구와 결혼하고 세 달 뒤에 이사했다"), ("기르던", "개를 데리고 이사하고 세 달 뒤에 팔았다"), ("키우던", "개를 데리고 이사하고 세 달 뒤에 팔았다"),
        ("짓던", "집으로 이사하고 세 달 뒤에 팔았다"), ("심던", "나무를 옮기고 결혼하고 세 달 뒤에 이사했다"), ("듣던", "수업을 마치고 결혼하고 세 달 뒤에 이사했다"),
        ("부르던", "노래를 틀고 결혼하고 세 달 뒤에 이사했다"), ("공부하던", "친구와 결혼하고 세 달 뒤에 이사했다"), ("갔던", "곳으로 이사하고 세 달 뒤에 팔았다"),
        ("왔던", "친구와 결혼하고 세 달 뒤에 이사했다"), ("샀던", "집으로 이사하고 세 달 뒤에 팔았다"), ("봤던", "집으로 이사하고 세 달 뒤에 팔았다"),
        ("났던", "동네로 이사하고 세 달 뒤에 팔았다"), ("탔던", "차를 팔고 결혼하고 세 달 뒤에 이사했다"), ("썼던", "방으로 이사하고 세 달 뒤에 팔았다"),
    ])
    func timeOfANounChangesNothing(_ word: String, _ rest: String) {
        for time in ["작년에", "2086년에", "대학 때", "서른 살에", "2086년 대학 때"] {
            for c in [.empty, bornAndMarried] {
                #expect(told("\(time) \(word) \(rest)", context: c) == told(rest, context: c), "\(time) \(word) \(rest)")
            }
        }
    }

    /// 문장 끝 표지를 붙여 써도 읽는다 — 그 문장의 꾸미는 때만 가린다.
    @Test(arguments: [
        ("좋았다.작년에 산 차를 팔고 결혼하고 세 달 뒤에 이사했다", "좋았다.차를 팔고 결혼하고 세 달 뒤에 이사했다"),
        ("좋았다!작년에 산 집으로 이사하고 세 달 뒤에 팔았다. 그리고 쉬었다", "좋았다!집으로 이사하고 세 달 뒤에 팔았다. 그리고 쉬었다"),
    ])
    func gluedSentences(_ with: String, _ without: String) {
        #expect(told(with, context: bornAndMarried) == told(without, context: bornAndMarried), "\(with)")
    }

    /// 뽑은 때에 자리가 없어도(연대를 이긴 「요즘」) 읽는다.
    @Test func timeWithoutAPlace() {
        #expect(told("요즘 90년대 노래가 생각나서 결혼하고 하루 뒤 여행 갔어", context: bornAndMarried) == "2095-10-10..2096-10-10 period relative soft")
    }

    /// 전역 기록이 없으면 입대 기록의 끝 날에서 센다 — 「다녀오고 · 갔다 오고」도 「다녀와서」와 같은 답.
    @Test(arguments: [
        ("군대 뒤", "2092-06-01..2093-05-31 circa lifeEvent soft"),
        ("전역하고 한 달 뒤 복학했다", "2092-07-01..2092-07-31 month lifeEvent none"),
        ("군대 다녀와서 한 달 뒤 복학했다", "2092-07-01..2092-07-31 month lifeEvent none"),
        ("군대 다녀오고 한 달 뒤 복학했다", "2092-07-01..2092-07-31 month lifeEvent none"),
        ("군대 갔다 오고 한 달 뒤 복학했다", "2092-07-01..2092-07-31 month lifeEvent none"),
    ])
    func dischargeFromTheEnlistment(_ s: String, _ expect: String) {
        let c = SpokenReading.Context(birth: nil, anchors: [.init(key: "military-enlist", start: day("2090-04-01"), end: day("2092-06-01"))])
        #expect(told(s, context: c) == expect, "\(s)")
    }

    /// 센 토막 뒤에 선 꾸미는 때도 같다.
    @Test(arguments: ["작년에", "작년 봄에", "5월 3일에", "3년 전에", "90년대에", "군대에서", "초등학교 3학년 때", "서른 살에", "결혼 전에"])
    func timeAfterTheCountChangesNothing(_ time: String) {
        for c in [.empty, bornAndMarried] {
            #expect(told("결혼하고 세 달 뒤에 \(time) 만난 친구를 봤다", context: c) == told("결혼하고 세 달 뒤에 친구를 봤다", context: c), "\(time)")
        }
    }

    /// 남의 나이 뒤에 선 내 나이를 읽는다.
    @Test func myAgeAfterAnothers() {
        #expect(said("아들이 세 살일 때 저는 서른 살이었습니다", "full", now: later) == "2079-01-01..2080-12-31 period age soft")
        #expect(said("아들이 세 살이었습니다", "full", now: later) == "ask:noExpression")
    }

    /// 이어 센 거리는 말한 차례로 달력에 더한다 · 「안에」의 전날은 「안에」의 거리가 열두 달 이상일 때다.
    @Test func chainOrder() {
        #expect(told("결혼하고 하루 뒤에 임신하고 한 달 뒤에 병원에 갔다", context: anchored([("wedding", "2092-01-30")])) == "2092-02-01..2092-02-29 month lifeEvent none")
        #expect(told("결혼하고 11개월 뒤에 임신하고 한 달 안에 병원에 갔다", context: anchored([("wedding", "2094-05-20")])) == "2095-04-20..2095-05-20 circa lifeEvent soft")
    }

    /// 오늘 뒤인지는 센 날로 가린다 · 같은 키의 사건이 둘이어도 지난 것이 하나뿐이면 그것이다.
    @Test func countedDayAfterToday() {
        #expect(told("결혼하고 한 달 뒤에 이사했다", context: anchored([("wedding", "2096-09-20")])) == "ask:conflict:wedding")
        #expect(told("결혼하고 세 달 뒤에 이사했다", context: anchored([("wedding", "2096-05-01"), ("wedding", "2096-09-20")])) == "2096-08-01..2096-08-31 month lifeEvent none")
    }

    /// 「태어나서 · 낳아서 · 올렸다가」도 앞 사건이고 「재미있게」는 지난 풀이말이 아니며 정정 뒤의 센 때도 읽는다.
    @Test(arguments: [
        ("아이가 태어나서 사흘 뒤에 퇴원했다", "childbirth", "2095-02-03..2095-02-03 exact lifeEvent none"),
        ("아이를 낳아서 사흘 뒤에 퇴원했다", "childbirth", "2095-02-03..2095-02-03 exact lifeEvent none"),
        ("결혼식을 올렸다가 1년 뒤에 이사했다", "wedding", "2096-01-01..2096-12-31 year lifeEvent none"),
        ("식을 올리고 두 달 뒤에 이사했다", "wedding", "2095-03-01..2095-03-31 month lifeEvent none"),
        ("신혼 1년 뒤에 이사했다", "wedding", "2096-01-01..2096-12-31 year lifeEvent none"),
        ("결혼하고 한 달 뒤에 재미있게 놀고 두 달 뒤에 출산했다", "wedding", "2095-04-01..2095-04-30 month lifeEvent none"),
        ("어제, 아니 결혼하고 사흘 뒤", "wedding", "2095-02-03..2095-02-03 exact lifeEvent none"),
    ])
    func countedFromVerbForms(_ s: String, _ key: String, _ expect: String) {
        #expect(told(s, context: anchored([(key, "2095-01-31")])) == expect, "\(s)")
    }

    /// 자모로 풀린 글(NFD)도 음절 꼴과 같은 답이다 — 읽는 손 다섯 모두.
    @Test(arguments: ["3년 전에 만났다", "결혼하고 세 달 뒤에 이사했다", "지난주 화요일", "고등학교 2학년 때", "내년 5월 3일부터 6일까지", "3박 4일 동안"])
    func decomposedTextReadsTheSame(_ sentence: String) {
        let now = day("2096-10-10"), apart = sentence.decomposedStringWithCanonicalMapping
        let five = { (s: String) -> [String] in
            let start = SpokenReading.day(s, now: now, zone: zone)
            return [told(s, context: anchored([("wedding", "2081-10-10")])), "\(String(describing: start))",
                    "\(String(describing: SpokenReading.end(s, start: start, now: now, zone: zone)))",
                    "\(String(describing: SpokenReading.ending(s, start: start, now: now, zone: zone)))", "\(SpokenReading.hasSpanSignal(s))"]
        }
        #expect(apart.unicodeScalars.count > sentence.unicodeScalars.count)
        #expect(five(apart) == five(sentence), "\(sentence)")
    }

    /// 「A부터 B까지」의 B 가 앞 사건에서 센 때면 `end` 도 그 때를 낸다 — 사건의 날을 모르면 시작만으로 정하지 않고 묻는다.
    @Test func rangeEndingInACountedTime() {
        let now = day("2096-10-10")
        let unknown = "2080년부터 결혼하고 세 달 뒤까지", dated = "2080년부터 2094년 5월 3일에 결혼하고 세 달 뒤까지"
        #expect(told(unknown, context: .empty) == "ask:needsAnchor:wedding")
        let start = SpokenReading.day(unknown, now: now, zone: zone)
        #expect(SpokenReading.end(unknown, start: start, now: now, zone: zone) == nil)
        #expect(SpokenReading.ending(unknown, start: start, now: now, zone: zone) == nil)
        #expect(SpokenReading.end(dated, start: start, now: now, zone: zone)?.text == "2094-08-01")
        let ending = SpokenReading.ending(dated, start: start, now: now, zone: zone)
        #expect(ending?.day.text == "2094-08-01" && ending?.basis == .said)
        let broken = SpokenReading.Day(date: now, year: 2080, month: 13, day: 1, precision: .exact)
        #expect(SpokenReading.end(dated, start: broken, now: now, zone: zone) == nil)
    }

    /// 센 끝의 말 고침 · B 의 다른 날 · 시작보다 앞선 첫 날은 말한 끝 그대로의 손이 읽는다.
    @Test(arguments: [
        ("2080년부터 결혼하고 세 달 뒤, 아니 2095년까지", "2095-01-01"),
        ("2080년부터 2094년 5월 3일에 결혼하고 세 달 뒤, 아니 2095년까지 살았다", "2095-01-01"),
        ("2050년 1월 1일부터 2050년 7월 1일에 결혼하고 하루 뒤, 아니 2050년 8월 3일까지", "2050-08-03"),
        ("2030년부터 결혼하고 세 달 뒤인 2035년 5월 6일까지 살았다", "2035-05-06"),
        ("2094년 8월 15일부터 2094년 5월 3일에 결혼하고 세 달 뒤까지", "2094-08-01"),
    ])
    func countedEndAsTheDayReader(_ s: String, _ expect: String) {
        let now = day("2096-10-10")
        let start = SpokenReading.day(s, now: now, zone: zone)
        #expect(SpokenReading.end(s, start: start, now: now, zone: zone)?.text == expect, "\(s)")
        #expect(SpokenReading.ending(s, start: start, now: now, zone: zone)?.day.text == expect, "\(s)")
    }
}
