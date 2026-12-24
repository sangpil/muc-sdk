import Foundation
import Testing
@testable import SpokenTime

// 영어 읽기 — 닫힌 꼴마다의 답과, 남은 때 낱말이 있으면 읽지 않고 묻는 것. 기준 시각은 2040-10-10(수요일).

private let today = "2040-10-10"
private let lifetime: [String: SpokenReading.Context] = [
    "none": .empty,
    "born": .init(birth: day("2000-05-10")),
    "full": .init(birth: day("2000-05-10"), anchors: [
        .init(key: "wedding", start: day("2025-06-14")), .init(key: "retirement", start: day("2038-03-31")),
        .init(key: "first-job", start: day("2022-01-03")), .init(key: "childbirth", start: day("2030-02-02")),
    ]),
]

private func english(_ sentence: String, _ context: String = "none", now: String = today, direction: SpokenReading.Direction = .past) -> String {
    let reading = SpokenReading.read(sentence, language: "en", now: day(now), zone: zone, context: lifetime[context]!, direction: direction)
    if case .span(let s) = reading { #expect(s.anchor == s.from, "\(sentence)") }
    var out = answer(reading)
    if case .ask(let a) = reading, !a.candidates.isEmpty {
        out += "{" + a.candidates.map { "\(text($0.from))..\(text($0.to))" }.joined(separator: ",") + "}"
    }
    return out
}

private func expect(_ cases: [(String, String)], _ context: String = "none", now: String = today, sourceLocation: SourceLocation = #_sourceLocation) {
    for (sentence, expected) in cases {
        #expect(english(sentence, context, now: now) == expected, "\(sentence)", sourceLocation: sourceLocation)
    }
}

/// 날 하나의 기대 — `exact` 한 날.
private func exactly(_ d: String, _ rule: String = "relative") -> String { "\(d)..\(d) exact \(rule) none" }

@Suite struct EnglishReadingTests {
    @Test func dayWords() {
        expect([
            ("I fed the ducks yesterday.", exactly("2040-10-09")),
            ("We planted the pear tree today.", exactly("2040-10-10")),
            ("I'm painting the shed tomorrow.", exactly("2040-10-11")),
            ("It rained hard last night.", exactly("2040-10-09")),
            ("I baked bread the day before yesterday.", exactly("2040-10-08")),
            ("We pick the apples the day after tomorrow.", exactly("2040-10-12")),
            ("Watered the ferns this morning", exactly("2040-10-10")),
            ("YESTERDAY the hens laid eggs", exactly("2040-10-09")),
        ])
    }

    @Test func countedDaysAndWeeks() {
        expect([
            ("I cut the grass 3 days ago.", exactly("2040-10-07")),
            ("Two weeks ago we visited the mill.", exactly("2040-09-26")),
            ("a week ago the frogs came back", exactly("2040-10-03")),
            ("Twenty-one days ago the seeds arrived.", exactly("2040-09-19")),
            ("I fly out in two weeks.", exactly("2040-10-24")),
            ("The roof leaked 10 days back.", exactly("2040-09-30")),
            ("We will harvest in 5 days.", exactly("2040-10-15")),
            ("Three days from now the parcel arrives.", exactly("2040-10-13")),
        ])
    }

    @Test func countedMonthsAndYears() {
        expect([
            ("I repainted the fence 5 months ago.", "2040-05-01..2040-05-31 month relative none"),
            ("We dug the pond two years ago.", "2038-01-01..2038-12-31 year relative none"),
            ("Last month the pump broke.", "2040-09-01..2040-09-30 month relative none"),
            ("This year I learned to graft.", "2040-01-01..2040-12-31 year relative none"),
            ("We are getting goats next month.", "2040-11-01..2040-11-30 month relative none"),
            ("Last week the hedge got trimmed.", "2040-10-01..2040-10-07 month relative none"),
            ("Next year we will move the beehive.", "2041-01-01..2041-12-31 year relative none"),
            ("A year ago I sold the cart.", "2039-01-01..2039-12-31 year relative none"),
        ])
    }

    @Test func fullDates() {
        expect([
            ("May 3, 2020 we opened the greenhouse.", exactly("2020-05-03", "absolute")),
            ("We opened it on 3 May 2020.", exactly("2020-05-03", "absolute")),
            ("2020-05-03 planted the first row", exactly("2020-05-03", "absolute")),
            ("On the 3rd of May 2020 it snowed.", exactly("2020-05-03", "absolute")),
            ("The gate broke on Sept. 4th, 2019.", exactly("2019-09-04", "absolute")),
            ("We opened the stall on 13/5/2020.", exactly("2020-05-13", "absolute")),
        ])
    }

    @Test func monthsAndYears() {
        expect([
            ("The well went dry in May 2020.", "2020-05-01..2020-05-31 month absolute none"),
            ("We built the shed in 2019.", "2019-01-01..2019-12-31 year absolute none"),
            ("Back in 2019 the river froze.", "2019-01-01..2019-12-31 year absolute none"),
            ("2011 was when I finally paid off the cart.", "2011-01-01..2011-12-31 year absolute none"),
            ("Mar 2021: fixed the pump", "2021-03-01..2021-03-31 month absolute none"),
        ])
    }

    /// 해 없는 달 · 날은 시제와 상관없이 지난 것과 앞의 것을 후보로 묻는다 · 오늘을 품으면 그것도.
    @Test func monthsAndDatesWithoutAYear() {
        let may = "ask:conflict{2040-05-01..2040-05-31,2041-05-01..2041-05-31}"
        let third = "ask:conflict{2040-05-03..2040-05-03,2041-05-03..2041-05-03}"
        expect([
            ("I picked the plums on May 3.", third),
            ("The roses bloomed in May.", may),
            ("We will repaint the gate in May.", may),
            ("In May the fox.", may),
            ("In December we planted nothing.", "ask:conflict{2039-12-01..2039-12-31,2040-12-01..2040-12-31}"),
            ("It rained in October.", "ask:conflict{2039-10-01..2039-10-31,2040-10-01..2040-10-31,2041-10-01..2041-10-31}"),
            ("We met on October 10.", "ask:conflict{2039-10-10..2039-10-10,2040-10-10..2040-10-10,2041-10-10..2041-10-10}"),
            ("We went in August last year.", "2039-08-01..2039-08-31 month relative none"),
            ("Last March the creek flooded.", "2040-03-01..2040-03-31 month relative none"),
        ])
    }

    /// 부르는 쪽이 `.future` 를 넘기면 앞의 것(과 오늘을 품은 것)만 남는다.
    @Test func theCallerSaysAhead() {
        let cases: [(String, String)] = [
            ("In May the fox.", "2041-05-01..2041-05-31 month absolute none"),
            ("I planted beans in May.", "2041-05-01..2041-05-31 month absolute none"),
            ("We picked the plums on May 3.", "2041-05-03..2041-05-03 exact absolute none"),
            ("We stayed from May 3 to May 8.", "2041-05-03..2041-05-08 month absolute none"),
            ("on Friday we ate out.", "2040-10-12..2040-10-12 exact relative none"),
            ("on Wednesday we ate out.", "ask:conflict{2040-10-10..2040-10-10,2040-10-17..2040-10-17}"),
            ("It rained in October.", "ask:conflict{2040-10-01..2040-10-31,2041-10-01..2041-10-31}"),
        ]
        for (sentence, expected) in cases {
            #expect(english(sentence, direction: .future) == expected, "\(sentence)")
        }
        expect([("We stayed from May 3 to May 8.", "ask:conflict{2040-05-03..2040-05-08,2041-05-03..2041-05-08}")])
    }

    /// 말이 해를 정한 때는 시제가 어긋나면 묻는다.
    @Test func thisYearSaidAgainstTheTense() {
        expect([
            ("We met this May 15.", "2040-05-15..2040-05-15 exact absolute none"),
            ("We will ski this winter.", "2040-12-01..2041-02-28 circa relative+season soft"),
        ])
        for sentence in ["We will meet this May 15.", "We skied this winter.", "We saw it this December."] {
            let got = english(sentence)
            #expect(got.hasPrefix("ask:"), "\(sentence) → \(got)")
        }
    }

    @Test func wordsThatAreAlsoNamesOrVerbs() {
        expect([
            ("May I borrow the ladder?", "ask:noExpression"),
            ("We march to the pond.", "ask:noExpression"),
            ("I had a fall and hurt my knee.", "ask:noExpression"),
            ("The second gate is open.", "ask:noExpression"),
            ("April and June picked berries.", "ask:noExpression"),
        ])
    }

    @Test func seasons() {
        expect([
            ("We cleared the field last summer.", "2040-06-01..2040-08-31 circa relative+season soft"),
            ("The barn burned in the summer of 2019.", "2019-06-01..2019-08-31 circa absolute+season soft"),
            ("Winter 2019 was when the pipes froze.", "2019-12-01..2020-02-29 circa absolute+season soft"),
            ("Last fall we pressed cider.", "2039-09-01..2039-11-30 circa relative+season soft"),
            ("Last winter we got snowed in.", "2039-12-01..2040-02-29 circa relative+season soft"),
            ("The winter before last we skied.", "2038-12-01..2039-02-28 circa relative+season soft"),
            ("Next spring we will sow the meadow.", "2041-03-01..2041-05-31 circa relative+season soft"),
        ])
    }

    @Test func ranges() {
        expect([
            ("We toured from May 3, 2020 to May 8, 2020.", "2020-05-03..2020-05-08 month absolute none"),
            ("The kiln was out from 2019 to 2021.", "2019-01-01..2021-12-31 period absolute none"),
            ("We worked between March 2019 and June 2019.", "2019-03-01..2019-06-30 year absolute none"),
            ("The path was closed 3 to 10 May 2019.", "2019-05-03..2019-05-10 month absolute none"),
            ("The stall ran May 2019 - July 2019.", "2019-05-01..2019-07-31 year absolute none"),
            ("We were away from 3 May 2019 until 10 June 2019.", "2019-05-03..2019-06-10 year absolute none"),
        ])
    }

    @Test func singleAges() {
        expect([
            ("I learned to swim when I was 7.", "2007-05-10..2008-05-09 year age none"),
            ("At 25 I planted my first orchard.", "2025-05-10..2026-05-09 year age none"),
            ("I broke my wrist at age 12.", "2012-05-10..2013-05-09 year age none"),
            ("I was 30 when the creek flooded.", "2030-05-10..2031-05-09 year age none"),
            ("At the age of 18 I left the farm.", "2018-05-10..2019-05-09 year age none"),
        ], "born")
        expect([
            ("I learned to swim when I was 7.", "ask:needsBirth"),
            ("At 25 I planted my first orchard.", "ask:needsBirth"),
        ])
    }

    @Test func ageBands() {
        expect([
            ("In my twenties I kept bees.", "2020-05-10..2030-05-09 period ageBand soft"),
            ("I cycled a lot in my early 30s.", "2030-05-10..2034-05-09 period ageBand soft"),
            ("mid-30s I finally started the orchard", "2034-05-10..2037-05-09 period ageBand soft"),
            ("In my teens I played the drums.", "2013-05-10..2020-05-09 period ageBand soft"),
        ], "born")
        expect([("I loved hiking in my twenties.", "ask:needsBirth")])
    }

    @Test func decades() {
        expect([
            ("In the 90s we kept rabbits.", "1990-01-01..1999-12-31 period absolute soft"),
            ("Early 2000s we built the dock.", "2000-01-01..2003-12-31 period absolute soft"),
            ("Back in the 1970s the mill ran.", "1970-01-01..1979-12-31 period absolute soft"),
            ("The 1980s? No, I mean the late 1970s.", "1977-01-01..1979-12-31 period absolute soft"),
        ])
    }

    @Test func events() {
        expect([
            ("We adopted a cat 3 years after we got married.", "2028-01-01..2028-12-31 circa lifeEvent soft"),
            ("Two months after our wedding we planted a hedge.", "2025-08-01..2025-08-31 circa lifeEvent soft"),
            ("10 days after the wedding we left.", "2025-06-24..2025-06-24 exact lifeEvent soft"),
            ("Before I retired I ran the shop.", "2037-03-31..2038-03-30 circa lifeEvent soft"),
            ("After we got married we painted the door.", "2025-06-14..2026-06-13 circa lifeEvent soft"),
            ("Right after I retired the rain came.", "2038-03-31..2038-06-29 circa lifeEvent soft"),
            ("When we got married it poured.", "2025-06-14..2025-06-14 exact lifeEvent soft"),
            ("The year after I retired we toured the coast.", "2039-01-01..2039-12-31 circa lifeEvent soft"),
            ("We planted it two weeks before our wedding.", "2025-05-31..2025-05-31 exact lifeEvent soft"),
        ], "full")
        expect([("After we got married we moved.", "ask:needsAnchor:wedding")], "born")
    }

    /// 앞말 있는 요일 · 주말 — 두 읽기가 같을 때만 날을 정하고 다르면 후보 둘.
    @Test func namedWeekdaysAndWeekends() {
        expect([
            ("We met last Friday.", exactly("2040-10-05")),
            ("We will meet next Tuesday.", exactly("2040-10-16")),
            ("I weeded this Monday.", exactly("2040-10-08")),
            ("We met last Monday.", "ask:conflict{2040-10-08..2040-10-08,2040-10-01..2040-10-01}"),
            ("I'll see you next Thursday.", "ask:conflict{2040-10-11..2040-10-11,2040-10-18..2040-10-18}"),
            ("Last weekend we picked apples.", "2040-10-06..2040-10-07 month relative none"),
        ])
    }

    /// 앞말 없는 요일 — 문장 첫머리의 요일 · 「on + 요일」만 읽고, 지난 날과 앞의 날을 함께 묻는다.
    @Test func bareWeekdays() {
        let friday = "ask:conflict{2040-10-05..2040-10-05,2040-10-12..2040-10-12}"
        let saturday = "ask:conflict{2040-10-06..2040-10-06,2040-10-13..2040-10-13}"
        expect([
            ("Friday we had dinner with the neighbors.", friday),
            ("on Saturday I cleaned the shed.", saturday),
            ("Saturday, we painted the fence.", saturday),
            ("On Sunday night we watched the stars.", "ask:conflict{2040-10-07..2040-10-07,2040-10-14..2040-10-14}"),
            ("We fly out on Monday.", "ask:conflict{2040-10-08..2040-10-08,2040-10-15..2040-10-15}"),
            ("I'll finish the roof on Friday.", friday),
            ("The wedding is on Saturday and I found my shoes.", saturday),
            ("on Wednesday we ate out.", "ask:conflict{2040-10-03..2040-10-03,2040-10-10..2040-10-10,2040-10-17..2040-10-17}"),
            ("every Friday we order soup.", "recurring"),
        ])
        for sentence in [
            "Black Friday was busy.", "on Black Friday we shopped.", "on the Monday after we left.",
            "Friday the 13th was scary.", "We were sad that the herons leave on Sunday.", "She invited us to dinner on Friday.",
            "I told them I'd call on Sunday.", "Exam on Monday, studied all night.", "The party on Saturday got cancelled.",
            "I packed for the trip on Monday.", "We go on Friday.", "The show on Sunday was sold out.", "Friday prayers were quiet.",
        ] {
            let got = english(sentence)
            #expect(got.hasPrefix("ask:"), "\(sentence) → \(got)")
        }
    }

    /// 줄여 적은 말.
    @Test func shortWritings() {
        expect([
            ("yday the goat got out.", exactly("2040-10-09")),
            ("tmrw we shear the sheep.", exactly("2040-10-11")),
            ("2 wks ago i sowed barley.", exactly("2040-09-26")),
            ("late yesterday the pump stopped.", exactly("2040-10-09")),
        ])
    }

    /// 때처럼 보이는 말 — 정하지 않는다.
    @Test func wordsThatOnlyLookLikeATime() {
        for sentence in [
            "Work like there's no tomorrow.", "My blood sugar was in the 90s.", "I love the 1990s.", "mid-March last year we cut the reeds.",
            "I was 30 minutes late.", "The recital is scheduled for June.", "a year and 2 months ago we met.",
        ] {
            let got = english(sentence, "born")
            #expect(got.hasPrefix("ask:"), "\(sentence) → \(got)")
        }
    }

    /// 학교 · 어린 시절 · 생일 같은 것은 읽지 않고 묻는다.
    @Test func whatIsNotOneOfTheForms() {
        for (sentence, context) in [
            ("In 3rd grade I had a hamster.", "born"), ("Freshman year was hard.", "born"),
            ("As a kid I kept snails.", "born"), ("On my 21st birthday we drove to the lake.", "born"), ("The year I turned 30 it changed.", "born"),
            ("I visit at Christmas.", "born"), ("We will talk in a fortnight.", "born"),
        ] {
            let got = english(sentence, context)
            #expect(got.hasPrefix("ask:"), "\(sentence) → \(got)")
        }
    }

    /// 묻는 것 — 끝 없는 때 · 둘 다 12 이하인 숫자 날 · 때 둘 · 갈래를 모르는 것.
    @Test func asks() {
        expect([
            ("I fed the ducks a while ago.", "ask:unbounded"),
            ("Someday I'll build a boat.", "ask:unbounded"),
            ("We opened the stall 3/5.", "ask:conflict{2040-03-05..2040-03-05,2041-03-05..2041-03-05,2040-05-03..2040-05-03,2041-05-03..2041-05-03}"),
            ("We planted yesterday and harvested last week.", "ask:conflict{2040-10-09..2040-10-09,2040-10-01..2040-10-07}"),
            ("I plan to sow it in a few weeks.", "ask:unbounded"),
            ("The fox ate 12 eggs.", "ask:noExpression"),
            ("I swept the yard.", "ask:noExpression"),
        ])
    }

    @Test func habits() {
        expect([
            ("Every Monday I water the ferns.", "recurring"),
            ("I used to fish at dawn.", "recurring"),
            ("We usually eat late.", "recurring"),
            ("I swim twice a week.", "recurring"),
        ])
    }

    /// 때가 아닌 것은 알고 지나친다 — 견줌 · 따옴표 · 햇수 · 길이 · 시각.
    @Test func thingsThatAreNotTheTime() {
        expect([
            ("We had a better crop than last year.", "ask:noExpression"),
            ("I read \"Yesterday\" again.", "ask:noExpression"),
            ("We waited for 3 years.", "ask:noExpression"),
            ("A 40-year-old oak fell.", "ask:noExpression"),
            ("I sowed 30 seeds on May 3, 2040.", exactly("2040-05-03", "absolute")),
            ("We ate at 7pm yesterday.", exactly("2040-10-09")),
            ("We fed the ducks at 6 yesterday.", exactly("2040-10-09")),
            ("We paid $40 for the ladder yesterday.", exactly("2040-10-09")),
            ("We sat by the pond for a long time.", "ask:noExpression"),
        ])
    }

    @Test func corrections() {
        expect([
            ("We got married yesterday, no wait, last Friday.", exactly("2040-10-05")),
            ("We dug it in 2019, I mean 2018.", "2018-01-01..2018-12-31 year absolute none"),
            ("It was 3 days ago, make that 4 days ago.", exactly("2040-10-06")),
        ])
    }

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
        #expect(english("We will meet this May 15.", now: "2026-06-01").hasPrefix("ask:"))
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
            ("We stayed from May 20, 2020 to May.", "2020-05-20..2020-05-31 month absolute none"),
            ("We stayed from Jan 2 to 5 Feb 2024.", "2024-01-02..2024-02-05 year absolute none"),
            ("The well went dry in May-2019.", "2019-05-01..2019-05-31 month absolute none"),
            ("We harvested in late October.", "ask:conflict{2039-10-21..2039-10-31,2040-10-21..2040-10-31}"),
            ("I skipped lunch since I was sick yesterday.", exactly("2040-10-09")),
            ("We have soup every Friday.", "recurring"),
            ("We go to the fair every August.", "recurring"),
            ("We march in the parade every Founders.", "recurring"),
            ("Summer and I fed the ducks yesterday.", exactly("2040-10-09")),
        ])
        expect([("Started piano at age 6.", "2006-05-10..2007-05-09 year age none")], "born")
        let open = "ask:conflict{1928-05-13..1928-05-13,2028-05-13..2028-05-13}"
        let thirties = "ask:conflict{1930-01-01..1939-12-31,2030-01-01..2039-12-31}"
        expect([
            ("We will open on 5/13/28.", open), ("We opened on 5/13/28.", open), ("It is 5/13/28.", open),
            ("We will retire in the 30s.", thirties), ("We kept hens in the 30s.", thirties),
            ("We opened on 5/13/98.", exactly("1998-05-13", "absolute")), ("We opened on 5/13/05.", exactly("2005-05-13", "absolute")),
            ("We lived by the mill in the 80s.", "1980-01-01..1989-12-31 period absolute soft"),
        ], now: "2026-12-25")
        for sentence in ["We will retire in the 70s.", "We will play the hits of the 60s."] {
            let got = english(sentence, now: "2026-12-25")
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
            "Yesterday I ran faster than expected before I raced on 2020-05-03.",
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
        expect([("At 25, I moved to the coast.", "2025-05-10..2026-05-09 year age none")], "born")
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
        let now = day(today)
        let start = SpokenReading.Day(year: 2019, month: 5, day: 3, precision: .exact, zone: zone)
        func end(_ sentence: String) -> String? { SpokenReading.end(sentence, language: "en", start: start, now: now, zone: zone).map(shown) }
        #expect(end("We camped from May 3 to May 8.") == "2019-05-08 exact")
        #expect(end("We stayed for three nights.") == "2019-05-06 exact")
        #expect(end("We stayed two nights or three nights, arriving May 3, 2020.") == nil)
        #expect(SpokenReading.ending("We camped for 0 days starting May 3, 2020.", language: "en", start: start, now: now, zone: zone) == nil)
        #expect(SpokenReading.ending("I went to present my thesis on May 3, 2020.", language: "en", start: start, now: now, zone: zone) == nil)
        #expect(!SpokenReading.hasSpanSignal("What a night! We won the cup yesterday.", language: "en"))
        #expect(end("We stayed for 100 nights.") == "2019-08-11 exact")
        #expect(end("We stayed at least three nights.") == nil)
        #expect(end("We didn't stay three nights.") == nil)
        #expect(SpokenReading.ending("We didn't stay for three days.", language: "en", start: start, now: now, zone: zone) == nil)
        let late = SpokenReading.Day(year: 2021, month: 1, day: 1, precision: .exact, zone: zone)
        #expect(SpokenReading.end("We camped from February 28, 2020 to February 29.", language: "en", start: late, now: now, zone: zone) == nil)
    }

    // ── 낱말 자원

    /// 자원의 꼴은 모두 정규식으로 선다 — 서지 않는 꼴은 조용히 「맞음 없음」이 된다.
    @Test func everyPatternCompiles() {
        let w = EnglishWords.shared
        let fields = Mirror(reflecting: w).children.compactMap { $0.value as? String }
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
        let now = day(today)
        #expect(SpokenReading.day("I fed the ducks yesterday.", language: "en", now: now, zone: zone).map(shown) == "2040-10-09 exact")
        #expect(SpokenReading.day("A while ago.", language: "en", now: now, zone: zone) == nil)
        let tour = "We toured from May 3, 2020 to May 8, 2020."
        let start = SpokenReading.day(tour, language: "en", now: now, zone: zone)
        #expect(start.map(shown) == "2020-05-03 exact")
        #expect(SpokenReading.end(tour, language: "en", start: start, now: now, zone: zone).map(shown) == "2020-05-08 exact")
        #expect(SpokenReading.hasSpanSignal(tour, language: "en"))
        let nights = "We stayed 3 nights, arriving May 3, 2020."
        let arrived = SpokenReading.day(nights, language: "en", now: now, zone: zone)
        #expect(arrived.map(shown) == "2020-05-03 exact")
        #expect(SpokenReading.end(nights, language: "en", start: arrived, now: now, zone: zone).map(shown) == "2020-05-06 exact")
        #expect(SpokenReading.hasSpanSignal(nights, language: "en"))
        #expect(!SpokenReading.hasSpanSignal("I fed the ducks yesterday.", language: "en"))
    }

    @Test func endings() {
        let now = day(today)
        func ending(_ sentence: String) -> String? {
            let start = SpokenReading.day(sentence, language: "en", now: now, zone: zone)
            return SpokenReading.ending(sentence, language: "en", start: start, now: now, zone: zone).map { "\(shown($0.day)) \($0.basis.rawValue)" }
        }
        #expect(ending("We have lived here since 2019.") == "2040-10-10 exact now")
        #expect(ending("We toured from May 3, 2020 to May 8, 2020.") == "2020-05-08 exact said")
        #expect(ending("The gate has been open from 2019 to now.") == "2040-10-10 exact now")
        #expect(ending("We camped for 3 days starting May 3, 2020.") == "2020-05-05 exact length")
        #expect(ending("I fed the ducks yesterday.") == nil)
    }

    /// 긴 글도 곧 읽는다.
    @Test func longTextsAreRead() {
        let long = String(repeating: "We walked past the pond and the old mill and talked about the hens. ", count: 60) + "Yesterday."
        let started = Date()
        #expect(english(long) == exactly("2040-10-09"))
        #expect(Date().timeIntervalSince(started) < 5)
    }
}
