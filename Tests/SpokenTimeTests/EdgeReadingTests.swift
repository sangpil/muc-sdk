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
    ])
    func spacedAndGlued(_ s: String, _ expect: String) { #expect(said(s) == expect, "\(s)") }

    /// 어림수 · 「반」 뒤의 다른 낱말(「전시 · 전화 · 후배 · 뒤풀이」)과 띄어 쓴 큰 겹수(「백이 십 년」)는 때가 아니다.
    @Test(arguments: [
        "두어 달 전시회를 열었다", "서너 달 전화를 받았다", "여남은 날 전시", "두 달 반 전시를 준비했다", "석 달 반 전화를 받았다",
        "두어 달 후배가 왔다", "서너 달 뒤풀이를 했다", "세 달 뒤풀이를 했다", "백이 십 년 전", "백 이 십 년 전", "삼백 이 십 년 전",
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
    @Test(arguments: ["그의 초등학교 때", "그 사람의 30살 때 사진", "옆집의 초등학교 3학년 때", "모두의 중학교 때"])
    func ownedByOthers(_ s: String) { #expect(said(s, "full", now: later) == "ask:noExpression", "\(s)") }

    /// 나 · 때를 가리키는 말 뒤의 「의」는 임자가 아니다.
    @Test(arguments: ["나의 중학교 때", "그 시절의 중학교 때", "내 인생의 서른 살"])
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
        #expect(said(two, now: later) == "ask:noExpression")
        #expect(said(two + " 지난달에 갔다.", now: later) == "2090-09-01..2090-09-30 month relative none")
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
    }
}
