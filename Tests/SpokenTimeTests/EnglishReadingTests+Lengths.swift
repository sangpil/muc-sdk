import Foundation
import Testing
@testable import SpokenTime

// 영어 — 날과 길이가 갈리는 「… from today」 · 이름이 된 요일 · 빈칸의 수 · 거듭 고친 말.

extension EnglishReadingTests {
    /// 「three days from today」는 그 날이다 — 오늘부터의 길이(「for the next three days from today」)이거나 마감이면 날을 내지 않는다.
    @Test func lengthsFromToday() {
        expect([
            ("The party is three days from today.", exactly("2040-10-13")),
            ("We leave exactly three days from today.", exactly("2040-10-13")),
            ("We leave in exactly two weeks from today.", exactly("2040-10-24")),
            ("The wedding is three weeks from now.", exactly("2040-10-31")),
            ("I'm on leave for the next three days from today.", "ask:conflict"),
            ("We have exactly three days from today to finish.", "ask:conflict"),
            ("We have roughly two weeks from today.", "ask:conflict"),
            ("We need at least two full weeks from today.", "ask:conflict"),
            ("The sale runs over the next three weeks from today.", "ask:conflict"),
            ("The sale lasts three days from today.", "ask:conflict"),
            ("We're camping for three days from today.", "ask:conflict"),
            ("The surgery is scheduled for two weeks from today.", "ask:conflict"),
            ("We booked it for about a week from today.", "ask:conflict"),
            ("Within exactly two weeks from now we move.", "ask:unbounded"),
        ])
    }

    /// 이름 · 답 · 주제로 말한 요일은 때가 아니다 — 일이 있는 요일이면 다가올 그 날이다.
    @Test func weekdaysThatAreNames() {
        for s in ["The keyword is Friday.", "The password is Friday.", "The answer is Friday.", "My username is Friday.", "The dog's name is Friday.", "The theme is Sunday.", "The keyword was Monday.", "Her nickname was Friday.", "The answer to the riddle is Friday.", "The name of my cat is Friday."] {
            #expect(english(s, direction: .future) == "ask:noExpression", "\(s)")
        }
        for (s, d) in [("Rent is due Friday.", "2040-10-12"), ("The code review is Friday.", "2040-10-12"), ("The title game is Friday.", "2040-10-12"), ("We leave Sunday.", "2040-10-14")] {
            #expect(english(s, direction: .future) == exactly(d), "\(s)")
        }
    }

    /// 낱말 사이를 몇 칸 띄워도 같은 글이다.
    @Test func widelySpacedText() {
        for s in ["We met last Monday.", "Three days from today we leave.", "We left after Thanksgiving on November 28, 2039.", "We met on Monday - I mean Tuesday.", "From May 3 until today I slept badly.",
                  "In the summer of 2012 we moved.", "At 25, I moved to the coast.", "The class starts Monday.", "We dug it in 2019, I mean 2018.", "I sold the pony a month ago."] {
            #expect(english(s.replacingOccurrences(of: " ", with: "  "), "born") == english(s, "born"), "\(s)")
        }
        #expect(english("We left on" + String(repeating: " ", count: 400) + "November 28, 2039.") == exactly("2039-11-28", "absolute"))
        guard case .span(let x) = SpokenReading.read("We met  10   days ago.", language: "en", now: day("2040-10-10"), zone: zone) else { Issue.record("구간이 아니다"); return }
        #expect(x.phrase == "10   days ago", "\(x.phrase)")
    }

    /// 따옴표 안의 때는 글이 아무리 길어도 이 글의 때가 아니다 — 멀리 선 말도 같은 문장이면 함께 본다.
    @Test func farApartInOneText() {
        let long = String(repeating: "the old mill and the pond and ", count: 60)
        #expect(english("She wrote “\(long)last Monday” and we left yesterday.") == exactly("2040-10-09"))
        #expect(english("We will walk past \(long)the ford in two hours.", direction: .future) == english("We will walk past the ford in two hours.", direction: .future))
        #expect(english("The shop was open from May 3, 2012, past \(long)the ford, to May 8, 2012.") == english("The shop was open from May 3, 2012, past the ford, to May 8, 2012."))
    }

    /// 거듭 고친 말은 마지막 것이다 · 이어진 두 일이면 풀이말의 때다.
    @Test func correctedMoreThanOnce() {
        expect([
            ("We left May 3, 2012, no, May 4, 2012, no, May 5, 2012.", exactly("2012-05-05", "absolute")),
            ("We met Monday, no wait, May 3, 2012.", exactly("2012-05-03", "absolute")),
            ("We dug it in 2019, I mean 2018.", "2018-01-01..2018-12-31 year absolute none"),
            ("We have lived here since 2019 and last week we painted.", "2040-10-01..2040-10-07 month relative none"),
            ("Since 2019 we have lived here, since 2020 with a cat.", "ask:conflict{2019-01-01..2019-12-31,2020-01-01..2020-12-31}"),
        ])
    }
}
