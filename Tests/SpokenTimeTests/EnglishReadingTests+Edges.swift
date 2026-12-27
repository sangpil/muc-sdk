import Foundation
import Testing
@testable import SpokenTime

// 영어 읽기의 가장자리 — 남은 때 낱말 · 틀리기 쉬운 글 · 경계 · 끝 · 낱말 자원 · 나머지 네 함수.

extension EnglishReadingTests {
    /// 남은 때 낱말이 하나라도 있으면 읽지 않는다.
    @Test func leftoversStopTheReading() {
        for sentence in [
            "We planted it yesterday, about half a year after the fence.", "I moved in May, the week of the fair.", "Yesterday was a good 2019 for us.",
            "The party from last week was on the news in March.", "I counted 3 days before the frost came.", "We left the Monday after next.",
        ] {
            let got = english(sentence, "born")
            #expect(got.hasPrefix("ask:"), "\(sentence) → \(got)")
        }
    }

    /// 틀린 날을 낼 수 있던 꼴 — 읽지 않고 묻는다.
    @Test func wordsThatWouldHaveMisled() {
        for (sentence, context) in [
            ("Years after we got married we adopted a cat.", "full"), ("Long after we got married we painted the door.", "full"),
            ("She invited us to dinner on October 20.", "born"), ("Yesterday I learned the shop opens in two days.", "born"),
            ("A hundred and twenty days ago we planted it.", "born"), ("We dug it between two and three weeks ago.", "born"),
            ("In May 12 goats were born.", "born"), ("My nephew learned to read at age 4.", "born"), ("Sam started piano at age 6.", "born"),
            ("Aged 25 years, the cheese was cut.", "born"), ("Christmas last year was quiet.", "born"), ("Summer two years ago we sailed.", "born"),
            ("Last year of college I met them.", "born"), ("We will repaint the gate this May.", "born"), ("We moved the pen until about 2019.", "born"),
            ("We paid more than $10 on May 5, 2020.", "born"), ("Yesterday I ran faster than expected before I fell at Christmas.", "born"),
            ("It wasn't yesterday.", "born"), ("On Friday I hit the fence, and I'll repair it.", "born"), ("I left yesterday and will return in two hours.", "born"),
            ("We'll meet tomorrow or Christmas.", "born"), ("We opened yesterday and closed on 9/5.", "born"),
            ("I called yesterday, after waiting since February 30, 2020.", "born"), ("We started weekly dinners on May 3, 2020.", "born"),
            ("We finished the roof in two weeks as planned.", "born"), ("I loved every minute of our trip in May 2020.", "born"),
        ] {
            let got = english(sentence, context)
            #expect(got.hasPrefix("ask:"), "\(sentence) → \(got)")
        }
        #expect(english("We will meet this May 15.", now: "2036-06-01").hasPrefix("ask:"))
    }

    /// 해를 말하지 않은 날은 시제와 상관없이 후보로 묻는다.
    @Test func yearsAreNeverGuessedFromTense() {
        let june = "ask:conflict{2040-06-05..2040-06-05,2041-06-05..2041-06-05}"
        expect([
            ("We went to the coast on June 5.", june), ("Sam and I will hike on June 5.", june), ("On June 5, we moved in.", june),
            ("We picked June 5 for the party.", june), ("I'll never forget June 5, the best day.", june), ("Bought flights, leaving June 5.", june),
        ])
    }

    /// 틀리게 읽던 말 — 바른 날을 낸다.
    @Test func wordsReadCorrectedly() {
        expect([
            ("Last year we moved to a new flat.", "2039-01-01..2039-12-31 year relative none"),
            ("We stayed from May 20, 2012 to May.", "2012-05-20..2012-05-31 month absolute none"),
            ("We stayed from Jan 2 to 5 Feb 2016.", "2016-01-02..2016-02-05 year absolute none"),
            ("The well went dry in May-2019.", "2019-05-01..2019-05-31 month absolute none"),
            ("We harvested in late October.", "ask:conflict{2039-10-21..2039-10-31,2040-10-21..2040-10-31}"),
            ("I skipped lunch since I was sick yesterday.", exactly("2040-10-09")),
            ("We have soup every Friday.", "recurring"),
            ("We go to the fair every August.", "recurring"),
            ("We march in the parade every Founders.", "recurring"),
            ("Summer and I fed the ducks yesterday.", exactly("2040-10-09")),
        ])
        expect([("Started piano at age 6.", "1986-05-10..1987-05-09 year age none")], "born")
        let open = "ask:conflict{1938-05-13..1938-05-13,2038-05-13..2038-05-13}"
        let thirties = "ask:conflict{1930-01-01..1939-12-31,2030-01-01..2039-12-31}"
        expect([
            ("We will open on 5/13/38.", open), ("We opened on 5/13/38.", open), ("It is 5/13/38.", open),
            ("We will retire in the 30s.", thirties), ("We kept hens in the 30s.", thirties),
            ("We opened on 5/13/98.", exactly("1998-05-13", "absolute")), ("We opened on 5/13/05.", exactly("2005-05-13", "absolute")),
            ("We lived by the mill in the 80s.", "1980-01-01..1989-12-31 period absolute soft"),
        ], now: "2016-12-25")
        for sentence in ["We will retire in the 70s.", "We will play the hits of the 60s."] {
            let got = english(sentence, now: "2016-12-25")
            #expect(got.hasPrefix("ask:"), "\(sentence) → \(got)")
        }
    }

    /// 날이 틀리기 쉬운 글.
    @Test func readingsThatStayOutOfTrouble() {
        expect([
            ("We stayed from May 28 to 5th June 2040.", "2040-05-28..2040-06-05 month absolute none"),
            ("We got it May last year.", "2039-05-01..2039-05-31 month relative none"),
            ("We opened 24/7 to meet demand.", "ask:noExpression"),
            ("The batteries never last very long, so I replaced them yesterday.", exactly("2040-10-09")),
        ])
        for sentence in [
            "In May 12 people came to dinner.", "We sailed there summer two years ago.", "The stall ran from 2018 to May 3.",
            "Yesterday I ran faster than expected before I raced on 2012-05-03.",
        ] {
            let got = english(sentence, "born")
            #expect(got.hasPrefix("ask:"), "\(sentence) → \(got)")
        }
        for sentence in [
            "At age 6, Sam started piano.", "At 25, the stock looked cheap so I bought.", "At 25, we scored our first goal of the match.",
            "Well after we got married we painted the door.", "Aged 25, the whisky was smooth.", "We were in the 80s band.",
        ] {
            let got = english(sentence, "full")
            #expect(got.hasPrefix("ask:"), "\(sentence) → \(got)")
        }
        expect([("At 25, I moved to the coast.", "2005-05-10..2006-05-09 year age none")], "born")
    }

    /// 수 · 임자말 · 수식을 잘못 읽을 수 있는 글 — 묻는다.
    @Test func numbersSubjectsAndModifiersThatMislead() {
        for (sentence, context) in [
            ("At age 6, Sam started piano and I watched.", "born"), ("Sam started piano at age 6 and I watched.", "born"),
            ("We have been here since tomorrow.", "none"), ("I left -3 days ago.", "none"),
            ("I arrived yesterday and will leave on Apr.", "none"), ("We met on May 3, 20\u{0662}\u{0660}.", "none"),
        ] {
            let got = english(sentence, context, direction: .future)
            #expect(got.hasPrefix("ask:"), "\(sentence) → \(got)")
        }
        for sentence in ["I visited last May 15.", "I finished the job in three days, and I'll tell you about it."] {
            let got = english(sentence, direction: .future)
            #expect(got.hasPrefix("ask:"), "\(sentence) → \(got)")
        }
        #expect(english("I moved in May this year.", now: "2040-01-10").hasPrefix("ask:"))
        #expect(!english("I called at 15.30.", "born").contains("age"))
        #expect(english("I started piano at age 6.", "born").hasSuffix("age none"))
    }

    /// 해 · 달 · 계절 · 주말의 경계.
    @Test func boundaries() {
        expect([
            ("It snowed this winter.", "2040-12-01..2041-02-28 circa relative+season soft"),
            ("We skied last winter.", "2039-12-01..2040-02-29 circa relative+season soft"),
            ("Last month the pipe froze.", "2040-12-01..2040-12-31 month relative none"),
        ], now: "2041-01-15")
        expect([("I sold the pony a month ago.", "2040-02-01..2040-02-29 month relative none")], now: "2040-03-31")
        expect([
            ("We garden this weekend.", "2040-10-13..2040-10-14 month relative none"),
            ("We garden next weekend.", "2040-10-20..2040-10-21 month relative none"),
        ], now: "2040-10-13")
    }

    /// 끝 · 길이 — 건넨 시작에서 잇는다.
    @Test func endsFromTheStartGiven() {
        let now = day(Self.today)
        let start = SpokenReading.Day(year: 2011, month: 5, day: 3, precision: .exact, zone: zone)
        func end(_ sentence: String) -> String? { SpokenReading.end(sentence, language: "en", start: start, now: now, zone: zone).map(shown) }
        #expect(end("We camped from May 3 to May 8.") == "2011-05-08 exact")
        #expect(end("We stayed for three nights.") == "2011-05-06 exact")
        #expect(end("We stayed two nights or three nights, arriving May 3, 2012.") == nil)
        #expect(SpokenReading.ending("We camped for 0 days starting May 3, 2012.", language: "en", start: start, now: now, zone: zone) == nil)
        #expect(SpokenReading.ending("I went to present my thesis on May 3, 2012.", language: "en", start: start, now: now, zone: zone) == nil)
        #expect(!SpokenReading.hasSpanSignal("What a night! We won the cup yesterday.", language: "en"))
        #expect(end("We stayed for 100 nights.") == "2011-08-11 exact")
        #expect(end("We stayed at least three nights.") == nil)
        #expect(end("We didn't stay three nights.") == nil)
        #expect(end("We stayed 1.5 nights.") == nil)
        #expect(end("We camped on May 3, 2012, compared with their stay for three nights.") == nil)
        #expect(SpokenReading.ending("We camped for two days or for a few weeks.", language: "en", start: start, now: now, zone: zone) == nil)
        #expect(SpokenReading.ending("We didn't stay for three days.", language: "en", start: start, now: now, zone: zone) == nil)
        let late = SpokenReading.Day(year: 2013, month: 1, day: 1, precision: .exact, zone: zone)
        #expect(SpokenReading.end("We camped from February 28, 2012 to February 29.", language: "en", start: late, now: now, zone: zone) == nil)
    }

    // ── 낱말 자원

    /// 자원의 꼴은 모두 정규식으로 선다 — 서지 않는 꼴은 조용히 「맞음 없음」이 된다.
    @Test func everyPatternCompiles() {
        let w = EnglishWords.shared
        let groups: [Any] = [w.frame, w.tense, w.around, w.people, w.lengths]
        let fields = groups.flatMap { Mirror(reflecting: $0).children.compactMap { $0.value as? String } }
        #expect(fields.count > 30)
        for pattern in w.rules.map(\.shape) + w.leftovers + w.events.map(\.shape) + fields {
            #expect((try? NSRegularExpression(pattern: pattern)) != nil, "\(pattern)")
        }
    }

    /// 기준 사건의 키는 앱이 저장해 둔 여덟 개 그대로다.
    @Test func eventKeys() {
        #expect(EnglishWords.shared.events.map(\.key) == ["wedding", "childbirth", "retirement", "military-enlist", "military-discharge", "university", "first-job", "move"])
    }

    // ── 나머지 네 함수

    @Test func dayAndEnd() {
        let now = day(Self.today)
        #expect(SpokenReading.day("I fed the ducks yesterday.", language: "en", now: now, zone: zone).map(shown) == "2040-10-09 exact")
        #expect(SpokenReading.day("A while ago.", language: "en", now: now, zone: zone) == nil)
        let tour = "We toured from May 3, 2012 to May 8, 2012."
        let start = SpokenReading.day(tour, language: "en", now: now, zone: zone)
        #expect(start.map(shown) == "2012-05-03 exact")
        #expect(SpokenReading.end(tour, language: "en", start: start, now: now, zone: zone).map(shown) == "2012-05-08 exact")
        #expect(SpokenReading.hasSpanSignal(tour, language: "en"))
        let nights = "We stayed 3 nights, arriving May 3, 2012."
        let arrived = SpokenReading.day(nights, language: "en", now: now, zone: zone)
        #expect(arrived.map(shown) == "2012-05-03 exact")
        #expect(SpokenReading.end(nights, language: "en", start: arrived, now: now, zone: zone).map(shown) == "2012-05-06 exact")
        #expect(SpokenReading.hasSpanSignal(nights, language: "en"))
        #expect(!SpokenReading.hasSpanSignal("I fed the ducks yesterday.", language: "en"))
    }

    @Test func endings() {
        let now = day(Self.today)
        func ending(_ sentence: String) -> String? {
            let start = SpokenReading.day(sentence, language: "en", now: now, zone: zone)
            return SpokenReading.ending(sentence, language: "en", start: start, now: now, zone: zone).map { "\(shown($0.day)) \($0.basis.rawValue)" }
        }
        #expect(ending("We have lived here since 2019.") == "2040-10-10 exact now")
        #expect(ending("We toured from May 3, 2012 to May 8, 2012.") == "2012-05-08 exact said")
        #expect(ending("The gate has been open from 2019 to now.") == "2040-10-10 exact now")
        #expect(ending("We camped for 3 days starting May 3, 2012.") == "2012-05-05 exact length")
        #expect(ending("I fed the ducks yesterday.") == nil)
    }

    /// 긴 글도 곧 읽는다 — 네 배 긴 글에 열 배까지 들지 않는다(길이를 따라 들면 네 배 남짓 · 제곱이면 열여섯 배).
    @Test func longTextsAreRead() {
        func spent(_ sentences: Int) -> Duration {
            let long = String(repeating: "We walked past the pond and the old mill and talked about the hens. ", count: sentences) + "Yesterday."
            return ContinuousClock().measure { #expect(english(long) == exactly("2040-10-09")) }
        }
        var short = Duration.seconds(60), whole = Duration.seconds(60)
        for _ in 0..<3 {   // 번갈아 재고 저마다 가장 빠른 것
            short = min(short, spent(60))
            whole = min(whole, spent(240))
        }
        #expect(whole < short * 10, "60 문장 \(short) · 240 문장 \(whole)")
    }
}
