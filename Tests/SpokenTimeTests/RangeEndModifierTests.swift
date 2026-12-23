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
    return [read, start?.text ?? "-", end?.text ?? "-", ending.map { "\($0.day.text) \($0.basis)" } ?? "-"]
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
        #expect(answers("2080년부터 내 생일인 5월 6일까지")[2] == "2080-05-06")
        #expect(answers("2080년 3월 2일부터 내 생일인 9일까지") == answers("2080년 3월 2일부터 9일까지"))
    }

    /// 끝 날 앞의 말이 해나 달을 정하면 시작에서 잇지 않는다.
    @Test(arguments: ["다음", "지난", "이번", "오는", "올", "다음 해", "이듬해", "작년", "내년", "3년 뒤인", "결혼하고 세 달 뒤인", "지난달"])
    func wordsThatSetTheYearStay(_ words: String) {
        #expect(answers("2080년부터 \(words) 5월 6일까지")[2] != "2080-05-06", "\(words)")
    }

    /// 「그해 · 이듬해」의 끝은 시작의 해에서 센다.
    @Test(arguments: [
        ("2080년부터 그해 5월까지", "2080-05-01"), ("2080년부터 같은 해 5월까지", "2080-05-01"), ("2080년 3월 2일부터 그해 6월 6일까지", "2080-06-06"),
        ("2080년 3월부터 이듬해 2월까지", "2081-02-01"), ("2080년부터 다음 해 5월까지", "2081-05-01"), ("2080년부터 이듬해까지", "2081-01-01"), ("2080년 9월부터 이듬해 봄까지", "2081-03-01"),
    ])
    func aNamedYearCountsFromTheStart(_ sentence: String, _ end: String) {
        #expect(answers(sentence)[2] == end, "\(sentence)")
    }
}
