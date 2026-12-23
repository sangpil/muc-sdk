import Foundation
import Testing
@testable import SpokenTime

// 구간의 끝 — 끝 날 앞에 꾸밈말이 있어도 해 · 달을 시작에서 잇는다. 꾸밈말을 뺀 문장과 같은 답이다.
// 기준 날 2096-10-10 · 시간대 UTC+9 고정 오프셋 · 날은 합성 값.

private let now = day("2096-10-10")

/// 읽음 · 첫 날 · 끝 날 — 낸 글(`phrase`)은 꾸밈말이 든 채라 견주지 않는다.
private func answers(_ sentence: String) -> [String] {
    let read: String
    switch SpokenReading.read(sentence, now: now, zone: zone) {
    case .span(let s): read = "\(s.from) \(s.to) \(s.anchor) \(s.precision) \(s.rule) \(s.soft)"
    case let other: read = "\(other)"
    }
    let start = SpokenReading.day(sentence, now: now, zone: zone)
    let end = SpokenReading.end(sentence, start: start, now: now, zone: zone)
    let ending = SpokenReading.ending(sentence, start: start, now: now, zone: zone)
    let shown = { (d: SpokenReading.Day) in "\(d.text) \(d.precision.rawValue)" }
    return [read, start.map(shown) ?? "-", end.map(shown) ?? "-", ending.map { "\(shown($0.day)) \($0.basis.rawValue)" } ?? "-"]
}

/// 구간 읽음의 첫 날 · 끝 날(구간이 아니면 읽음 그대로).
private func span(_ sentence: String) -> String {
    switch SpokenReading.read(sentence, now: now, zone: zone) {
    case .span(let s): "\(text(s.from))..\(text(s.to))"
    case let other: "\(other)"
    }
}

@Suite struct RangeEndModifierTests {
    @Test(arguments: ["2080년부터", "2080년 3월부터", "2080년 3월 2일부터", "2086년 5월 1일부터"],
          ["내 생일인", "우리 결혼기념일인", "처음 만난", "기다리던", "약속한", "떠날", "생일인 바로", "어린이날인"])
    func aModifiedEndReadsAsThePlainEnd(_ start: String, _ modifier: String) {
        for end in ["5월 6일까지", "5월까지", "5월 6일까지 살았다"] {
            let modified = "\(start) \(modifier) \(end)"
            #expect(answers(modified) == answers("\(start) \(end)"), "\(modified) → \(answers(modified))")
        }
    }

    @Test func theEndTakesTheStartYear() {
        #expect(answers("2080년부터 내 생일인 5월 6일까지")[2] == "2080-05-06 exact")
        #expect(answers("2080년 3월 2일부터 내 생일인 9일까지") == answers("2080년 3월 2일부터 9일까지"))
    }

    /// 끝 날 앞의 말이 해나 달을 정하면 시작의 해를 그대로 잇지 않는다.
    @Test(arguments: [
        ("다음", "2097"), ("지난", "2096"), ("이번", "2096"), ("오는", "2097"), ("올", "2096"), ("다음 해", "2081"), ("이듬해", "2081"),
        ("작년", "2095"), ("내년", "2097"), ("3년 뒤인", "2096"), ("결혼하고 세 달 뒤인", "2096"), ("지난달", "2096"),
    ])
    func wordsThatSetTheYearStay(_ words: String, _ year: String) {
        #expect(answers("2080년부터 \(words) 5월 6일까지")[2] == "\(year)-05-06 exact", "\(words)")
    }

    /// 「그해 · 이듬해」의 끝은 시작의 해에서 센다.
    @Test(arguments: [
        ("2080년부터 그해 5월까지", "2080-05-01 month"), ("2080년부터 같은 해 5월까지", "2080-05-01 month"), ("2080년 3월 2일부터 그해 6월 6일까지", "2080-06-06 exact"),
        ("2080년 3월부터 이듬해 2월까지", "2081-02-01 month"), ("2080년부터 다음 해 5월까지", "2081-05-01 month"), ("2080년부터 이듬해까지", "2081-01-01 year"),
        ("2080년 9월부터 이듬해 봄까지", "2081-03-01 circa"), ("0098년부터 이듬해 5월까지", "0099-05-01 month"),
    ])
    func aNamedYearCountsFromTheStart(_ sentence: String, _ end: String) {
        #expect(answers(sentence)[2] == end, "\(sentence)")
    }

    /// 날 뒤에 거리 낱말이 서면 앞말은 센 기준이다 — 걷지 않고 끝 말 그대로 읽는다.
    @Test(arguments: ["내 생일 3일 뒤", "내 생일 3일 전", "그날 3일 동안"])
    func aCountedEndKeepsItsLead(_ end: String) {
        let alone = SpokenReading.day(end, now: now, zone: zone).map { "\($0.text) \($0.precision.rawValue)" } ?? "-"
        #expect(answers("2080년 3월 1일부터 \(end)까지")[2] == alone, "\(end) → \(alone)")
    }

    /// 시작의 해에서 센 끝의 `phrase` 는 말한 낱말을 담고 때가 아닌 뒷말은 담지 않는다.
    @Test func aNamedYearPhraseKeepsTheSaidWord() {
        guard case .span(let s) = SpokenReading.read("2080년 3월부터 그해 5월 6일에 돌아오기까지", now: now, zone: zone) else {
            Issue.record("구간이 아니다")
            return
        }
        #expect(s.phrase == "2080년3월부터그해5월6일까지")
    }

    /// 끝의 「초 · 중순 · 말」은 끝 날에 실린다 — 물결로 이은 끝도 같다.
    @Test(arguments: [
        ("2080년 3월부터 5월 초까지", "2080-03-01..2080-05-10"), ("2080년 3월부터 약속한 5월 중순까지", "2080-03-01..2080-05-20"),
        ("2080년 3월부터 5월 말까지", "2080-03-01..2080-05-31"), ("2080년 3월 2일~6월 초", "2080-03-02..2080-06-10"),
        ("2080년 3월 2일~6월 중순", "2080-03-02..2080-06-20"), ("2080년 11월부터 2월 초까지", "2080-11-01..2081-02-10"),
        ("2080년 5월 20일부터 5월 초까지", "2080-05-20..2081-05-10"), ("2080년 5월 25일부터 5월 중순까지", "2080-05-25..2081-05-20"),
        ("2080년 5월 20일~5월 초", "2080-05-20..2081-05-10"), ("2080년 5월 20일부터 5월까지", "2080-05-20..2080-05-31"),
    ])
    func thePartOfTheMonthReachesTheEnd(_ sentence: String, _ expect: String) {
        #expect(span(sentence) == expect, "\(sentence)")
    }

    /// 시작보다 앞서 끝나는 달의 토막은 끝 날도 이듬해다.
    @Test func aPartThatEndsBeforeTheStartIsNextYear() {
        let sentence = "2080년 5월 20일부터 5월 초까지"
        let start = SpokenReading.day(sentence, now: now, zone: zone)
        #expect(SpokenReading.end(sentence, start: start, now: now, zone: zone)?.text == "2081-05-01")
    }

    /// 거리 낱말의 첫 글자로 시작하는 이름씨(간담회)는 거리가 아니다.
    @Test(arguments: ["간담회", "전시회", "후원회", "만찬"])
    func aNounStartingLikeADistanceWordKeepsTheEnd(_ noun: String) {
        #expect(span("2080년 3월 1일부터 약속한 6일 \(noun)가 끝날 때까지") == "2080-03-01..2080-03-06")
    }

    /// 달력에 없는 달 · 날은 날이 아니다 — 달이 맞으면 그 달 · 아니면 시작만 · 그 달에 없는 날(2월 30일)은 달력이 굴린다.
    @Test(arguments: [
        ("2080년부터 99월 1일까지", "2080-01-01..2080-12-31"), ("2080년부터 약속한 99월 1일까지", "2080-01-01..2080-12-31"),
        ("2080년 3월부터 5월 99일까지", "2080-03-01..2080-05-31"), ("2080년 3월부터 약속한 5월 0일까지", "2080-03-01..2080-05-31"),
        ("2080년 3월부터 5월 6까지", "2080-03-01..2080-05-31"), ("2080년 99월 1일", "2080-01-01..2080-12-31"),
        ("2080년 2월 30일", "2080-03-01..2080-03-01"), ("2080년부터 2월 30일까지", "2080-01-01..2080-03-01"),
        ("2080년 5월부터 매달 32일에 모였다", "2080-05-01..2080-05-31"),
    ])
    func daysOutsideTheCalendar(_ sentence: String, _ expect: String) {
        #expect(span(sentence) == expect, "\(sentence)")
    }
}
