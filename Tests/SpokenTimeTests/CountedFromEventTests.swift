import Foundation
import Testing
@testable import SpokenTime

// 앞 사건에서 센 때 — 앞 사건의 날(맥락) · 말한 때에서 달력으로 센다. 기준 날 2096-10-10(수) · 시간대 UTC+9 고정 오프셋 · 날은 합성 값.
// 맥락: none = 없음 · kept = 기준 사건 여덟 키 하나씩(move 는 윤일 · childbirth 는 달의 끝 날) · moves = 이사 두 번 · eve = 해 끝 · 달 끝의 결혼 · 이사 ·
//       late = 셈이 오늘 뒤로 넘는 결혼 · planned = 아직 오지 않은 결혼.
// 기대 글 — 구간 「첫 날..끝 날 정밀도 규칙 soft|none」 · 묻기 「ask:까닭[:키]」 · 후보가 있으면 뒤에 「{첫 날..끝 날,…}」 · 「recurring」.

private let anchorRows: [String: [(String, String, String?)]] = [
    "none": [],
    "kept": [
        ("wedding", "2094-05-20", nil), ("first-job", "2086-03-02", nil), ("military-enlist", "2081-04-15", nil), ("military-discharge", "2082-10-14", nil),
        ("childbirth", "2095-01-31", nil), ("retirement", "2096-07-01", nil), ("move", "2092-02-29", nil), ("university", "2080-03-02", "2084-02-20"),
    ],
    "moves": [("move", "2094-08-01", nil), ("move", "2086-03-10", nil)],
    "eve": [("wedding", "2094-12-30", nil), ("move", "2096-01-31", nil)],
    "late": [("wedding", "2096-09-01", nil)],
    "planned": [("wedding", "2097-05-01", nil)],
]

private func context(_ name: String, in z: TimeZone = zone) -> SpokenReading.Context {
    .init(birth: nil, anchors: anchorRows[name]!.map { .init(key: $0.0, start: day($0.1, in: z), end: $0.2.map { day($0, in: z) }) })
}

private func told(_ sentence: String, _ name: String = "none", direction: SpokenReading.Direction = .past) -> String {
    told(sentence, context: context(name), direction: direction)
}

/// 읽음 하나의 기대 글 — 앵커 · 자리표 글자도 함께 본다.
func told(_ sentence: String, context: SpokenReading.Context, direction: SpokenReading.Direction = .past) -> String {
    switch SpokenReading.read(sentence, now: day("2096-10-10"), zone: zone, context: context, direction: direction) {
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
        ("결혼하고 세 달 뒤에 이사했다", "2094-08-01..2094-08-31 month lifeEvent none"),
        ("결혼하고 사흘 뒤에 떠났다", "2094-05-23..2094-05-23 exact lifeEvent none"),
        ("결혼하고 세 주 뒤에 떠났다", "2094-06-07..2094-06-13 month lifeEvent none"),
        ("결혼 1년 뒤에 아이가 태어났다", "2095-01-01..2095-12-31 year lifeEvent none"),
        ("결혼하기 세 달 전에 이사했다", "2094-02-01..2094-02-28 month lifeEvent none"),
        ("결혼하고 두세 달 뒤에 이사했다", "2094-07-01..2094-08-31 circa lifeEvent soft"),
        ("결혼하고 세 달쯤 뒤에 이사했다", "2094-08-01..2094-08-31 circa lifeEvent soft"),
        ("결혼하고 세 달 안에 이사했다", "2094-05-20..2094-08-20 circa lifeEvent soft"),
        ("결혼하고 세 달 이내에 이사했다", "2094-05-20..2094-08-20 circa lifeEvent soft"),
        ("결혼식 3일 뒤에 여행을 갔다", "2094-05-23..2094-05-23 exact lifeEvent none"),
        ("결혼식 올리고 세 달 뒤에 이사했다", "2094-08-01..2094-08-31 month lifeEvent none"),
        ("결혼한 지 세 달 만에 이사했다", "2094-08-01..2094-08-31 month lifeEvent none"),
        ("결혼하고 1년 6개월 뒤에 이사했다", "2095-11-01..2095-11-30 month lifeEvent none"),
        ("결혼하고 1년 반 뒤에 이사했다", "2095-11-01..2095-11-30 month lifeEvent none"),
        ("결혼하고 반년 뒤에 이사했다", "2094-11-01..2094-11-30 month lifeEvent none"),
        ("결혼하고 열두 달 뒤에 이사했다", "2095-05-01..2095-05-31 month lifeEvent none"),
        ("입사 3개월 후에 승진했다", "2086-06-01..2086-06-30 month lifeEvent none"),
        ("취업하고 1년 반 뒤에 옮겼다", "2087-09-01..2087-09-30 month lifeEvent none"),
        ("첫 출근하고 일주일 뒤에 회식을 했다", "2086-03-04..2086-03-10 month lifeEvent none"),
        ("첫 직장에 입사하고 두 달 뒤에 이사했다", "2086-05-01..2086-05-31 month lifeEvent none"),
        ("입대하고 100일 뒤에 휴가를 나왔다", "2081-07-24..2081-07-24 exact lifeEvent none"),
        ("입영 세 달 뒤에 면회를 갔다", "2081-07-01..2081-07-31 month lifeEvent none"),
        ("군대 가기 세 달 전에 만났다", "2081-01-01..2081-01-31 month lifeEvent none"),
        ("군대 간 지 두 달 후에 편지를 썼다", "2081-06-01..2081-06-30 month lifeEvent none"),
        ("전역하고 두 달 뒤에 취직했다", "2082-12-01..2082-12-31 month lifeEvent none"),
        ("제대한 뒤 한 달 만에 여행을 갔다", "2082-11-01..2082-11-30 month lifeEvent none"),
        ("군대 다녀와서 세 달 뒤에 복학했다", "2083-01-01..2083-01-31 month lifeEvent none"),
        ("군대 갔다 와서 세 달 뒤에 복학했다", "2083-01-01..2083-01-31 month lifeEvent none"),
        ("전역 사흘 전에 짐을 쌌다", "2082-10-11..2082-10-11 exact lifeEvent none"),
        ("아이가 태어나고 한 달 뒤에 이사했다", "2095-02-01..2095-02-28 month lifeEvent none"),
        ("출산 100일 후에 잔치를 했다", "2095-05-11..2095-05-11 exact lifeEvent none"),
        ("아이를 낳은 지 100일 뒤에 잔치를 했다", "2095-05-11..2095-05-11 exact lifeEvent none"),
        ("퇴직하고 두 주 뒤에 여행을 갔다", "2096-07-09..2096-07-15 month lifeEvent none"),
        ("정년 6개월 전에 여행을 갔다", "2096-01-01..2096-01-31 month lifeEvent none"),
        ("이사하고 나서 사흘 뒤에 책장을 샀다", "2092-03-03..2092-03-03 exact lifeEvent none"),
        ("이사 가기 사흘 전에 아팠다", "2092-02-26..2092-02-26 exact lifeEvent none"),
        ("이사 간 지 두 달 후에 고양이를 들였다", "2092-04-01..2092-04-30 month lifeEvent none"),
        ("이사하고 1년 뒤에 고양이를 들였다", "2093-01-01..2093-12-31 year lifeEvent none"),
        ("이사하고 1년 안에 고양이를 들였다", "2092-02-29..2093-02-27 circa lifeEvent soft"),
        ("이사하고 365일 뒤에 고양이를 들였다", "2093-02-28..2093-02-28 exact lifeEvent none"),
        ("대학 입학하고 세 달 뒤에 동아리에 들었다", "2080-06-01..2080-06-30 month lifeEvent none"),
        ("대학교에 들어가고 1년 뒤에 휴학했다", "2081-01-01..2081-12-31 year lifeEvent none"),
        ("대학 졸업하고 1년 뒤에 취직했다", "2085-01-01..2085-12-31 year lifeEvent none"),
        ("결혼 이주 후에 이사했다", "2094-05-31..2094-06-06 month lifeEvent none"),
        ("결혼하고 몇 달 뒤에 이사했다", "2094-05-20..2095-05-19 circa lifeEvent soft"),
        ("결혼하고 1년 하고 두 달 뒤에 이사했다", "2095-07-01..2095-07-31 month lifeEvent none"),
        ("결혼하고 두 달 사흘 뒤에 이사했다", "2094-07-23..2094-07-23 exact lifeEvent none"),
        ("결혼하고 열두 날 뒤에 떠났다", "2094-06-01..2094-06-01 exact lifeEvent none"),
        ("결혼하고 스무 날 뒤에 떠났다", "2094-06-09..2094-06-09 exact lifeEvent none"),
    ])
    func fromAKnownDay(_ s: String, _ expect: String) { #expect(told(s, "kept") == expect, "\(s)") }

    /// 해를 넘는 셈 · 달의 끝 날 · 윤일 — 달력으로 센다.
    @Test(arguments: [
        ("결혼하고 사흘 뒤에 떠났다", "2095-01-02..2095-01-02 exact lifeEvent none"),
        ("이사하고 한 달 뒤에 정리했다", "2096-02-01..2096-02-29 month lifeEvent none"),
        ("이사하고 한 달 안에 정리했다", "2096-01-31..2096-02-29 circa lifeEvent soft"),
        ("이사하고 한 달 반 뒤에 정리했다", "2096-03-01..2096-03-31 month lifeEvent none"),
    ])
    func calendarEdges(_ s: String, _ expect: String) { #expect(told(s, "eve") == expect, "\(s)") }

    /// 기준 사건의 날은 읽는 손의 시간대의 날이다.
    @Test func anchorDayFollowsTheZone() {
        let c = SpokenReading.Context(birth: nil, anchors: [.init(key: "wedding", start: day("2094-05-20", hour: 0))])
        for (z, expect) in [(zone, "2094-05-23"), (TimeZone(secondsFromGMT: 0)!, "2094-05-22")] {
            guard case .span(let s) = SpokenReading.read("결혼하고 사흘 뒤에 떠났다", now: day("2096-10-10", in: z), zone: z, context: c) else { Issue.record("구간이 아니다"); continue }
            #expect(text(s.from, in: z) == expect)
        }
    }

    /// 앞 사건의 때만 말했다 — 그 구간을 센 거리만큼 민다(흐림).
    @Test(arguments: [
        ("지난주에 수술하고 3일 뒤에 퇴원했다", "2096-10-04..2096-10-10 circa relative soft"),
        ("2094년에 입사해서 1년 뒤에 옮겼다", "2095-01-01..2095-12-31 circa relative soft"),
        ("재작년 5월에 시험을 보고 이틀 뒤에 발표가 났다", "2094-05-03..2094-06-02 circa relative soft"),
        ("작년에 졸업하고 두 달 후에 취직했다", "2095-03-01..2096-02-29 circa relative soft"),
        ("작년 12월에 사고 나고 한 달 뒤에 퇴원했다", "2096-01-01..2096-01-31 circa relative soft"),
        ("5월 3일 결혼식 3일 뒤에 여행을 갔다", "2096-05-06..2096-05-06 exact relative soft"),
        ("3월 2일에 만나고 나서 일주일 뒤에 헤어졌다", "2096-03-05..2096-03-11 circa relative soft"),
        ("5월 3일에 만난 뒤 사흘 뒤에 또 봤다", "2096-05-06..2096-05-06 exact relative soft"),
        ("작년에 우리가 결혼하고 세 달 뒤에 이사했다", "2095-04-01..2096-03-31 circa relative soft"),
        ("작년에 지연이랑 결혼하고 세 달 뒤에 이사했다", "2095-04-01..2096-03-31 circa relative soft"),
        ("작년 5월에 첫 직장에 입사하고 두 달 뒤에 이사했다", "2095-07-01..2095-07-31 circa relative soft"),
        // 말한 때가 앞 사건에 맞닿지 않으면 그 사건의 때가 아니다
        // 이름씨를 꾸미는 때는 그 이름씨의 때다 — 사건의 날을 모르면 묻는다
        ("작년에 만난 친구와 결혼하고 세 달 뒤에 이사했다", "ask:needsAnchor:wedding"),
        ("작년에 산 집으로 이사하고 세 달 뒤에 팔았다", "ask:needsAnchor:move"),
        // 목록 밖의 꾸밈 · 매인 말 앞의 꼴은 읽던 대로다
        ("작년에 친한 친구와 결혼하고 세 달 뒤에 이사했다", "2095-01-01..2095-12-31 year relative none"),
        ("작년에 만난 지 얼마 안 돼 결혼하고 세 달 뒤에 이사했다", "2095-01-01..2095-12-31 year relative none"),
    ])
    func fromASaidTime(_ s: String, _ expect: String) { #expect(told(s) == expect, "\(s)") }

    /// 이름씨를 꾸미는 때가 있어도 사건의 날(맥락)을 알면 거기서 센다.
    @Test(arguments: [
        ("작년에 만난 친구와 결혼하고 세 달 뒤에 이사했다", "2094-08-01..2094-08-31 month lifeEvent none"),
        ("2086년에 만난 친구와 결혼하고 세 달 뒤에 이사했다", "2094-08-01..2094-08-31 month lifeEvent none"),
        ("결혼하고 세 달 뒤에 작년에 만난 친구를 봤다", "2094-08-01..2094-08-31 month lifeEvent none"),
        ("작년에 타던 차를 팔고 결혼하고 세 달 뒤에 이사했다", "2094-08-01..2094-08-31 month lifeEvent none"),
    ])
    func timesOfANounStayOut(_ s: String, _ expect: String) { #expect(told(s, "kept") == expect, "\(s)") }

    /// 맥락에도 있고 그 날이 말한 때 안이면 그 날에서 — 밖이면 다른 사건으로 보고 말한 때를 민다(해 없는 달은 해를 따지지 않는다).
    @Test(arguments: [
        ("2094년에 결혼하고 세 달 뒤에 이사했다", "2094-08-01..2094-08-31 month lifeEvent none"),
        ("2086년에 결혼하고 세 달 뒤에 이사했다", "2086-04-01..2087-03-31 circa relative soft"),
        ("5월에 결혼하고 세 달 뒤에 이사했다", "2094-08-01..2094-08-31 month lifeEvent none"),
        ("2086년에 만난 친구와 결혼하고 세 달 뒤에 이사했다", "2094-08-01..2094-08-31 month lifeEvent none"),
        ("친구가 결혼하고 세 달 뒤에 이사했다", "ask:noExpression"),
        ("친구 결혼식에 다녀와서 세 달 뒤에 이사했다", "ask:noExpression"),
        ("재취업하고 세 달 뒤에 이사했다", "ask:noExpression"),
    ])
    func saidTimeAgainstTheKnownDay(_ s: String, _ expect: String) { #expect(told(s, "kept") == expect, "\(s)") }

    /// 말한 때가 센 단위보다 좁으면 구간은 센 단위를 따른다 — 옮겨 간 달에 그날이 없어도 구간이 뒤집히지 않는다.
    @Test(arguments: [
        ("5월 30일에 결혼하고 한 달 뒤에 이사했다", "2096-06-01..2096-06-30 circa relative soft"),
        ("3월 30일에 이사하기 한 달 전에 아팠다", "2096-02-01..2096-02-29 circa relative soft"),
        ("5월 3일에 결혼하고 세 달 뒤에 이사했다", "2096-08-01..2096-08-31 circa relative soft"),
        // 해를 채운 때(「12월에」)에서 센 날이 오늘 뒤면 묻는다
        ("12월에 결혼하고 세 달 뒤에 이사했다", "ask:conflict:wedding"),
    ])
    func shiftedFromANarrowTime(_ s: String, _ expect: String) { #expect(told(s) == expect, "\(s)") }

    /// 이어 센 때 — 「A 하고 N 뒤에 B 하고 M 뒤에」는 A + N + M 이다(두 토막 사이에 풀이말 하나). 정밀도는 가장 굵은 단위 · 흐림은 하나라도 흐리면 흐림.
    @Test(arguments: [
        ("kept", "결혼하고 한 달 뒤에 임신하고 아홉 달 뒤에 출산했다", "2095-03-01..2095-03-31 month lifeEvent none"),
        ("kept", "결혼하고 한 달 뒤에 임신하고 아홉 달 뒤에", "2095-03-01..2095-03-31 month lifeEvent none"),
        ("kept", "결혼하고 한 달 뒤에 임신했고 아홉 달 뒤에 출산했다", "2095-03-01..2095-03-31 month lifeEvent none"),
        ("none", "결혼하고 한 달 뒤에 임신하고 아홉 달 뒤에 출산했다", "ask:needsAnchor:wedding"),
        ("none", "2094년 5월에 결혼하고 한 달 뒤에 임신하고 아홉 달 뒤에 출산했다", "2095-03-01..2095-03-31 circa relative soft"),
        ("none", "작년 5월에 결혼하고 한 달 뒤에 임신하고 아홉 달 뒤에 출산했다", "2096-03-01..2096-03-31 circa relative soft"),
        ("kept", "결혼하고 한 달 뒤에 퇴사하고 두 달 뒤에 수술하고 세 달 뒤에 여행을 갔다", "2094-11-01..2094-11-30 month lifeEvent none"),
        ("kept", "결혼하고 3일 뒤에 신혼여행 가고 열흘 뒤에 돌아와서 이틀 뒤에 출근했다", "2094-06-04..2094-06-04 exact lifeEvent none"),
        ("kept", "결혼하고 1년 뒤에 퇴사하고 3일 뒤에 여행을 갔다", "2095-01-01..2095-12-31 year lifeEvent none"),
        ("kept", "결혼하고 두세 달 뒤에 임신하고 아홉 달 뒤에 출산했다", "2095-04-01..2095-05-31 circa lifeEvent soft"),
        ("kept", "결혼하고 한 달쯤 뒤에 임신하고 아홉 달 뒤에 출산했다", "2095-03-01..2095-03-31 circa lifeEvent soft"),
        ("kept", "결혼하고 한 달 뒤에 임신하고 아홉 달 안에 출산했다", "2094-06-20..2095-03-20 circa lifeEvent soft"),
        ("kept", "결혼하기 세 달 전에 퇴사하고 두 달 뒤에 여행을 갔다", "2094-04-01..2094-04-30 month lifeEvent none"),
        ("kept", "입대하고 100일 뒤에 휴가 나오고 100일 뒤에 전역했다", "2081-11-01..2081-11-01 exact lifeEvent none"),
        ("none", "입대하고 100일 뒤에 휴가 나오고 100일 뒤에 전역했다", "ask:needsAnchor:military-enlist"),
        ("kept", "아이가 태어나고 한 달 뒤에 퇴원하고 한 달 뒤에 회식을 했다", "2095-03-01..2095-03-31 month lifeEvent none"),
        ("eve", "결혼하고 이틀 뒤에 귀국하고 하루 뒤에 출근했다", "2095-01-02..2095-01-02 exact lifeEvent none"),
        ("none", "2092년 1월 31일에 결혼하고 한 달 뒤에 퇴사하고 하루 뒤에 떠났다", "2092-03-01..2092-03-31 circa relative soft"),
        // 뒤 토막의 앞 사건에 그 날이 하나 있으면 그것에서 센다 — 앞 토막이 세기 시작한 날보다 이른 기록은 그 사건이 아니다
        ("eve", "결혼하고 한 달 뒤에 이사하고 세 달 뒤에 퇴사했다", "2096-04-01..2096-04-30 month lifeEvent none"),
        ("eve", "2096년 1월에 결혼하고 한 달 뒤에 이사하고 두 달 뒤에 수술했다", "2096-03-01..2096-03-31 month lifeEvent none"),
        ("kept", "결혼하고 한 달 뒤에 이사하고 세 달 뒤에 퇴사했다", "2094-09-01..2094-09-30 month lifeEvent none"),
        ("kept", "결혼하기 세 달 전에 이사하고 한 달 뒤에 퇴사했다", "2094-03-01..2094-03-31 month lifeEvent none"),
        // 풀이말이 둘이면 나란한 두 일 — 앞 토막 그대로
        ("kept", "결혼하고 세 달 뒤에 이사했고, 퇴사하고 한 달 뒤에 여행을 갔다", "2094-08-01..2094-08-31 month lifeEvent none"),
        // 지난 일인데 이어 센 때가 오늘 뒤면 묻는다
        ("late", "결혼하고 한 달 뒤에 임신하고 아홉 달 뒤에 출산했다", "ask:conflict:wedding"),
        ("kept", "동생이 결혼하고 한 달 뒤에 임신하고 아홉 달 뒤에 낳았다", "ask:noExpression"),
        // 「몇」으로 센 앞 토막 뒤는 세지 않는다 — 기준 시각에서 센 날을 내지 않는다
        ("kept", "결혼하고 몇 달 뒤에 임신하고 아홉 달 뒤에 출산했다", "ask:noExpression"),
    ])
    func chained(_ name: String, _ s: String, _ expect: String) { #expect(told(s, name) == expect, "\(s)") }

    /// 낱말의 끝 글자 · 풀이말 · 꾸밈말의 경계.
    @Test(arguments: [
        ("kept", "입사 십 년 뒤에 퇴사했다", "2096-01-01..2096-12-31 year lifeEvent none"),
        ("kept", "이사 이 년 후", "2094-01-01..2094-12-31 year lifeEvent none"),
        ("kept", "결혼하고 열 석 달 뒤에 이사했다", "2095-06-01..2095-06-30 month lifeEvent none"),
        ("kept", "아내의 출산 세 달 뒤에", "2095-04-01..2095-04-30 month lifeEvent none"),
        ("kept", "결혼하고 세 달 뒤에 이사했어 퇴사하고 한 달 뒤에 여행 갔어", "2094-08-01..2094-08-31 month lifeEvent none"),
        ("kept", "결혼하고 한 달 뒤에 일본 가고 두 달 뒤에 돌아왔다", "2094-08-01..2094-08-31 month lifeEvent none"),
        ("kept", "결혼하고 한 달 뒤에 부산 가서 두 달 뒤에 돌아왔다", "2094-08-01..2094-08-31 month lifeEvent none"),
        ("kept", "결혼하고 한 달 뒤에 부서 옮기고 두 달 뒤에 수술했다", "2094-08-01..2094-08-31 month lifeEvent none"),
        ("kept", "결혼하고 한 달 뒤에 퇴사하고 이 주 안에 이사했다", "2094-06-01..2094-06-30 month lifeEvent none"),
        ("kept", "결혼하고 한 달 뒤에 직장을 바꿔서 이사하고 두 달 뒤에 수술했다", "2094-06-01..2094-06-30 month lifeEvent none"),
        ("kept", "결혼하고 한 달 뒤에 회사를 그만둬서 이사하고 두 달 뒤에 수술했다", "2094-06-01..2094-06-30 month lifeEvent none"),
        ("kept", "결혼하고 한 달 뒤에 회사를 다녔어 이사하고 두 달 뒤에 수술했다", "2094-06-01..2094-06-30 month lifeEvent none"),
        ("none", "수십 년 전에 결혼하고 세 달 뒤에 이사했다", "ask:needsAnchor:wedding"),
        ("none", "열한두 달 전에 입사하고 세 달 뒤에 퇴사했다", "ask:needsAnchor:first-job"),
    ])
    func wordEdges(_ name: String, _ s: String, _ expect: String) { #expect(told(s, name) == expect, "\(s)") }

    @Test func chainedPlanAndPhrase() {
        #expect(told("결혼하고 한 달 뒤에 임신하고 아홉 달 뒤에 출산할 거다", "late", direction: .future) == "2097-07-01..2097-07-31 month lifeEvent none")
        guard case .span(let s) = SpokenReading.read("결혼하고 한 달 뒤에 임신하고 아홉 달 뒤에 출산했다", now: day("2096-10-10"), zone: zone, context: context("kept")) else { Issue.record("구간이 아니다"); return }
        #expect(s.phrase == "결혼하고한달뒤에임신하고아홉달뒤")
    }

    /// 다시 겪은 사건 · 남의 사건은 하나뿐인 기준 사건의 날에서 세지 않는다 — 배우자의 출산은 내 사건이다.
    @Test(arguments: [
        ("두 번째 회사에 입사하고 세 달 뒤에 옮겼다", "ask:noExpression"),
        ("두 번째로 이사하고 세 달 뒤에 정리했다", "ask:noExpression"),
        ("둘째를 낳고 100일 뒤에 잔치를 했다", "ask:noExpression"),
        ("아들이 입대하고 세 달 뒤에 면회를 갔다", "ask:noExpression"),
        ("형은 전역하고 두 달 뒤에 취직했다", "ask:noExpression"),
        ("남편이 퇴직하고 두 주 뒤에 여행을 갔다", "ask:noExpression"),
        ("아내가 아이를 낳고 100일 뒤에 잔치를 했다", "2095-05-11..2095-05-11 exact lifeEvent none"),
        ("아내와 결혼하고 세 달 뒤에 이사했다", "2094-08-01..2094-08-31 month lifeEvent none"),
        ("결혼하기 세 달 전쯤에 이사했다", "2094-02-01..2094-02-28 circa lifeEvent soft"),
        ("입대해 이주 뒤에 면회를 갔다", "2081-04-28..2081-05-04 month lifeEvent none"),
        ("이사했더니 일주 뒤에 물이 샜다", "2092-03-03..2092-03-09 month lifeEvent none"),
        ("둘째 아이를 낳고 100일 뒤에 잔치를 했다", "ask:noExpression"),
        ("둘째 딸이 태어나고 한 달 뒤에 이사했다", "ask:noExpression"),
        ("딸이 출산하고 세 달 뒤에 이사했다", "ask:noExpression"),
        ("딸 출산하고 세 달 뒤에 이사했다", "2095-04-01..2095-04-30 month lifeEvent none"),
        ("아들 출산 100일 후에 잔치를 했다", "2095-05-11..2095-05-11 exact lifeEvent none"),
        // 다시 겪은 것을 이르는 말은 그 사건에 걸친 것만이다
        ("둘째를 낳고 이사하고 세 달 뒤에 정리했다", "2092-05-01..2092-05-31 month lifeEvent none"),
        ("재취업하고 결혼하고 세 달 뒤에 이사했다", "2094-08-01..2094-08-31 month lifeEvent none"),
        ("소재 회사에 입사하고 세 달 뒤에 옮겼다", "2086-06-01..2086-06-30 month lifeEvent none"),
    ])
    func whoseEventAndWhich(_ s: String, _ expect: String) { #expect(told(s, "kept") == expect, "\(s)") }

    /// 다시 겪은 사건도 그 키의 날이 둘 이상이면 후보로 묻는다 · 해까지 밝힌 앞일은 센 날이 앞이어도 낸다.
    @Test func laterEventsAndPlans() {
        #expect(told("두 번째로 이사하고 세 달 뒤에 정리했다", "moves") == "ask:conflict:move{2086-06-01..2086-06-30,2094-11-01..2094-11-30}")
        #expect(told("내년 5월에 결혼하고 세 달 뒤에 이사해요", "planned") == "2097-08-01..2097-08-31 month lifeEvent none")
    }

    /// 끝 날을 모르는 대학 졸업은 생년 · 입학 날이 있어도 묻는다 — 남의 졸업은 때가 아니다.
    @Test(arguments: [
        ("대학 졸업하고 세 달 뒤에 취직했다", "ask:needsAnchor:university"),
        ("대학 졸업하고 3년 뒤에 취직했다", "ask:needsAnchor:university"),
        ("친구가 대학 졸업하고 세 달 뒤에 취직했다", "ask:noExpression"),
    ])
    func graduationWithoutItsDay(_ s: String, _ expect: String) {
        let born = SpokenReading.Context(birth: day("2056-05-10"), anchors: [])
        let entered = SpokenReading.Context(birth: nil, anchors: [.init(key: "university", start: day("2080-03-02"))])
        for c in [born, entered] {
            guard case .ask(let a) = SpokenReading.read(s, now: day("2096-10-10"), zone: zone, context: c) else { Issue.record("묻기가 아니다 — \(s)"); continue }
            #expect("ask:\(a.reason.rawValue)" + (a.anchorKey.map { ":" + $0 } ?? "") == expect, "\(s)")
        }
    }

    /// `phrase` 는 센 토막의 글자(빈칸 없이) — 후보도 같은 글자를 든다.
    @Test func phraseIsTheCountedPiece() {
        func phrases(_ s: String, _ name: String) -> [String] {
            switch SpokenReading.read(s, now: day("2096-10-10"), zone: zone, context: context(name)) {
            case .span(let x): [x.phrase]
            case .ask(let a): a.candidates.map(\.phrase)
            case .recurring: []
            }
        }
        #expect(phrases("우리는 결혼하고 세 달 뒤에 이사했다", "kept") == ["결혼하고세달뒤"])
        #expect(phrases("작년에 결혼하고 세 달 뒤에 이사했다", "none") == ["작년에결혼하고세달뒤"])
        #expect(phrases("이사 사흘 전에 아팠다", "moves") == ["이사사흘전", "이사사흘전"])
    }

    /// 같은 키가 둘 이상 — 말한 때로 하나가 가려지면 그것 · 아니면 저마다 센 구간을 후보로 묻는다.
    @Test(arguments: [
        ("이사하고 세 달 뒤에 정리했다", "ask:conflict:move{2086-06-01..2086-06-30,2094-11-01..2094-11-30}"),
        ("이사 사흘 전에 아팠다", "ask:conflict:move{2086-03-07..2086-03-07,2094-07-29..2094-07-29}"),
        ("2086년에 이사하고 세 달 뒤에 정리했다", "2086-06-01..2086-06-30 month lifeEvent none"),
        ("2091년에 이사하고 세 달 뒤에 정리했다", "2091-04-01..2092-03-31 circa relative soft"),
    ])
    func twoAnchorsOfOneKey(_ s: String, _ expect: String) { #expect(told(s, "moves") == expect, "\(s)") }

    /// 지나간 일을 말하는데 센 날이 오늘 뒤면 날을 짓지 않고 묻는다 — 앞일이면 그대로.
    @Test func countedPastToday() {
        #expect(told("결혼하고 세 달 뒤에 이사했다", "late") == "ask:conflict:wedding")
        #expect(told("결혼하고 사흘 뒤에 이사했다", "late") == "2096-09-04..2096-09-04 exact lifeEvent none")
        #expect(told("결혼하고 세 달 뒤에 이사했다", "planned") == "ask:conflict:wedding")
        #expect(told("결혼하고 세 달 뒤에 이사한다", "planned", direction: .future) == "2097-08-01..2097-08-31 month lifeEvent none")
        #expect(told("결혼하기 세 달 전에 이사한다", "planned", direction: .future) == "2097-02-01..2097-02-28 month lifeEvent none")
        #expect(told("결혼하고 3년 뒤에 이사했다", "kept") == "ask:conflict:wedding")
        #expect(told("아이를 낳고 3년 뒤에 이사했다", "kept") == "ask:conflict:childbirth")
        #expect(told("은퇴한 지 1년 후에 가게를 열었다", "kept") == "ask:conflict:retirement")
        #expect(told("어제 퇴원하고 3일 뒤에 다시 갔다") == "ask:conflict")
        #expect(told("작년에 결혼하고 3년 뒤에 이사했다") == "ask:conflict:wedding")
        #expect(told("10월 1일에 입대해서 100일 뒤에 휴가를 나왔다") == "ask:conflict:military-enlist")
        #expect(told("10월 1일에 입대해서 100일 뒤에 휴가를 나온다", direction: .future) == "2098-01-09..2098-01-09 exact relative soft")
        #expect(told("다음 달에 결혼하고 세 달 뒤에 이사해요") == "2097-02-01..2097-02-28 circa relative soft")
    }

    /// 앞 사건의 날을 모르면 그 키를 묻는다 — 키가 없는 사건은 날을 내지 않는다(기준 시각에서 세지 않는다).
    @Test(arguments: [
        ("결혼 1년 뒤에 아이가 태어났다", "ask:needsAnchor:wedding"),
        ("전역 사흘 전에 짐을 쌌다", "ask:needsAnchor:military-discharge"),
        ("군대 다녀와서 세 달 뒤에 복학했다", "ask:needsAnchor:military-discharge"),
        ("정년 6개월 전에 여행을 갔다", "ask:needsAnchor:retirement"),
        ("대학 입학하고 세 달 뒤에 동아리에 들었다", "ask:needsAnchor:university"),
        ("결혼 이주 후에 이사했다", "ask:needsAnchor:wedding"),
        ("시험 보고 사흘 뒤에 발표가 났다", "ask:noExpression"),
        ("사고 나고 한 달 뒤에 퇴원했다", "ask:noExpression"),
    ])
    func unknownDayAsks(_ s: String, _ expect: String) {
        #expect(told(s) == expect, "\(s)")
        #expect(SpokenReading.day(s, now: day("2096-10-10"), zone: zone) == nil, "\(s)")
    }

    /// 「일주 · 이주」 바로 앞에 이름씨나 「…로」가 토씨 없이 맞닿으면 때가 아니다.
    @Test(arguments: [
        "섬 일주 후에 푹 잤다", "자전거 일주 뒤에 살이 빠졌다", "동해안 일주 전에 차를 고쳤다", "제주로 이주 후에 감귤 농사를 시작했다",
        "제주 일주 후에 푹 잤다", "제주도 일주 후에 푹 잤다", "섬일주 후에 푹 잤다", "여행 일주 뒤에 짐을 풀었다", "서울 이주 후에 취직했다",
        "세계 일주 후에 쉬었다", "전국 일주 뒤에 쉬었다", "일본 일주 후에 쉬었다", "바다 일주 후에 쉬었다", "공연 일주 전에 연습했다",
        // 끝 글자가 토씨와 같아도 받침이 안 맞으면 이름씨다
        "대만 일주 후에 푹 잤다", "하와이 일주 후에 푹 잤다", "해안가 일주 후에 푹 잤다", "대전 이주 후에 취직했다", "런던 일주 후에 푹 잤다",
    ])
    func tourAndMigrationAreNotWeeks(_ s: String) { #expect(told(s) == "ask:noExpression", "\(s)") }

    /// 그대로 때인 「일주 · 이주」.
    @Test(arguments: [
        ("지난 일주 전에 만났다", "2096-10-03..2096-10-03 exact relative none"),
        ("시험 일주 전에 감기에 걸렸다", "2096-10-03..2096-10-03 exact relative none"),
        ("딱 일주 뒤에 연락했다", "2096-10-17..2096-10-17 exact relative none"),
        ("일주 전에 다녀왔다", "2096-10-03..2096-10-03 exact relative none"),
        ("엄마랑 일주 전에 다녀왔다", "2096-10-03..2096-10-03 exact relative none"),
        ("제주에서 일주 전에 왔다", "2096-10-03..2096-10-03 exact relative none"),
        ("나도 일주 전에 봤다", "2096-10-03..2096-10-03 exact relative none"),
        ("공연은 일주 전에 끝났다", "2096-10-03..2096-10-03 exact relative none"),
        ("다녀왔다. 일주 전에", "2096-10-03..2096-10-03 exact relative none"),
        ("앞으로 이주 안에 끝낸다", "ask:noExpression"),
        // 어찌씨는 이름씨가 아니다.
        ("사실 일주 전에 다쳤어", "2096-10-03..2096-10-03 exact relative none"),
        ("정말 일주 전에 다쳤어", "2096-10-03..2096-10-03 exact relative none"),
        ("진짜 일주 전에 다쳤어", "2096-10-03..2096-10-03 exact relative none"),
        ("원래 일주 전에 끝냈어야 했다", "2096-10-03..2096-10-03 exact relative none"),
        ("갑자기 일주 전에 연락이 왔다", "2096-10-03..2096-10-03 exact relative none"),
        ("우연히 일주 전에 마주쳤다", "2096-10-03..2096-10-03 exact relative none"),
        ("무려 일주 전에 주문했다", "2096-10-03..2096-10-03 exact relative none"),
        ("아까 말한 건데 일주 전에 다쳤어", "2096-10-03..2096-10-03 exact relative none"),
        // 느낌씨 · 풀이말 끝 · 토씨 없는 임자말
        ("응 일주 전에 다쳤어", "2096-10-03..2096-10-03 exact relative none"),
        ("나 다쳤어 일주 전에", "2096-10-03..2096-10-03 exact relative none"),
        ("했어요 일주 전에", "2096-10-03..2096-10-03 exact relative none"),
        ("엄마 일주 전에 수술했어", "2096-10-03..2096-10-03 exact relative none"),
        ("동생이 일주 전에 왔다", "2096-10-03..2096-10-03 exact relative none"),
        ("서울은 일주 전에 다녀왔다", "2096-10-03..2096-10-03 exact relative none"),
        ("힘들었지만 일주 뒤에 나았다", "2096-10-17..2096-10-17 exact relative none"),
        ("늦었지만 이주 전에 냈다", "2096-09-26..2096-09-26 exact relative none"),
        ("나만 일주 전에 왔다", "2096-10-03..2096-10-03 exact relative none"),
    ])
    func weeksStayWeeks(_ s: String, _ expect: String) { #expect(told(s) == expect, "\(s)") }

    /// 읽음이 없는 「앞으로 이주 안에」도 여행 · 이사로 가르지 않는다.
    @Test(arguments: ["앞으로 이주 안에 끝낸다", "지난 일주 전에 갔다", "딱 일주 뒤에 만나자", "시험 일주 전에 아팠다"])
    func openersAreNotTours(_ s: String) { #expect(DayReader.touchingWeek(s, Words.shared.patterns) == s, "\(s)") }
}
