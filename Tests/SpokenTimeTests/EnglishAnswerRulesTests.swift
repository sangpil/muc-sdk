import Foundation
import Testing
@testable import SpokenTime

// 영어 답 규칙 — 규칙 한 줄마다 문장 셋. 답은 「첫 날..끝 날 규칙 soft|none」 · 묻기 「ask:까닭[:키]」. 기준 시각 2040-10-10(수요일).

private let born: SpokenReading.Context = .init(birth: day("1980-05-10"))
private let lived: SpokenReading.Context = .init(birth: day("1980-05-10"), anchors: [
    .init(key: "wedding", start: day("2015-06-14")), .init(key: "childbirth", start: day("2018-02-02")),
    .init(key: "retirement", start: day("2038-03-31")), .init(key: "first-job", start: day("2012-01-03")),
])

private func ruled(_ sentence: String, _ context: SpokenReading.Context, direction: SpokenReading.Direction = .past) -> String {
    let reading = SpokenReading.read(sentence, language: "en", now: day("2040-10-10"), zone: zone, context: context, direction: direction)
    if case .span(let s) = reading { return "\(text(s.from))..\(text(s.to)) \(s.rule) \(s.soft ? "soft" : "none")" }
    return answer(reading)
}

private func rows(_ cases: [(String, String)], _ context: SpokenReading.Context = .empty, sourceLocation: SourceLocation = #_sourceLocation) {
    for (sentence, expected) in cases {
        #expect(ruled(sentence, context) == expected, "\(sentence)", sourceLocation: sourceLocation)
    }
}

private func relative(_ from: String, _ to: String? = nil) -> String { "\(from)..\(to ?? from) relative none" }
private func stated(_ from: String, _ to: String? = nil) -> String { "\(from)..\(to ?? from) absolute none" }
private func soft(_ from: String, _ to: String, _ rule: String) -> String { "\(from)..\(to) \(rule) soft" }
private func life(_ from: String, _ to: String? = nil) -> String { "\(from)..\(to ?? from) lifeEvent soft" }

@Suite struct EnglishAnswerRulesTests {
    @Test func weeksRunMondayToSunday() {
        rows([
            ("We went hiking last week.", relative("2040-10-01", "2040-10-07")),
            ("We are busy this week.", relative("2040-10-08", "2040-10-14")),
            ("We move out next week.", relative("2040-10-15", "2040-10-21")),
            ("We baked bread last weekend.", relative("2040-10-06", "2040-10-07")),
            ("We garden this weekend.", relative("2040-10-13", "2040-10-14")),
            ("The fair was over last weekend.", relative("2040-10-06", "2040-10-07")),
        ])
    }

    @Test func countedDaysAndWeeksAreOneDay() {
        rows([
            ("I cut the grass 3 days ago.", relative("2040-10-07")),
            ("Two weeks ago we visited the mill.", relative("2040-09-26")),
            ("a week ago the frogs came back", relative("2040-10-03")),
            ("We will harvest in 5 days.", relative("2040-10-15")),
            ("I fly out in two weeks.", relative("2040-10-24")),
            ("10 days ago I sowed barley.", relative("2040-09-30")),
        ])
    }

    @Test func countedMonthsAndYearsAreCalendarUnits() {
        rows([
            ("We painted the gate 2 months ago.", relative("2040-08-01", "2040-08-31")),
            ("Last month the pipe froze.", relative("2040-09-01", "2040-09-30")),
            ("Next month we open the stall.", relative("2040-11-01", "2040-11-30")),
            ("3 years ago we adopted a cat.", relative("2037-01-01", "2037-12-31")),
            ("Last year we moved.", relative("2039-01-01", "2039-12-31")),
            ("Next year we will sell the barn.", relative("2041-01-01", "2041-12-31")),
        ])
    }

    @Test func namedDatesMonthsAndYears() {
        rows([
            ("We planted it on May 3, 2019.", stated("2019-05-03")),
            ("It was 2019-05-03.", stated("2019-05-03")),
            ("3 May 2019 was sunny.", stated("2019-05-03")),
            ("We moved in May 2019.", stated("2019-05-01", "2019-05-31")),
            ("We built the shed in 2019.", stated("2019-01-01", "2019-12-31")),
            ("We met on 25/3/2019.", stated("2019-03-25")),
            ("We met on 5/5/2019.", stated("2019-05-05")),
            ("We met on 3/5/2019.", "ask:conflict"),
            ("We met on 4/6/2019.", "ask:conflict"),
            ("We met on 6/7/2019.", "ask:conflict"),
        ])
    }

    @Test func anUnclearNumericDateCarriesBothReadings() {
        let got = SpokenReading.read("We met on 3/5/2019.", language: "en", now: day("2040-10-10"), zone: zone)
        guard case .ask(let a) = got else { Issue.record("\(got)"); return }
        #expect(a.candidates.map { text($0.from) } == ["2019-03-05", "2019-05-03"])
    }

    @Test func aTimeWithoutAYearIsAsked() {
        rows([("We met on May 3.", "ask:conflict"), ("We met in May.", "ask:conflict"), ("We met in the fall.", "ask:conflict")])
    }

    @Test func weekdaysWithAWord() {
        rows([
            ("We met last Friday.", relative("2040-10-05")), ("We will meet next Tuesday.", relative("2040-10-16")),
            ("I weeded this Monday.", relative("2040-10-08")), ("We swim this Friday.", relative("2040-10-12")),
            ("We met last Monday.", "ask:conflict"), ("I'll see you next Thursday.", "ask:conflict"), ("We met last Tuesday.", "ask:conflict"),
        ])
    }

    @Test func seasonsOfTheNorth() {
        rows([
            ("We cleared the field last summer.", soft("2040-06-01", "2040-08-31", "relative+season")),
            ("Last winter we got snowed in.", soft("2039-12-01", "2040-02-29", "relative+season")),
            ("Last fall we pressed cider.", soft("2039-09-01", "2039-11-30", "relative+season")),
            ("Last spring the trees bloomed.", soft("2040-03-01", "2040-05-31", "relative+season")),
            ("We planted a lot this summer.", soft("2040-06-01", "2040-08-31", "relative+season")),
            ("We raked the leaves this fall.", soft("2040-09-01", "2040-11-30", "relative+season")),
            ("We will ski this winter.", soft("2040-12-01", "2041-02-28", "relative+season")),
            ("Next spring we will sow the meadow.", soft("2041-03-01", "2041-05-31", "relative+season")),
            ("We fly out next winter.", soft("2040-12-01", "2041-02-28", "relative+season")),
            ("We will repaint next fall.", soft("2041-09-01", "2041-11-30", "relative+season")),
            ("We raked in the summer of 2019.", soft("2019-06-01", "2019-08-31", "absolute+season")),
        ])
    }

    @Test func earlyMidAndLate() {
        rows([
            ("We sowed in early May 2019.", soft("2019-05-01", "2019-05-10", "absolute")),
            ("We sowed in mid-May 2019.", soft("2019-05-11", "2019-05-20", "absolute")),
            ("We sowed in late May 2019.", soft("2019-05-21", "2019-05-31", "absolute")),
            ("We moved in early 2019.", soft("2019-01-01", "2019-03-31", "absolute")),
            ("We moved in mid 2019.", soft("2019-05-01", "2019-08-31", "absolute")),
            ("We moved in late 2019.", soft("2019-10-01", "2019-12-31", "absolute")),
            ("We lived there in the early 1990s.", soft("1990-01-01", "1993-12-31", "absolute")),
            ("We lived there in the mid 1990s.", soft("1994-01-01", "1996-12-31", "absolute")),
            ("We lived there in the late 1990s.", soft("1997-01-01", "1999-12-31", "absolute")),
            ("We lived there in the 90s.", soft("1990-01-01", "1999-12-31", "absolute")),
        ])
    }

    @Test func agesCountFromBirthdays() {
        let at25 = "2005-05-10..2006-05-09 age none"
        rows([("I learned to swim at 25.", at25), ("When I was 25 I moved.", at25), ("At age 25 I baked my first loaf.", at25)], born)
        rows([
            ("I kept bees in my twenties.", soft("2000-05-10", "2010-05-09", "ageBand")),
            ("I kept bees in my early twenties.", soft("2000-05-10", "2004-05-09", "ageBand")),
            ("I kept bees in my mid twenties.", soft("2004-05-10", "2007-05-09", "ageBand")),
            ("I kept bees in my late twenties.", soft("2007-05-10", "2010-05-09", "ageBand")),
            ("I kept bees in my teens.", soft("1993-05-10", "2000-05-09", "ageBand")),
            ("The year I turned 25 was busy.", "ask:conflict"),
        ], born)
        rows([
            ("I learned to swim at 25.", "ask:needsBirth"), ("I kept bees in my twenties.", "ask:needsBirth"),
            ("When I was 30 I planted an oak.", "ask:needsBirth"),
        ])
    }

    @Test func schoolAndChildhoodAreAsked() {
        for sentence in ["In 3rd grade I had a hamster.", "Freshman year was hard.", "As a kid I kept snails."] {
            let got = ruled(sentence, born)
            #expect(got.hasPrefix("ask:"), "\(sentence) → \(got)")
        }
    }

    @Test func aDayAtAnEvent() {
        rows([
            ("We danced the day we got married.", life("2015-06-14")), ("It rained when we got married.", life("2015-06-14")),
            ("It rained on my wedding day.", life("2015-06-14")), ("We wept the day our daughter was born.", life("2018-02-02")),
        ], lived)
    }

    @Test func theYearOfAnEvent() {
        rows([
            ("We travelled a lot the year we got married.", life("2015-01-01", "2015-12-31")),
            ("The year I retired we built a shed.", life("2038-01-01", "2038-12-31")),
            ("We slept little the year our son was born.", life("2018-01-01", "2018-12-31")),
        ], lived)
    }

    @Test func afterAndBeforeAnEventAreAYear() {
        rows([
            ("We painted the door after we got married.", life("2015-06-14", "2016-06-13")),
            ("I took up pottery after I retired.", life("2038-03-31", "2039-03-30")),
            ("We moved house after the baby was born.", life("2018-02-02", "2019-02-01")),
            ("We saved hard before we got married.", life("2014-06-14", "2015-06-13")),
            ("I took long walks before I retired.", life("2037-03-31", "2038-03-30")),
            ("We fixed the porch before our son was born.", life("2017-02-02", "2018-02-01")),
        ], lived)
    }

    @Test func rightAfterAndJustBeforeAreThreeMonths() {
        rows([
            ("We painted the door right after we got married.", life("2015-06-14", "2015-09-13")),
            ("We fixed the porch just before I retired.", life("2037-12-31", "2038-03-30")),
            ("We slept little shortly after our daughter was born.", life("2018-02-02", "2018-05-01")),
            ("We called everyone soon after our son was born.", life("2018-02-02", "2018-05-01")),
            ("We packed immediately before our wedding.", life("2015-03-14", "2015-06-13")),
        ], lived)
    }

    @Test func countedDaysAndWeeksFromAnEventAreOneDay() {
        rows([
            ("We flew out 3 days after we got married.", life("2015-06-17")),
            ("I sold the van 2 weeks after I retired.", life("2038-04-14")),
            ("We tidied up 10 days before our wedding.", life("2015-06-04")),
            ("We flew out a week after we got married.", life("2015-06-21")),
            ("We booked the hall 3 wks before our wedding.", life("2015-05-24")),
        ], lived)
    }

    @Test func countedMonthsFromAnEventAreTheCalendarMonth() {
        rows([
            ("We planted the tree 2 months after we got married.", life("2015-08-01", "2015-08-31")),
            ("We picked a cake one month before our wedding.", life("2015-05-01", "2015-05-31")),
            ("I got the desk by the window 3 months into my first job.", life("2012-04-01", "2012-04-30")),
            ("A month after I retired we adopted a dog.", life("2038-04-01", "2038-04-30")),
            ("Six months after our son was born we moved.", life("2018-08-01", "2018-08-31")),
            ("The month we got married was hot.", life("2015-06-01", "2015-06-30")),
            ("We slept little the month our son was born.", life("2018-02-01", "2018-02-28")),
        ], lived)
    }

    @Test func countedYearsFromAnEventAreTheCalendarYear() {
        rows([
            ("We bought the boat 2 years after we got married.", life("2017-01-01", "2017-12-31")),
            ("We rented a flat a year before our wedding.", life("2014-01-01", "2014-12-31")),
            ("I wrote the book 2 years after I retired.", life("2040-01-01", "2040-12-31")),
            ("We moved the year after we got married.", life("2016-01-01", "2016-12-31")),
            ("We moved the year before we got married.", life("2014-01-01", "2014-12-31")),
        ], lived)
    }

    @Test func aShortUnitBeforeAnEventIsNeverAYear() {
        for sentence in [
            "1mo after we got married", "1 mo after we got married", "2mos after our wedding", "a mo after we got married",
            "1yr after we got married", "2y after we got married", "6mths before our wedding",
        ] {
            let got = ruled(sentence, lived)
            #expect(got.hasPrefix("ask:"), "\(sentence) → \(got)")
        }
    }

    @Test func anEventNotInTheContextIsNamed() {
        rows([
            ("We painted the door after we got married.", "ask:needsAnchor:wedding"),
            ("I took up pottery before I retired.", "ask:needsAnchor:retirement"),
            ("We slept little the year our son was born.", "ask:needsAnchor:childbirth"),
        ])
    }

    @Test func fromToSinceAndUntil() {
        rows([
            ("We travelled from May 3, 2019 to May 8, 2019.", stated("2019-05-03", "2019-05-08")),
            ("We farmed there from 2018 to 2019.", stated("2018-01-01", "2019-12-31")),
            ("We worked from May 2019 to August 2019.", stated("2019-05-01", "2019-08-31")),
            ("We have kept hens since 2019.", stated("2019-01-01", "2019-12-31")),
            ("We have kept hens since May 2019.", stated("2019-05-01", "2019-05-31")),
            ("We kept hens until 2019.", "ask:unbounded"),
            ("We kept hens until May 2019.", "ask:unbounded"),
            ("We kept hens until last year.", "ask:unbounded"),
        ])
    }

    @Test func vagueAmountsHaveNoEdges() {
        rows([
            ("I fed the ducks a few days ago.", "ask:unbounded"), ("Recently I started pottery.", "ask:unbounded"),
            ("Back in the day we had a goat.", "ask:unbounded"), ("Someday I'll build a boat.", "ask:unbounded"),
        ])
    }

    @Test func lengthsAndOtherWordsAreNotTimes() {
        rows([
            ("We waited for 3 years.", "ask:noExpression"), ("We stayed for two weeks.", "ask:noExpression"),
            ("A 40-year-old oak fell.", "ask:noExpression"), ("May I borrow the ladder?", "ask:noExpression"),
            ("I read \"Yesterday\" again.", "ask:noExpression"), ("We had a better crop than last year.", "ask:noExpression"),
        ])
    }

    @Test func theLaterValueWins() {
        rows([
            ("We got married yesterday, no wait, last Friday.", relative("2040-10-05")),
            ("We dug it in 2019, I mean 2018.", stated("2018-01-01", "2018-12-31")),
            ("We met on May 3, 2019, make that May 4, 2019.", stated("2019-05-04")),
        ])
    }

    @Test func twoTimesForTwoThingsAreAsked() {
        rows([
            ("We planted yesterday and harvested last week.", "ask:conflict"),
            ("I sowed in 2019 and reaped in 2021.", "ask:conflict"),
            ("The cat arrived last month and the dog last year.", "ask:conflict"),
        ])
    }

    @Test func habitsAreNotTimesAndClockTimesAreIgnored() {
        rows([
            ("Every Monday I water the ferns.", "recurring"), ("We usually eat late.", "recurring"), ("I swim twice a week.", "recurring"),
            ("We ate at 7pm yesterday.", relative("2040-10-09")), ("At 8:30 yesterday the kettle broke.", relative("2040-10-09")),
            ("The bus came at 6 yesterday.", relative("2040-10-09")),
        ])
    }

    @Test func approximateTimesAreSoft() {
        rows([
            ("We moved around May 2019.", "2019-05-01..2019-05-31 absolute soft"),
            ("We moved about 3 years ago.", "2037-01-01..2037-12-31 relative soft"),
            ("We moved sometime in 2019.", "2019-01-01..2019-12-31 absolute soft"),
        ])
    }
}
