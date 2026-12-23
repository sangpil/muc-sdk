import Foundation
import SpokenBase

// 말한 끝 읽기 — `resolveEnd`(말한 끝 날 · 「N박」)에 끝 날 없이 말한 기간 둘을 더한다.
//   「…부터 지금까지」 = 끝은 기준 시각의 날(낱말 표 `nowWords`) · 「반년 동안 · 한 달 동안 · 3일 동안」 = 시작에서 그 길이가 지난 마지막 날 = 시작 + 길이 − 1일
//   (「3박 4일」이 시작 + 3일 · 「3일부터 5일까지」가 5일인 것과 같은 끝 — 끝 날은 기간 안의 마지막 날이다).
//   길이 셈은 년 · 월 · 일끼리 한다(틈도 겹침도 없는 달력 `SpanReader.D` — 시간대 · 서머타임이 날을 흔들지 않고, 날은 기준 시간대의 정오로 세운다) ·
//   달 · 해 더하기는 시작의 날에서 하루를 뺀 날을 그 달에 놓고, 그 달에 그날이 없으면 그 달의 마지막 날이다(1월 31일 + 1달 = 2월 28일 ⟂ 29일 · 2월 29일 + 1년 = 2월 28일 ·
//   1일 시작이면 그 앞 달의 마지막 날 · 12월 31일 + 2달 = 2월 29일 ⟂ 28일).
//   끝 날의 정밀도는 시작의 것을 그대로 쓴다(말한 길이가 시작보다 곱게 만들지 않는다) · 한 해 넘는 시기(`period`)가 시작이면 길이를 셈하지 않는다.
//   지어내지 않는다: 시작이 없는 길이 · 길이가 둘 이상 · 겹친 길이(「1년 6개월 동안」 · 「1년하고 6개월 동안」) · 고름 · 범위(「3일이나 5일」 · 「3일에서 5일」) · 달력에 없는 시작 · 수 없는 길이(「몇 달 · 한동안」) · 이미 끝을 말했으나 못 읽는 글(「…부터 …까지」) · 「N박」 곁의 길이 ·
//   기준 날이 시작보다 앞선 「지금까지」는 nil 이다.

extension DayReader {
    func resolveEnding(_ text: String, start: SpokenReading.Day?, now: Date, future: Bool, counted: SpanReader? = nil) -> SpokenReading.Ending? {
        if let s = start, !DayReader.inCalendar(s) { return nil }
        if let stated = statedEnd(text, start: start, now: now, future: future, counted: counted) {
            return SpokenReading.Ending(day: stated.day, basis: stated.nights ? .length : .said)
        }
        let p = words.patterns, reader = counted ?? SpanReader(zone: zone, words: words, direction: future ? .future : .past)
        let spaced = reader.settled(text, now: now), t = Rx.strip(spaced)
        if let named = Rx.groups(t, p.fromUntil)?.first {
            guard words.nowWords.contains(named) else { return nil }
            let today = make(now, .exact)
            if let s = start, (s.year, s.month, s.day) > (today.year, today.month, today.day) { return nil }
            return SpokenReading.Ending(day: today, basis: .now)
        }
        guard !Rx.has(t, p.nights), let s = start else { return nil }
        return lengthEnd(spaced, start: s).map { SpokenReading.Ending(day: $0, basis: .length) }
    }

    /// 말한 길이가 지난 마지막 날 — 길이가 하나이고 시작이 점일 때만(`period` · 흐린 길이는 nil).
    func lengthEnd(_ spaced: String, start s: SpokenReading.Day) -> SpokenReading.Day? {
        let p = words.patterns
        guard s.precision != .period, words.may("length", spaced) else { return nil }
        let text = Rx.oneSpace(spaced)
        guard Rx.all(text, p.length).count == 1, let m = Rx.first(text, p.length) else { return nil }
        let before = String(text[..<m.range.lowerBound])
        guard !Rx.has(before, p.lengthLead) else { return nil }
        let g = m.g
        var months = 0, days = 0
        if !g[0].isEmpty { months = 6 }
        else if let d = words.nativeDays.first(where: { $0.word == g[1] }) { days = d.value }
        else {
            let unit = g[3].isEmpty ? g[5] : g[3], number = g[3].isEmpty ? g[4] : g[2]
            guard let n = words.number(number), n > 0 else { return nil }
            if unit == words.dayUnit {
                guard !Rx.has(before, p.lengthDateLead) else { return nil }   // 「5월 3일, 8일 동안」 = 날짜 나열
                days = n
            }
            else if words.weekUnits.contains(unit) { days = 7 * n }
            else if words.monthUnits.contains(unit) { months = n }
            else { months = 12 * n }
        }
        let first = SpanReader.D(s.year, s.month, s.day)
        let last: SpanReader.D
        if months > 0 {
            let after = first.adding(.month, months)
            last = first.d == 1 ? after.adding(.day, -1) : SpanReader.D(after.y, after.m, min(first.d - 1, SpanReader.D.last(after.y, after.m).d))
        } else {
            last = first.adding(.day, days - 1)
        }
        return make(noon(last.y, last.m, last.d), s.precision)
    }
}
