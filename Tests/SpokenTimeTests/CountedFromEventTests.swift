import Foundation
import Testing
@testable import SpokenTime

// 앞 사건에서 센 때 — 앞 사건의 날(맥락) · 말한 때에서 달력으로 센다. 기준 날 2040-10-10(수) · 시간대 UTC+9 고정 오프셋 · 날은 합성 값.
// 맥락: none = 없음 · kept = 기준 사건 여덟 키 하나씩(move 는 윤일 · childbirth 는 달의 끝 날) · moves = 이사 두 번 · eve = 해 끝 · 달 끝의 결혼 · 이사 ·
//       late = 셈이 오늘 뒤로 넘는 결혼 · planned = 아직 오지 않은 결혼.
// 기대 글 — 구간 「첫 날..끝 날 정밀도 규칙 soft|none」 · 묻기 「ask:까닭[:키]」 · 후보가 있으면 뒤에 「{첫 날..끝 날,…}」 · 「recurring」.

private let anchorRows: [String: [(String, String, String?)]] = [
    "none": [],
    "kept": [
        ("wedding", "2038-05-20", nil), ("first-job", "2030-03-02", nil), ("military-enlist", "2025-04-15", nil), ("military-discharge", "2026-10-14", nil),
        ("childbirth", "2039-01-31", nil), ("retirement", "2040-07-01", nil), ("move", "2036-02-29", nil), ("university", "2024-03-02", "2028-02-20"),
    ],
    "moves": [("move", "2038-08-01", nil), ("move", "2030-03-10", nil)],
    "eve": [("wedding", "2038-12-30", nil), ("move", "2040-01-31", nil)],
    "late": [("wedding", "2040-09-01", nil)],
    "planned": [("wedding", "2041-05-01", nil)],
]

private func context(_ name: String, in z: TimeZone = zone) -> SpokenReading.Context {
    .init(birth: nil, anchors: anchorRows[name]!.map { .init(key: $0.0, start: day($0.1, in: z), end: $0.2.map { day($0, in: z) }) })
}

private func told(_ sentence: String, _ name: String = "none", direction: SpokenReading.Direction = .past) -> String {
    switch SpokenReading.read(sentence, now: day("2040-10-10"), zone: zone, context: context(name), direction: direction) {
    case .span(let s):
        #expect(s.anchor == s.from, "앵커는 늘 구간 첫 날 — \(sentence)")
        #expect(!s.phrase.unicodeScalars.contains { (0xE000...0xF8FF).contains($0.value) }, "자리표 글자가 새지 않는다 — \(sentence)")
        return "\(text(s.from))..\(text(s.to)) \(s.precision.rawValue) \(s.rule) \(s.soft ? "soft" : "none")"
    case .ask(let a):
        let candidates = a.candidates.isEmpty ? "" : "{" + a.candidates.map { "\(text($0.from))..\(text($0.to))" }.joined(separator: ",") + "}"
        return "ask:\(a.reason.rawValue)" + (a.anchorKey.map { ":" + $0 } ?? "") + candidates
    case .recurring: return "recurring"
    }
}

@Suite struct CountedFromEventTests {
    /// 앞 사건의 날을 안다 — 정밀도는 센 단위(사흘 = 날 · 세 주 = 그 주 · 세 달 = 그 달 · 3년 = 그 해) · 「쯤 · 두세」는 흐림 · 「전」은 거꾸로 · 「안에」는 구간.
    @Test(arguments: [
        ("결혼하고 세 달 뒤에 이사했다", "2038-08-01..2038-08-31 month lifeEvent none"),
        ("결혼하고 사흘 뒤에 떠났다", "2038-05-23..2038-05-23 exact lifeEvent none"),
        ("결혼하고 세 주 뒤에 떠났다", "2038-06-07..2038-06-13 month lifeEvent none"),
        ("결혼 1년 뒤에 아이가 태어났다", "2039-01-01..2039-12-31 year lifeEvent none"),
        ("결혼하기 세 달 전에 이사했다", "2038-02-01..2038-02-28 month lifeEvent none"),
        ("결혼하고 두세 달 뒤에 이사했다", "2038-07-01..2038-08-31 circa lifeEvent soft"),
        ("결혼하고 세 달쯤 뒤에 이사했다", "2038-08-01..2038-08-31 circa lifeEvent soft"),
        ("결혼하고 세 달 안에 이사했다", "2038-05-20..2038-08-20 circa lifeEvent soft"),
        ("결혼하고 세 달 이내에 이사했다", "2038-05-20..2038-08-20 circa lifeEvent soft"),
        ("결혼식 3일 뒤에 여행을 갔다", "2038-05-23..2038-05-23 exact lifeEvent none"),
        ("결혼식 올리고 세 달 뒤에 이사했다", "2038-08-01..2038-08-31 month lifeEvent none"),
        ("결혼한 지 세 달 만에 이사했다", "2038-08-01..2038-08-31 month lifeEvent none"),
        ("결혼하고 1년 6개월 뒤에 이사했다", "2039-11-01..2039-11-30 month lifeEvent none"),
        ("결혼하고 1년 반 뒤에 이사했다", "2039-11-01..2039-11-30 month lifeEvent none"),
        ("결혼하고 반년 뒤에 이사했다", "2038-11-01..2038-11-30 month lifeEvent none"),
        ("결혼하고 열두 달 뒤에 이사했다", "2039-05-01..2039-05-31 month lifeEvent none"),
        ("입사 3개월 후에 승진했다", "2030-06-01..2030-06-30 month lifeEvent none"),
        ("취업하고 1년 반 뒤에 옮겼다", "2031-09-01..2031-09-30 month lifeEvent none"),
        ("첫 출근하고 일주일 뒤에 회식을 했다", "2030-03-04..2030-03-10 month lifeEvent none"),
        ("첫 직장에 입사하고 두 달 뒤에 이사했다", "2030-05-01..2030-05-31 month lifeEvent none"),
        ("입대하고 100일 뒤에 휴가를 나왔다", "2025-07-24..2025-07-24 exact lifeEvent none"),
        ("입영 세 달 뒤에 면회를 갔다", "2025-07-01..2025-07-31 month lifeEvent none"),
        ("군대 가기 세 달 전에 만났다", "2025-01-01..2025-01-31 month lifeEvent none"),
        ("군대 간 지 두 달 후에 편지를 썼다", "2025-06-01..2025-06-30 month lifeEvent none"),
        ("전역하고 두 달 뒤에 취직했다", "2026-12-01..2026-12-31 month lifeEvent none"),
        ("제대한 뒤 한 달 만에 여행을 갔다", "2026-11-01..2026-11-30 month lifeEvent none"),
        ("군대 다녀와서 세 달 뒤에 복학했다", "2027-01-01..2027-01-31 month lifeEvent none"),
        ("군대 갔다 와서 세 달 뒤에 복학했다", "2027-01-01..2027-01-31 month lifeEvent none"),
        ("전역 사흘 전에 짐을 쌌다", "2026-10-11..2026-10-11 exact lifeEvent none"),
        ("아이가 태어나고 한 달 뒤에 이사했다", "2039-02-01..2039-02-28 month lifeEvent none"),
        ("출산 100일 후에 잔치를 했다", "2039-05-11..2039-05-11 exact lifeEvent none"),
        ("아이를 낳은 지 100일 뒤에 잔치를 했다", "2039-05-11..2039-05-11 exact lifeEvent none"),
        ("퇴직하고 두 주 뒤에 여행을 갔다", "2040-07-09..2040-07-15 month lifeEvent none"),
        ("정년 6개월 전에 여행을 갔다", "2040-01-01..2040-01-31 month lifeEvent none"),
        ("이사하고 나서 사흘 뒤에 책장을 샀다", "2036-03-03..2036-03-03 exact lifeEvent none"),
        ("이사 가기 사흘 전에 아팠다", "2036-02-26..2036-02-26 exact lifeEvent none"),
        ("이사 간 지 두 달 후에 고양이를 들였다", "2036-04-01..2036-04-30 month lifeEvent none"),
        ("이사하고 1년 뒤에 고양이를 들였다", "2037-01-01..2037-12-31 year lifeEvent none"),
        ("이사하고 1년 안에 고양이를 들였다", "2036-02-29..2037-02-27 circa lifeEvent soft"),
        ("이사하고 365일 뒤에 고양이를 들였다", "2037-02-28..2037-02-28 exact lifeEvent none"),
        ("대학 입학하고 세 달 뒤에 동아리에 들었다", "2024-06-01..2024-06-30 month lifeEvent none"),
        ("대학교에 들어가고 1년 뒤에 휴학했다", "2025-01-01..2025-12-31 year lifeEvent none"),
        ("대학 졸업하고 1년 뒤에 취직했다", "2029-01-01..2029-12-31 year lifeEvent none"),
        ("결혼 이주 후에 이사했다", "2038-05-31..2038-06-06 month lifeEvent none"),
        ("결혼하고 몇 달 뒤에 이사했다", "2038-05-20..2039-05-19 circa lifeEvent soft"),
    ])
    func fromAKnownDay(_ s: String, _ expect: String) { #expect(told(s, "kept") == expect, "\(s)") }

    /// 해를 넘는 셈 · 달의 끝 날 · 윤일 — 달력으로 센다.
    @Test(arguments: [
        ("결혼하고 사흘 뒤에 떠났다", "2039-01-02..2039-01-02 exact lifeEvent none"),
        ("이사하고 한 달 뒤에 정리했다", "2040-02-01..2040-02-29 month lifeEvent none"),
        ("이사하고 한 달 안에 정리했다", "2040-01-31..2040-02-29 circa lifeEvent soft"),
        ("이사하고 한 달 반 뒤에 정리했다", "2040-03-01..2040-03-31 month lifeEvent none"),
    ])
    func calendarEdges(_ s: String, _ expect: String) { #expect(told(s, "eve") == expect, "\(s)") }

    /// 기준 사건의 날은 읽는 손의 시간대의 날이다.
    @Test func anchorDayFollowsTheZone() {
        let c = SpokenReading.Context(birth: nil, anchors: [.init(key: "wedding", start: day("2038-05-20", hour: 0))])
        for (z, expect) in [(zone, "2038-05-23"), (TimeZone(secondsFromGMT: 0)!, "2038-05-22")] {
            guard case .span(let s) = SpokenReading.read("결혼하고 사흘 뒤에 떠났다", now: day("2040-10-10", in: z), zone: z, context: c) else { Issue.record("구간이 아니다"); continue }
            #expect(text(s.from, in: z) == expect)
        }
    }

    /// 앞 사건의 때만 말했다 — 그 구간을 센 거리만큼 민다(흐림).
    @Test(arguments: [
        ("작년에 결혼하고 세 달 뒤에 이사했다", "2039-04-01..2040-03-31 circa relative soft"),
        ("3월에 결혼하고 세 달 뒤에 이사했다", "2040-06-01..2040-06-30 circa relative soft"),
        ("5월 3일에 결혼하고 사흘 뒤에 떠났다", "2040-05-06..2040-05-06 exact relative soft"),
        ("올해 1월에 이사하기 사흘 전에 아팠다", "2039-12-29..2040-01-28 circa relative soft"),
        ("지난주에 수술하고 3일 뒤에 퇴원했다", "2040-10-04..2040-10-10 circa relative soft"),
        ("2038년에 입사해서 1년 뒤에 옮겼다", "2039-01-01..2039-12-31 circa relative soft"),
        ("재작년 5월에 시험을 보고 이틀 뒤에 발표가 났다", "2038-05-03..2038-06-02 circa relative soft"),
        ("작년에 졸업하고 두 달 후에 취직했다", "2039-03-01..2040-02-29 circa relative soft"),
        ("작년 12월에 사고 나고 한 달 뒤에 퇴원했다", "2040-01-01..2040-01-31 circa relative soft"),
        ("5월 3일 결혼식 3일 뒤에 여행을 갔다", "2040-05-06..2040-05-06 exact relative soft"),
        ("3월 2일에 만나고 나서 일주일 뒤에 헤어졌다", "2040-03-09..2040-03-09 exact relative soft"),
        ("5월 3일에 만난 뒤 사흘 뒤에 또 봤다", "2040-05-06..2040-05-06 exact relative soft"),
        ("작년에 우리가 결혼하고 세 달 뒤에 이사했다", "2039-04-01..2040-03-31 circa relative soft"),
        ("작년에 지연이랑 결혼하고 세 달 뒤에 이사했다", "2039-04-01..2040-03-31 circa relative soft"),
        ("작년 5월에 첫 직장에 입사하고 두 달 뒤에 이사했다", "2039-07-01..2039-07-31 circa relative soft"),
        // 말한 때가 앞 사건에 맞닿지 않으면 그 사건의 때가 아니다
        ("작년에 만난 친구와 결혼하고 세 달 뒤에 이사했다", "2039-01-01..2039-12-31 year relative none"),
        ("작년에 산 집으로 이사하고 세 달 뒤에 팔았다", "2039-01-01..2039-12-31 year relative none"),
        ("결혼하고 세 달 뒤에 작년에 만난 친구를 봤다", "2039-01-01..2039-12-31 year relative none"),
        ("결혼하고 세 달 뒤인 5월 6일에 떠났다", "2040-05-06..2040-05-06 exact absolute none"),
    ])
    func fromASaidTime(_ s: String, _ expect: String) { #expect(told(s) == expect, "\(s)") }

    /// 맥락에도 있고 그 날이 말한 때 안이면 그 날에서 — 밖이면 다른 사건으로 보고 말한 때를 민다(해 없는 달은 해를 따지지 않는다).
    @Test(arguments: [
        ("2038년에 결혼하고 세 달 뒤에 이사했다", "2038-08-01..2038-08-31 month lifeEvent none"),
        ("2030년에 결혼하고 세 달 뒤에 이사했다", "2030-04-01..2031-03-31 circa relative soft"),
        ("5월에 결혼하고 세 달 뒤에 이사했다", "2038-08-01..2038-08-31 month lifeEvent none"),
        ("2030년에 만난 친구와 결혼하고 세 달 뒤에 이사했다", "2038-08-01..2038-08-31 month lifeEvent none"),
        ("친구가 결혼하고 세 달 뒤에 이사했다", "ask:noExpression"),
        ("친구 결혼식에 다녀와서 세 달 뒤에 이사했다", "ask:noExpression"),
        ("재취업하고 세 달 뒤에 이사했다", "ask:noExpression"),
    ])
    func saidTimeAgainstTheKnownDay(_ s: String, _ expect: String) { #expect(told(s, "kept") == expect, "\(s)") }

    /// 같은 키가 둘 이상 — 말한 때로 하나가 가려지면 그것 · 아니면 저마다 센 구간을 후보로 묻는다.
    @Test(arguments: [
        ("이사하고 세 달 뒤에 정리했다", "ask:conflict:move{2030-06-01..2030-06-30,2038-11-01..2038-11-30}"),
        ("이사 사흘 전에 아팠다", "ask:conflict:move{2030-03-07..2030-03-07,2038-07-29..2038-07-29}"),
        ("2030년에 이사하고 세 달 뒤에 정리했다", "2030-06-01..2030-06-30 month lifeEvent none"),
        ("2035년에 이사하고 세 달 뒤에 정리했다", "2035-04-01..2036-03-31 circa relative soft"),
    ])
    func twoAnchorsOfOneKey(_ s: String, _ expect: String) { #expect(told(s, "moves") == expect, "\(s)") }

    /// 지나간 일을 말하는데 센 날이 오늘 뒤면 날을 짓지 않고 묻는다 — 앞일이면 그대로.
    @Test func countedPastToday() {
        #expect(told("결혼하고 세 달 뒤에 이사했다", "late") == "ask:conflict:wedding")
        #expect(told("결혼하고 사흘 뒤에 이사했다", "late") == "2040-09-04..2040-09-04 exact lifeEvent none")
        #expect(told("결혼하고 세 달 뒤에 이사했다", "planned") == "ask:conflict:wedding")
        #expect(told("결혼하고 세 달 뒤에 이사한다", "planned", direction: .future) == "2041-08-01..2041-08-31 month lifeEvent none")
        #expect(told("결혼하기 세 달 전에 이사한다", "planned", direction: .future) == "2041-02-01..2041-02-28 month lifeEvent none")
        #expect(told("결혼하고 3년 뒤에 이사했다", "kept") == "ask:conflict:wedding")
        #expect(told("아이를 낳고 3년 뒤에 이사했다", "kept") == "ask:conflict:childbirth")
        #expect(told("은퇴한 지 1년 후에 가게를 열었다", "kept") == "ask:conflict:retirement")
        #expect(told("어제 퇴원하고 3일 뒤에 다시 갔다") == "ask:conflict")
        #expect(told("작년에 결혼하고 3년 뒤에 이사했다") == "ask:conflict:wedding")
        #expect(told("10월 1일에 입대해서 100일 뒤에 휴가를 나왔다") == "ask:conflict:military-enlist")
        #expect(told("10월 1일에 입대해서 100일 뒤에 휴가를 나온다", direction: .future) == "2042-01-09..2042-01-09 exact relative soft")
        #expect(told("다음 달에 결혼하고 세 달 뒤에 이사해요") == "2041-02-01..2041-02-28 circa relative soft")
    }

    /// 앞 사건의 날을 모르면 그 키를 묻는다 — 키가 없는 사건은 날을 내지 않는다(기준 시각에서 세지 않는다).
    @Test(arguments: [
        ("결혼하고 세 달 뒤에 이사했다", "ask:needsAnchor:wedding"),
        ("결혼하고 3년 뒤에 이사했다", "ask:needsAnchor:wedding"),
        ("결혼 1년 뒤에 아이가 태어났다", "ask:needsAnchor:wedding"),
        ("결혼하기 세 달 전에 이사했다", "ask:needsAnchor:wedding"),
        ("입사 3개월 후에 승진했다", "ask:needsAnchor:first-job"),
        ("입영 세 달 뒤에 면회를 갔다", "ask:needsAnchor:military-enlist"),
        ("전역 사흘 전에 짐을 쌌다", "ask:needsAnchor:military-discharge"),
        ("군대 다녀와서 세 달 뒤에 복학했다", "ask:needsAnchor:military-discharge"),
        ("아이를 낳고 3년 뒤에 이사했다", "ask:needsAnchor:childbirth"),
        ("정년 6개월 전에 여행을 갔다", "ask:needsAnchor:retirement"),
        ("이사 간 지 두 달 후에 고양이를 들였다", "ask:needsAnchor:move"),
        ("대학 입학하고 세 달 뒤에 동아리에 들었다", "ask:needsAnchor:university"),
        ("결혼 이주 후에 이사했다", "ask:needsAnchor:wedding"),
        ("시험 보고 사흘 뒤에 발표가 났다", "ask:noExpression"),
        ("사고 나고 한 달 뒤에 퇴원했다", "ask:noExpression"),
        ("졸업하고 나서 1년 후에 취업했다", "ask:noExpression"),
    ])
    func unknownDayAsks(_ s: String, _ expect: String) {
        #expect(told(s) == expect, "\(s)")
        #expect(SpokenReading.day(s, now: day("2040-10-10"), zone: zone) == nil, "\(s)")
    }

    /// 「일주 · 이주」 바로 앞에 이름씨나 「…로」가 토씨 없이 맞닿으면 때가 아니다.
    @Test(arguments: [
        "섬 일주 후에 푹 잤다", "자전거 일주 뒤에 살이 빠졌다", "동해안 일주 전에 차를 고쳤다", "제주로 이주 후에 감귤 농사를 시작했다",
        "제주 일주 후에 푹 잤다", "제주도 일주 후에 푹 잤다", "섬일주 후에 푹 잤다", "여행 일주 뒤에 짐을 풀었다", "서울 이주 후에 취직했다",
        "세계 일주 후에 쉬었다", "전국 일주 뒤에 쉬었다", "일본 일주 후에 쉬었다", "바다 일주 후에 쉬었다", "공연 일주 전에 연습했다",
    ])
    func tourAndMigrationAreNotWeeks(_ s: String) { #expect(told(s) == "ask:noExpression", "\(s)") }

    /// 그대로 때인 「일주 · 이주」.
    @Test(arguments: [
        ("지난 일주 전에 만났다", "2040-10-03..2040-10-03 exact relative none"),
        ("시험 일주 전에 감기에 걸렸다", "2040-10-03..2040-10-03 exact relative none"),
        ("딱 일주 뒤에 연락했다", "2040-10-17..2040-10-17 exact relative none"),
        ("일주 전에 다녀왔다", "2040-10-03..2040-10-03 exact relative none"),
        ("엄마랑 일주 전에 다녀왔다", "2040-10-03..2040-10-03 exact relative none"),
        ("제주에서 일주 전에 왔다", "2040-10-03..2040-10-03 exact relative none"),
        ("나도 일주 전에 봤다", "2040-10-03..2040-10-03 exact relative none"),
        ("공연은 일주 전에 끝났다", "2040-10-03..2040-10-03 exact relative none"),
        ("다녀왔다. 일주 전에", "2040-10-03..2040-10-03 exact relative none"),
        ("앞으로 이주 안에 끝낸다", "ask:noExpression"),
        // 어찌씨는 이름씨가 아니다.
        ("사실 일주 전에 다쳤어", "2040-10-03..2040-10-03 exact relative none"),
        ("정말 일주 전에 다쳤어", "2040-10-03..2040-10-03 exact relative none"),
        ("진짜 일주 전에 다쳤어", "2040-10-03..2040-10-03 exact relative none"),
        ("원래 일주 전에 끝냈어야 했다", "2040-10-03..2040-10-03 exact relative none"),
        ("갑자기 일주 전에 연락이 왔다", "2040-10-03..2040-10-03 exact relative none"),
        ("우연히 일주 전에 마주쳤다", "2040-10-03..2040-10-03 exact relative none"),
        ("무려 일주 전에 주문했다", "2040-10-03..2040-10-03 exact relative none"),
        ("아까 말한 건데 일주 전에 다쳤어", "2040-10-03..2040-10-03 exact relative none"),
    ])
    func weeksStayWeeks(_ s: String, _ expect: String) { #expect(told(s) == expect, "\(s)") }
}
