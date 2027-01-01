import Foundation
import Testing
@testable import SpokenTime

// 갈래를 받는 부름의 약속 — 열린 꼴 · 방향만 받은 부름과 같은 답인 자리 · 날과 끝 · 읽을 줄 모르는 언어 · 영어.

extension TellingTests {
    private static let sentences = SpokenLanguageTests.sentences + [
        "5월에 심었다", "5월 3일에 심었다", "12월에 심을 거야", "봄에 심을 거야", "어린이날에 심을 거야", "연말에 만나자", "추석에 만나자", "25일에 만나자", "토요일에 만나자", "11월부터 두 달 동안 배울 거야", "5월 비행기 표를 끊었다", "12월 24일과 25일에 만나자",
    ]

    /// 앞일은 `Direction.future` 와 같은 답이다 — 읽음 · 날 · 끝 모두(「이번 + 달 · 계절 · 이름 있는 날」과 「금년」, 평년의 2월 29일은 따로 본다).
    @Test func aheadIsTheFutureDirection() {
        for sentence in Self.sentences {
            for now in Self.days.map({ day($0) }) {
                #expect(SpokenReading.read(sentence, language: "ko", now: now, zone: zone, context: contexts["full"]!, telling: .ahead) == SpokenReading.read(sentence, now: now, zone: zone, context: contexts["full"]!, direction: .future), "\(sentence)")
                let start = SpokenReading.day(sentence, now: now, zone: zone, direction: .future)
                #expect(SpokenReading.day(sentence, language: "ko", now: now, zone: zone, telling: .ahead) == start, "\(sentence)")
                #expect(SpokenReading.end(sentence, language: "ko", start: start, now: now, zone: zone, telling: .ahead) == SpokenReading.end(sentence, start: start, now: now, zone: zone, direction: .future), "\(sentence)")
                #expect(SpokenReading.ending(sentence, language: "ko", start: start, now: now, zone: zone, telling: .ahead) == SpokenReading.ending(sentence, start: start, now: now, zone: zone, direction: .future), "\(sentence)")
            }
        }
    }

    /// 날 하나는 같은 갈래의 읽음이 낸 저장 꼴이고, 묻는 글이거나 되풀이면 없다.
    @Test func theDayIsTheReadingsStoredForm() {
        // 「A부터 B까지」의 날은 A 의 것이라 여기서 보지 않는다
        for sentence in Self.sentences.filter({ !$0.contains("까지") && !$0.contains("~") }) + ["12월에 심었다", "12월 25일 뱃놀이", "봄에 심었다"] {
            for now in Self.days.map({ day($0) }) {
                for told in SpokenReading.Telling.known {
                    let stored = SpokenReading.day(sentence, language: "ko", now: now, zone: zone, telling: told)
                    switch SpokenReading.read(sentence, language: "ko", now: now, zone: zone, telling: told) {
                    case .span(let s): #expect(stored?.date == s.anchor && stored?.precision == s.precision, "\(sentence)")
                    case .ask, .recurring: #expect(stored == nil, "\(sentence)")
                    }
                }
            }
        }
    }

    /// 갈래는 열린 꼴이다 — 글자 하나로 저장되고, 이 SDK 가 모르는 갈래는 모름으로 읽는다.
    @Test func anOpenWord() throws {
        #expect(SpokenReading.Telling.known.map(\.rawValue) == ["happened", "ahead", "unknown"])
        #expect(String(decoding: try JSONEncoder().encode([SpokenReading.Telling.happened]), as: UTF8.self) == #"["happened"]"#)
        let later = try JSONDecoder().decode([SpokenReading.Telling].self, from: Data(#"["wished"]"#.utf8))[0]
        #expect(later.rawValue == "wished" && !SpokenReading.Telling.known.contains(later))
        for sentence in ["12월 25일 뱃놀이", "9월부터 배우고 있다", "봄에 심었다"] { expect(sentence, later, Self.days.map { telling(sentence, .unknown, on: $0) }) }
    }

    @Test(arguments: ["", "ja", "korean"]) func anUnreadLanguage(_ language: String) {
        let now = day("2087-01-01"), start = SpokenReading.Day(year: 2086, month: 12, day: 1, precision: .month, zone: zone)
        for told in SpokenReading.Telling.known {
            guard case .ask(let ask) = SpokenReading.read("12월에 심었다", language: language, now: now, zone: zone, telling: told) else { Issue.record("묻기가 아니다"); continue }
            #expect(ask.reason == .unreadLanguage)
            #expect(SpokenReading.day("12월에 심었다", language: language, now: now, zone: zone, telling: told) == nil)
            #expect(SpokenReading.end("12월부터 2월까지 심었다", language: language, start: start, now: now, zone: zone, telling: told) == nil)
            #expect(SpokenReading.ending("12월부터 2월까지 심었다", language: language, start: start, now: now, zone: zone, telling: told) == nil)
        }
    }

    /// 때마다 해를 고르는 긴 글도 길이만큼만 — 길이가 여덟 배면 시간도 여덟 배 안팎이다(제곱이면 예순네 배 · 절대 시간은 재지 않는다).
    @Test(arguments: [SpokenReading.Telling.happened, .unknown], [
        "12월에 공연을 예약했고 여름마다 섬에 갔고 9월부터 뱃일을 배우고 있고 5월에 배를 타기로 했는데 ", "12월에 배를 탔다. 올해도 건강하자. ", "닻을 내린 겨울. 봄에 배를 탔다. ",
    ])
    func longTextGrowsWithLength(_ told: SpokenReading.Telling, _ unit: String) {
        let now = day("2087-01-01")
        expectGrowsWithLength(40, 320, times: 24, told.rawValue + " " + unit) { _ = SpokenReading.read(String(repeating: unit, count: $0) + "쉬었다", language: "ko", now: now, zone: zone, telling: told) }
    }

    static let englishForms: [Form] = [
        Form("in December", ["86-12-01", "86-12-01", "86-12-01", "87-12-01"], ["87-12-01", "87-12-01", "87-12-01", "?87-12-01|88-12-01"], ["?86-12-01|87-12-01", "?86-12-01|87-12-01", "?86-12-01|87-12-01", "?86-12-01|87-12-01|88-12-01"]),
        Form("on May 5", ["86-05-05", "86-05-05", "87-05-05", "87-05-05"], ["87-05-05", "87-05-05", "88-05-05", "88-05-05"], ["?86-05-05|87-05-05", "?86-05-05|87-05-05", "?87-05-05|88-05-05", "?87-05-05|88-05-05"]),
        Form("in the fall", ["86-09-01", "86-09-01", "86-09-01", "87-09-01"], ["87-09-01", "87-09-01", "87-09-01", "88-09-01"], ["?86-09-01|87-09-01", "?86-09-01|87-09-01", "?86-09-01|87-09-01", "?87-09-01|88-09-01"]),
        Form("from December to February", ["86-12-01", "86-12-01", "86-12-01", "87-12-01"], ["?86-12-01|87-12-01", "87-12-01", "87-12-01", "?87-12-01|88-12-01"],
             ["?85-12-01|86-12-01|87-12-01", "?86-12-01|87-12-01", "?86-12-01|87-12-01", "?86-12-01|87-12-01|88-12-01"]),
    ]
    /// 영어 — 벌어진 일이면 이미 시작한 것 하나 · 앞일이면 앞의 것 · 모르면 둘을 묻는다.
    @Test(arguments: englishForms) func inEnglish(_ x: Form) {
        expect("We sailed " + x.time, .happened, x.happened, language: "en")
        expect("We will sail " + x.time, .ahead, x.ahead, language: "en")
        expect("A boat trip " + x.time, .unknown, x.unknown, language: "en")
    }
    /// 영어의 앞일은 그 때의 마디에서 본다 — 벌어진 일로 불러도 앞일을 말하는 마디의 때는 묻고, 다른 마디의 앞일은 지난 일의 때를 막지 않는다.
    @Test(arguments: [
        ("I got a new boat and will sail it in May", "?86-05-01|87-05-01"), ("In May, we will sail. We got a new boat", "?86-05-01|87-05-01"), ("We painted the fence and will paint the shed in May", "?86-05-01|87-05-01"),
        ("We moved in December and will stay here", "86-12-01"), ("We moved in December. I will never forget it", "86-12-01"), ("In December, we moved to the coast. We will stay here", "86-12-01"),
        ("The race is Saturday", "?86-12-28|87-01-04"), ("The race is on Saturday", "?86-12-28|87-01-04"), ("The race's Saturday", "?86-12-28|87-01-04"), ("We picked Saturday", "?86-12-28|87-01-04"), ("The race was Saturday", "86-12-28"),
        ("We moved on December 25. The best day is Friday", "86-12-25"),
    ])
    func inEnglishClauseByClause(_ sentence: String, _ want: String) { #expect(telling(sentence, .happened, on: "2087-01-01", language: "en") == want) }

    /// 시작을 받지 않은 끝은 두 언어에서 같다 — 같은 갈래로 읽은 구간의 끝이고, 둘을 묻는 글이면 없다.
    @Test func anEndWithoutAStartInEitherLanguage() {
        let end = { (told: SpokenReading.Telling) in SpokenReading.end("We sailed from December to February", language: "en", start: nil, now: day("2087-01-01"), zone: zone, telling: told).map { text($0.date) } }
        #expect(end(.happened) == "2087-02-01" && end(.unknown) == nil)
        // 길이로 말한 끝도 읽은 시작에서 센다
        for (sentence, language, want) in [("We camped for 3 days starting May 3, 2085", "en", "2085-05-05"), ("12월 30일부터 2박 3일로 다녀왔다", "ko", "2087-01-01")] {
            let ending = SpokenReading.ending(sentence, language: language, start: nil, now: day("2087-01-01"), zone: zone, telling: .happened)
            #expect(ending.map { text($0.day.date) } == want && ending?.basis == .length, "\(sentence)")
        }
    }

    /// 영어의 잡아 둔 말 · 아직 일어나지 않은 일은 벌어진 일로 불러도 좁히지 않는다 · 말한 해와 거리는 그대로다.
    @Test func inEnglishWhatIsNotNarrowed() {
        for sentence in ["We decided to sail in May", "We will sail in May"] { #expect(telling(sentence, .happened, on: "2087-01-01", language: "en") == "?86-05-01|87-05-01", "\(sentence)") }
        for sentence in ["We sailed in December 2085", "We sailed last December", "We sailed two weeks ago", "We sailed this spring"] {
            for now in Self.days { #expect(SpokenReading.read(sentence, language: "en", now: day(now), zone: zone, telling: .happened) == SpokenReading.read(sentence, language: "en", now: day(now), zone: zone), "\(sentence)") }
        }
        // 90년대는 벌어진 일이면 아직 시작하지 않은 것을 뺀다 · 요일은 앞의 것을 뺀다
        #expect(telling("We sailed in the 90s", .happened, on: "2087-01-01", language: "en") == "1990-01-01")
        expect("We sailed in the late 80s", .happened, ["1987-01-01", "?1987-01-01|87-01-01"], on: ["2086-05-01", "2087-01-01"], language: "en")
        #expect(telling("We sailed on Friday", .happened, on: "2087-01-01", language: "en") == "86-12-27")
    }
}
