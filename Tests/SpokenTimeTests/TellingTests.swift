import Foundation
import Testing
@testable import SpokenTime

// 글의 갈래를 받는 부름(`SpokenReading.Telling`) — 해를 말하지 않은 때의 해를 벌어진 일 · 앞일 · 모름이 정한다.
// 기준 날 넷(해의 첫날 · 봄 · 여름 · 마지막 날)에서 꼴마다 갈래 셋을 본다. 잡아 둔 일은 `TellingTests+Arranged` · 부름의 약속과 영어는 `TellingTests+Calls`.

@Suite struct TellingTests {
    static let days = ["2087-01-01", "2087-03-10", "2087-07-15", "2087-12-31"]

    /// 답의 짧은 글 — 첫 날(이번 세기의 것이면 해의 끝 두 자리만) · 묻기는 「?」 뒤에 후보의 첫 날 · 때를 말하지 않았으면 「-」 · 그 밖의 후보 없는 묻기는 「?」 뒤에 까닭 · 되풀이는 「매」. `whole` 이면 「첫 날..끝 날」.
    func brief(_ reading: SpokenReading, whole: Bool = false) -> String {
        let short = { (date: Date) in let all = text(date); return all.hasPrefix("20") ? String(all.dropFirst(2)) : all }
        let one = { (s: SpokenReading.Span) in short(s.from) + (whole ? ".." + short(s.to) : "") }
        return switch reading {
        case .span(let s): one(s)
        case .ask(let a) where !a.candidates.isEmpty: "?" + a.candidates.map(one).joined(separator: "|")
        case .ask(let a): a.reason == .noExpression ? "-" : "?" + a.reason.rawValue
        case .recurring: "매"
        }
    }
    func telling(_ sentence: String, _ told: SpokenReading.Telling, on now: String, language: String = "ko", whole: Bool = false) -> String {
        brief(SpokenReading.read(sentence, language: language, now: day(now), zone: zone, telling: told), whole: whole)
    }
    /// 기준 날마다의 답이 모두 같은가.
    func expect(_ sentence: String, _ told: SpokenReading.Telling, _ want: [String], on days: [String] = TellingTests.days, language: String = "ko", whole: Bool = false, sourceLocation: SourceLocation = #_sourceLocation) {
        #expect(days.map { telling(sentence, told, on: $0, language: language, whole: whole) } == want, "\(sentence)", sourceLocation: sourceLocation)
    }

    /// 꼴 하나 — 때의 말과 갈래마다 기준 날 넷의 답.
    struct Form: Sendable, CustomTestStringConvertible {
        let time: String
        let happened, ahead, unknown: [String]
        init(_ time: String, _ happened: [String], _ ahead: [String], _ unknown: [String]) { (self.time, self.happened, self.ahead, self.unknown) = (time, happened, ahead, unknown) }
        var testDescription: String { time }
    }

    static let forms: [Form] = [
        // 달 · 달과 날
        Form("12월에", ["86-12-01", "86-12-01", "86-12-01", "87-12-01"], ["87-12-01", "87-12-01", "87-12-01", "87-12-01"], ["?86-12-01|87-12-01", "?86-12-01|87-12-01", "87-12-01", "87-12-01"]),
        Form("5월에", ["86-05-01", "86-05-01", "87-05-01", "87-05-01"], ["87-05-01", "87-05-01", "88-05-01", "88-05-01"], ["87-05-01", "87-05-01", "87-05-01", "87-05-01"]),
        Form("12월 25일에", ["86-12-25", "86-12-25", "86-12-25", "87-12-25"], ["87-12-25", "87-12-25", "87-12-25", "88-12-25"], ["?86-12-25|87-12-25", "?86-12-25|87-12-25", "87-12-25", "87-12-25"]),
        Form("7월 15일에", ["86-07-15", "86-07-15", "87-07-15", "87-07-15"], ["87-07-15", "87-07-15", "87-07-15", "88-07-15"], ["?86-07-15|87-07-15", "87-07-15", "87-07-15", "87-07-15"]),
        Form("3월 말에", ["86-03-21", "86-03-21", "87-03-21", "87-03-21"], ["87-03-21", "87-03-21", "88-03-21", "88-03-21"], ["87-03-21", "87-03-21", "87-03-21", "87-03-21"]),
        // 계절 — 1 · 2월의 겨울은 오늘이 든 겨울이다
        Form("봄에", ["86-03-01", "87-03-01", "87-03-01", "87-03-01"], ["87-03-01", "87-03-01", "88-03-01", "88-03-01"], ["87-03-01", "87-03-01", "87-03-01", "87-03-01"]),
        Form("가을에", ["86-09-01", "86-09-01", "86-09-01", "87-09-01"], ["87-09-01", "87-09-01", "87-09-01", "88-09-01"], ["?86-09-01|87-09-01", "87-09-01", "87-09-01", "87-09-01"]),
        Form("겨울에", ["86-12-01", "86-12-01", "86-12-01", "87-12-01"], ["86-12-01", "87-12-01", "87-12-01", "87-12-01"], ["86-12-01", "?86-12-01|87-12-01", "87-12-01", "87-12-01"]),
        // 이름 있는 날 · 해의 끝
        Form("어린이날에", ["86-05-05", "86-05-05", "87-05-05", "87-05-05"], ["87-05-05", "87-05-05", "88-05-05", "88-05-05"], ["87-05-05", "87-05-05", "87-05-05", "87-05-05"]),
        Form("한글날에", ["86-10-09", "86-10-09", "86-10-09", "87-10-09"], ["87-10-09", "87-10-09", "87-10-09", "88-10-09"], ["?86-10-09|87-10-09", "?86-10-09|87-10-09", "87-10-09", "87-10-09"]),
        Form("연말에", ["86-10-01", "86-10-01", "86-10-01", "87-10-01"], ["87-10-01", "87-10-01", "87-10-01", "87-10-01"], ["?86-10-01|87-10-01", "?86-10-01|87-10-01", "87-10-01", "87-10-01"]),
        // 「이번」은 해를 밝히지 않은 말이다
        Form("이번 12월에", ["86-12-01", "86-12-01", "86-12-01", "87-12-01"], ["87-12-01", "87-12-01", "87-12-01", "87-12-01"], ["?86-12-01|87-12-01", "?86-12-01|87-12-01", "87-12-01", "87-12-01"]),
        Form("이번 1월에", ["87-01-01", "87-01-01", "87-01-01", "87-01-01"], ["87-01-01", "88-01-01", "88-01-01", "88-01-01"], ["87-01-01", "87-01-01", "87-01-01", "87-01-01"]),
        Form("이번 봄에", ["86-03-01", "87-03-01", "87-03-01", "87-03-01"], ["87-03-01", "87-03-01", "88-03-01", "88-03-01"], ["87-03-01", "87-03-01", "87-03-01", "87-03-01"]),
        Form("이번 어린이날에", ["86-05-05", "86-05-05", "87-05-05", "87-05-05"], ["87-05-05", "87-05-05", "88-05-05", "88-05-05"], ["87-05-05", "87-05-05", "87-05-05", "87-05-05"]),
        Form("이번 추석에", ["86-01-01", "86-01-01", "86-01-01", "87-01-01"], ["87-01-01", "87-01-01", "87-01-01", "88-01-01"], ["?86-01-01|87-01-01", "87-01-01", "87-01-01", "87-01-01"]),
    ]
    @Test(arguments: forms) func aYearLeftUnsaid(_ x: Form) {
        expect(x.time + " 배를 탔다", .happened, x.happened)
        expect(x.time + " 배를 탈 거다", .ahead, x.ahead)
        expect(x.time + " 뱃놀이", .unknown, x.unknown)
    }

    static let ranges: [Form] = [
        Form("3월부터 5월까지", ["86-03-01..86-05-31", "87-03-01..87-05-31", "87-03-01..87-05-31", "87-03-01..87-05-31"],
             ["87-03-01..87-05-31", "87-03-01..87-05-31", "88-03-01..88-05-31", "88-03-01..88-05-31"],
             ["87-03-01..87-05-31", "87-03-01..87-05-31", "87-03-01..87-05-31", "87-03-01..87-05-31"]),
        Form("12월부터 2월까지", ["86-12-01..87-02-28", "86-12-01..87-02-28", "86-12-01..87-02-28", "87-12-01..88-02-29"],
             ["87-12-01..88-02-29", "87-12-01..88-02-29", "87-12-01..88-02-29", "87-12-01..88-02-29"],
             ["?86-12-01..87-02-28|87-12-01..88-02-29", "?86-12-01..87-02-28|87-12-01..88-02-29", "87-12-01..88-02-29", "87-12-01..88-02-29"]),
        Form("12월 30일부터 1월 2일까지", ["86-12-30..87-01-02", "86-12-30..87-01-02", "86-12-30..87-01-02", "87-12-30..88-01-02"],
             ["87-12-30..88-01-02", "87-12-30..88-01-02", "87-12-30..88-01-02", "88-12-30..89-01-02"],
             ["?86-12-30..87-01-02|87-12-30..88-01-02", "?86-12-30..87-01-02|87-12-30..88-01-02", "87-12-30..88-01-02", "87-12-30..88-01-02"]),
    ]
    /// 구간의 해는 시작이 정하고 끝은 시작 뒤로 처음 오는 그때다.
    @Test(arguments: ranges) func aRange(_ x: Form) {
        expect(x.time + " 배를 탔다", .happened, x.happened, whole: true)
        expect(x.time + " 배를 탈 거다", .ahead, x.ahead, whole: true)
        expect(x.time + " 뱃놀이", .unknown, x.unknown, whole: true)
    }
    /// 계절로 말한 끝은 벌어진 일과 모르는 글에서만 잇는다.
    @Test func aRangeOfSeasons() {
        expect("봄부터 가을까지 배를 탔다", .happened, ["86-03-01..86-11-30", "87-03-01..87-11-30", "87-03-01..87-11-30", "87-03-01..87-11-30"], whole: true)
        expect("가을부터 봄까지 배를 탔다", .happened, ["86-09-01..87-05-31", "86-09-01..87-05-31", "86-09-01..87-05-31", "87-09-01..88-05-31"], whole: true)
        expect("봄부터 가을까지 뱃놀이", .unknown, Array(repeating: "87-03-01..87-11-30", count: 4), whole: true)
    }

    /// 끝이 제 해를 말했으면 해 없는 시작은 오늘이 아니라 그 끝 앞의 마지막 그때다 — 모르는 글에서도 하나로 선다. 끝과 같은 날 시작하는 것은 그 앞의 것이다.
    @Test(arguments: [
        ("10월부터 2087년 2월까지", "86-10-01..87-02-28"), ("10월부터 올해 2월까지", "86-10-01..87-02-28"), ("10월부터 작년 2월까지", "85-10-01..86-02-28"), ("3월부터 작년 5월까지", "86-03-01..86-05-31"),
        ("12월 30일부터 2087년 1월 2일까지", "86-12-30..87-01-02"), ("12월 30일 (월)부터 2087년 1월 2일 (목)까지", "86-12-30..87-01-02"), ("12월 30일~2087년 1월 2일", "86-12-30..87-01-02"),
        ("12월 30일부터 2088년 1월 2일까지", "87-12-30..88-01-02"), ("10월부터 2087년 10월까지", "86-10-01..87-10-31"), ("12월 20일부터 올해 말까지", "87-12-20..87-12-31"), ("가을부터 올봄까지", "86-09-01..87-05-31"),
    ])
    func aRangeWithADatedEnd(_ time: String, _ want: String) {
        for told in [SpokenReading.Telling.happened, .unknown] { expect(time + " 쉬었다", told, Array(repeating: want, count: 4), whole: true) }
    }
    /// 해의 이름을 품은 시작(「연말 · 연초 · 이번 추석」)도 그 끝에서 거꾸로 센다.
    @Test(arguments: [
        ("연말부터 2080년 2월까지", "79-10-01..80-02-29"), ("연말부터 작년 2월까지", "85-10-01..86-02-28"), ("연초부터 2080년 3월까지", "80-01-01..80-03-31"), ("연초부터 2080년 1월까지", "79-01-01..80-01-31"),
        ("이번 추석부터 2080년 11월까지", "80-01-01..80-11-30"),
    ])
    func aYearlyWordBeforeADatedEnd(_ time: String, _ want: String) {
        for told in [SpokenReading.Telling.happened, .unknown] { expect(time + " 쉬었다", told, Array(repeating: want, count: 4), whole: true) }
    }
    /// 음력 명절은 날을 몰라 그 해 전체로 읽는다 — 시작은 그 명절 앞이고, 끝의 명절은 말한 시작의 해(「작년 1월」)를 바꾸지 않는다.
    @Test func aRangeUntilALunarDay() {
        let whole = "87-01-01..87-12-31"
        for told in [SpokenReading.Telling.happened, .unknown] {
            expect("12월부터 올해 설까지 쉬었다", told, Array(repeating: "86-12-01..87-12-31", count: 4), whole: true)
            expect("연말부터 2087년 설까지 쉬었다", told, Array(repeating: "86-10-01..87-12-31", count: 4), whole: true)
            expect("이번 추석부터 올해 설까지 쉬었다", told, Array(repeating: "86-01-01..87-12-31", count: 4), whole: true)
        }
        expect("12월부터 이번 설까지 쉬었다", .happened, ["85-12-01..86-12-31", "86-12-01..87-12-31", "86-12-01..87-12-31", "86-12-01..87-12-31"], whole: true)
        expect("1월부터 이번 설까지 쉬었다", .happened, ["86-01-01..86-12-31", whole, whole, whole], whole: true)
        expect("작년 1월부터 이번 설까지 쉬었다", .happened, ["86-01-01..86-12-31", "86-01-01..87-12-31", "86-01-01..87-12-31", "86-01-01..87-12-31"], whole: true)
        expect("올해 1월부터 이번 설까지 쉬었다", .unknown, Array(repeating: whole, count: 4), whole: true)
        expect("이번 설부터 이번 추석까지 쉬었다", .happened, ["86-01-01..86-12-31", "86-01-01..86-12-31", "86-01-01..86-12-31", whole], whole: true)
        // 오늘이 든 끝에서도 벌어진 일의 시작은 오늘을 넘지 않는다 — 잡아 둔 일은 다가오는 것
        expect("5월 20일부터 올봄까지 쉬었다", .happened, ["86-05-20..87-05-31"], on: ["2087-04-13"], whole: true)
        expect("3월부터 올해까지 일했다", .happened, ["86-03-01..87-12-31", "87-03-01..87-12-31", "87-03-01..87-12-31", "87-03-01..87-12-31"], whole: true)
        expect("12월부터 올해까지 쉬기로 했다", .happened, Array(repeating: "87-12-01..87-12-31", count: 4), whole: true)
    }
    @Test func aRangeUntilLastMonth() {
        for told in [SpokenReading.Telling.happened, .unknown] {
            expect("10월부터 지난달까지 쉬었다", told, ["86-10-01..87-09-30", "86-10-01..87-10-31", "87-10-01..87-11-30"], on: ["2087-10-15", "2087-11-15", "2087-12-15"], whole: true)
        }
        // 끝이 아직 앞날이면 올해의 시작이다 — 잡아 둔 일은 다가오는 것
        expect("3월부터 내년 말까지 쉰다", .unknown, Array(repeating: "87-03-01..88-12-31", count: 4), whole: true)
        expect("3월부터 내년 말까지 쉬기로 했다", .happened, ["87-03-01..88-12-31", "87-03-01..88-12-31", "88-03-01..88-12-31", "88-03-01..88-12-31"], whole: true)
        // 시작에서 세는 끝은 시작을 옮기지 않는다
        expect("10월부터 두 달 뒤까지 쉬었다", .happened, ["86-10-01..86-12-31", "86-10-01..86-12-31", "86-10-01..86-12-31", "87-10-01..87-12-31"], whole: true)
        expect("10월부터 이듬해 2월까지 쉬었다", .happened, ["86-10-01..87-02-28", "86-10-01..87-02-28", "86-10-01..87-02-28", "87-10-01..88-02-29"], whole: true)
    }

    /// 끝은 늘 넘긴 오늘에서 센다 — 「지금까지 · 어제까지」 · 길이.
    @Test(arguments: [
        ("10월 5일부터 지금까지 쉬었다", ["86-10-05 87-01-01 now", "86-10-05 87-03-10 now", "86-10-05 87-07-15 now", "87-10-05 87-12-31 now"]),
        ("12월 24일부터 어제까지 쉬었다", ["86-12-24 86-12-31 said", "86-12-24 87-03-09 said", "86-12-24 87-07-14 said", "87-12-24 87-12-30 said"]),
        ("11월부터 두 달 동안 배웠다", ["86-11-01 86-12-31 length", "86-11-01 86-12-31 length", "86-11-01 86-12-31 length", "87-11-01 87-12-31 length"]),
        ("12월 30일부터 2박 3일로 다녀왔다", ["86-12-30 87-01-01 length", "86-12-30 87-01-01 length", "86-12-30 87-01-01 length", "87-12-30 88-01-01 length"]),
        ("12월부터 2월까지 쉬었다", ["86-12-01 87-02-01 said", "86-12-01 87-02-01 said", "86-12-01 87-02-01 said", "87-12-01 88-02-01 said"]),
        ("여름부터 지금까지 쉬었다", ["86-06-01 87-01-01 now", "86-06-01 87-03-10 now", "87-06-01 87-07-15 now", "87-06-01 87-12-31 now"]),
    ])
    func theEnd(_ sentence: String, _ want: [String]) {
        let got = Self.days.map { now -> String in
            let start = SpokenReading.day(sentence, language: "ko", now: day(now), zone: zone, telling: .happened)
            let ending = SpokenReading.ending(sentence, language: "ko", start: start, now: day(now), zone: zone, telling: .happened)
            if ending?.basis == .said { #expect(SpokenReading.end(sentence, language: "ko", start: start, now: day(now), zone: zone, telling: .happened) == ending?.day, "\(sentence)") }
            guard let start, let ending else { return "-" }
            return "\(text(start.date).dropFirst(2)) \(text(ending.day.date).dropFirst(2)) \(ending.basis.rawValue)"
        }
        #expect(got == want, "\(sentence)")
    }

    /// 모르는 글이라도 지금 하고 있는 일의 시작과 지금까지 이어진 일은 벌어진 일이다.
    @Test(arguments: [
        ("9월부터 수영을 배우고 있다", ["86-09-01", "86-09-01", "86-09-01", "87-09-01"]),
        ("9월부터 수영 배우는 중", ["86-09-01", "86-09-01", "86-09-01", "87-09-01"]),
        ("9월부터 수영 연습 중이에요", ["86-09-01", "86-09-01", "86-09-01", "87-09-01"]),
        ("10월 5일부터 지금까지 공사", ["86-10-05", "86-10-05", "86-10-05", "87-10-05"]),
        ("10월 5일부터 어제까지 공사", ["86-10-05", "86-10-05", "86-10-05", "87-10-05"]),
        ("9월부터 수영", ["?86-09-01|87-09-01", "87-09-01", "87-09-01", "87-09-01"]),
    ])
    func whatIsGoingOn(_ sentence: String, _ want: [String]) { expect(sentence, .unknown, want) }

    /// 말한 해 · 「올해 · 작년 · 내년」 · 세어 말한 때는 갈래가 움직이지 않는다 — 방향만 받은 부름과 같은 답이다.
    @Test(arguments: [
        "2085년 12월에", "85년 8월에", "작년 12월에", "지난 12월에", "지난해 봄에", "내년 봄에", "올해 2월에", "올 1월에", "지난봄에", "다음 5월에", "3년 전 여름에", "두 달 전에", "어제", "지난주에", "25일에",
    ])
    func aYearSaid(_ time: String) {
        for now in Self.days {
            let calls: [(String, SpokenReading.Telling, SpokenReading.Direction)] = [(" 배를 탔다", .happened, .past), (" 배를 탈 거다", .ahead, .future), (" 뱃놀이", .unknown, .past)]
            for (sentence, told, way) in calls.map({ (time + $0.0, $0.1, $0.2) }) {
                #expect(SpokenReading.read(sentence, language: "ko", now: day(now), zone: zone, telling: told) == SpokenReading.read(sentence, now: day(now), zone: zone, direction: way), "\(now) \(sentence)")
            }
        }
    }
    /// 아직 오지 않은 「올해 · 금년」의 때는 지난해로 가지 않는다 — 앞일이면 이미 지난 때도 이듬해로 넘기지 않는다.
    @Test func thisYearStaysThisYear() {
        expect("금년 8월 공연", .ahead, ["87-08-01", "87-08-01", "87-08-01", "87-08-01"])
        for now in Self.days.prefix(3) {
            for time in ["올해 8월에", "올 8월에", "금년 8월에"] { #expect(telling(time + " 차를 샀다", .happened, on: now) == "87-08-01", "\(now) \(time)") }
        }
        expect("올봄에 꽃을 심었다", .happened, ["87-03-01", "87-03-01", "87-03-01", "87-03-01"])
        // 두 해에 걸친 「올겨울」은 이미 시작한 쪽이다
        expect("올겨울에 눈이 왔다", .happened, ["86-12-01", "86-12-01", "86-12-01", "87-12-01"])
    }
    /// 평년에 없는 날은 그 날이 있던 가장 가까운 해다 — 앞날과 모르는 글이면 그 날이 있는 다음 해다.
    @Test func leapDay() {
        expect("2월 29일에 배를 탔다", .happened, Array(repeating: "84-02-29", count: 4))
        #expect(telling("2월 29일에 배를 탔다", .happened, on: "2088-03-01") == "88-02-29")
        for sentence in ["2월 29일에 배를 탈 거다", "이번 2월 29일에 배를 탈 거다"] { expect(sentence, .ahead, ["88-02-29", "88-02-29", "88-02-29", "92-02-29"], on: ["2087-01-01", "2087-12-31", "2088-02-29", "2088-03-01"]) }
        expect("2월 29일 뱃놀이", .unknown, Array(repeating: "88-02-29", count: 4))
        expect("2월 29일 공연을 예약했다", .happened, Array(repeating: "88-02-29", count: 4))
    }
    /// 다른 문장의 「올해」는 아직 오지 않은 달과 계절을 묶지 않는다 — 한 문장 안의 「올해」는 그대로라 아직 오지 않은 달이면 지난해로 가지 않고 읽지 않는다.
    @Test func anotherSentencesYear() {
        let days = ["2087-01-01", "2087-01-10", "2087-03-10"]
        expect("올해는 힘들었다. 12월에 이사했다", .happened, ["86-12-01", "86-12-01", "86-12-01"], on: days)
        expect("올해는 힘들었다. 2월에 이사했다", .happened, ["86-02-01", "86-02-01", "87-02-01"], on: days)
        expect("올해는 2월에 이사했다. 좋았다", .happened, ["-", "-", "87-02-01"], on: days)
        expect("12월 25일에 산책했다. 올해도 건강하자", .happened, ["86-12-25", "86-12-25", "86-12-25"], on: days)
        expect("봄에 이사했다. 올해도 건강하자", .happened, ["86-03-01", "86-03-01", "87-03-01"], on: days)
        expect("겨울에 이사했다. 올해도 건강하자", .happened, ["86-12-01", "86-12-01", "86-12-01"], on: days)
    }
    /// 날 둘을 이은 말은 지난해의 둘 가운데를 묻는다 · 이어 말한 일은 뒤의 것이다.
    @Test func twoTimes() {
        for now in Self.days.prefix(3) {
            #expect(telling("12월 24일과 25일에 배를 탔다", .happened, on: now) == "?86-12-24|86-12-25", "\(now)")
            #expect(telling("10월에 그만두고 12월에 이사했다", .happened, on: now) == "86-12-01", "\(now)")
        }
        #expect(telling("11월에 이사했고 2월에 취직했다", .happened, on: "2087-07-15") == "87-02-01")
        #expect(telling("2085년 5월에 만나서 12월에 결혼했다", .happened, on: "2087-07-15") == "85-12-01")
        // 모르는 글이면 지난해의 둘도 함께 묻는다
        expect("12월 3일이랑 12월 10일 뱃놀이", .unknown, ["?86-12-03|86-12-10|87-12-03|87-12-10", "?87-12-03|87-12-10"], on: ["2087-01-01", "2087-07-15"])
    }
    /// 시작을 받지 않은 끝은 같은 갈래로 읽은 시작에서 잇고, `read` 가 둘을 묻는 글이면 답하지 않는다.
    @Test(arguments: [
        ("12월 24일부터 12월 30일까지 배를 고쳤다", ["86-12-30", "86-12-30"], ["-", "87-12-30"]), ("12월부터 2월까지 배를 고쳤다", ["87-02-01", "87-02-01"], ["-", "88-02-01"]),
        ("10월 5일부터 지금까지 배를 고쳤다", ["87-01-01", "87-07-15"], ["87-01-01", "87-07-15"]), ("1월 3일부터 1월 5일까지 쉬었다", ["86-01-05", "87-01-05"], ["87-01-05", "87-01-05"]),
    ])
    func anEndWithoutAStart(_ sentence: String, _ happened: [String], _ unknown: [String]) {
        for (told, want) in [(SpokenReading.Telling.happened, happened), (.unknown, unknown)] {
            for (now, day) in zip(["2087-01-01", "2087-07-15"].map({ day($0) }), want) {
                let end = SpokenReading.end(sentence, language: "ko", start: nil, now: now, zone: zone, telling: told)
                let ending = SpokenReading.ending(sentence, language: "ko", start: nil, now: now, zone: zone, telling: told)
                #expect([end, ending?.day].map { $0.map { String(text($0.date).dropFirst(2)) } ?? "-" } == (sentence.contains("지금") ? ["-", day] : [day, day]), "\(now) \(told.rawValue)")
            }
        }
    }
}
