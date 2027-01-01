import Foundation
import SpokenBase

/// 한국어의 때 읽개 — 낱말 · 꼴은 `Resources/words.json`. 읽는 차례와 규칙은 `SpokenReading.swift` 머리에 있다.
struct KoreanTimeReader: LanguageTimeReader {
    func read(_ sentence: String, now: Date, zone: TimeZone, context: SpokenReading.Context, hint: TimeHint) -> SpokenReading {
        read(sentence, now: now, zone: zone, context: context, hint: hint, rangeStart: false)
    }

    /// 날 하나 — 빈 맥락의 읽음이 낸 저장 꼴(앵커 · 정밀도) · 구간이 아니면(묻기 · 되풀이) nil · 「A부터 B까지」는 A 의 저장 꼴.
    func day(_ sentence: String, now: Date, zone: TimeZone, hint: TimeHint) -> SpokenReading.Day? {
        guard case .span(let s) = read(sentence, now: now, zone: zone, context: .empty, hint: hint, rangeStart: true) else { return nil }
        return DayReader(zone: zone, words: .shared).make(s.anchor, s.precision)
    }

    func end(_ sentence: String, start: SpokenReading.Day?, now: Date, zone: TimeZone, hint: TimeHint) -> SpokenReading.Day? {
        sure(start, hint) { way in
            let (text, reader) = endText(sentence, now: now, zone: zone, hint: hint, way: way)
            return reader.day.resolveEnd(text, start: start, now: now, by: reader)
        }
    }

    func ending(_ sentence: String, start: SpokenReading.Day?, now: Date, zone: TimeZone, hint: TimeHint) -> SpokenReading.Ending? {
        sure(start, hint) { way in
            let (text, reader) = endText(sentence, now: now, zone: zone, hint: hint, way: way)
            return reader.day.resolveEnding(text, start: start, now: now, by: reader)
        }
    }

    /// 시작을 모르는 끝은 해를 스스로 고른다 — 갈래를 모르는 글에서 가까운 쪽으로 읽은 끝이 다르면 `read` 가 둘을 묻는 때라 정하지 않는다.
    private func sure<End: Equatable>(_ start: SpokenReading.Day?, _ hint: TimeHint, _ read: (YearFill?) -> End?) -> End? {
        let said = read(nil)
        guard start == nil, hint.isUnknown, said != nil else { return said }
        return read(.near) == said ? said : nil
    }

    func hasSpanSignal(_ sentence: String) -> Bool {
        var reader = SpanReader(zone: TimeZone(secondsFromGMT: 0)!, words: .shared, direction: .past)
        return DayReader.spanSignal(DayReader.masked(reader.reworded(Hangul.composed(sentence), now: nil), words: .shared), words: .shared)
    }

    /// `rangeStart` = 날 하나 읽기(「A부터 B까지」면 A 의 읽음). 갈래를 모르는 글은 기준 해로 읽은 답이 아직 오지 않은 때면 가까운 쪽으로 한 번 더 읽고, 지난 것이 더 가까우면 함께 묻는다.
    ///   날 둘을 이은 말(「12월 3일이랑 12월 10일에」)처럼 이미 묻는 글도 그 후보들의 지난 것을 함께 싣는다.
    private func read(_ sentence: String, now: Date, zone: TimeZone, context: SpokenReading.Context, hint: TimeHint, rangeStart: Bool) -> SpokenReading {
        let reading = { (way: YearFill?) -> SpokenReading in
            var reader = SpanReader(zone: zone, words: .shared, hint: hint)
            if let way { reader.year.way = way }
            let text = reader.prepared(sentence, now: now, context: context)
            return reader.read(text, now: now, context: context, rangeStart: rangeStart)
        }
        let said = reading(nil), days = DayReader(zone: zone, words: .shared), ahead = spans(said)
        guard hint.isUnknown, ahead.contains(where: { days.civil($0.to) > days.civil(now) }) else { return said }
        let past = spans(reading(.near)).filter { x in !ahead.contains { ($0.from, $0.to) == (x.from, x.to) } }
        guard let first = past.first, first.from < ahead[0].from else { return said }
        return .ask(SpokenReading.Ask(reason: .conflict, anchorKey: nil, rule: "conflict", candidates: past + ahead))
    }
    /// 읽음이 낸 때들 — 구간 하나이거나, 사건에서 세지 않은 물음의 후보들.
    private func spans(_ x: SpokenReading) -> [SpokenReading.Span] {
        switch x {
        case .span(let s): [s]
        case .ask(let a) where a.reason == .conflict && a.anchorKey == nil: a.candidates
        default: []
        }
    }

    /// 끝 날 손이 읽는 글과 그 손 — 「A부터 B까지」의 B 가 앞 사건에서 센 때면 센 토막을 자리표로 바꾼 글과 그 답을 든 손(`day` 와 같은 셈 · 빈 맥락) · 그 밖은 말한 글 그대로.
    private func endText(_ sentence: String, now: Date, zone: TimeZone, hint: TimeHint, way: YearFill?) -> (text: String, reader: SpanReader) {
        var reader = SpanReader(zone: zone, words: .shared, hint: hint)
        if let way { reader.year.way = way }
        let said = reader.reworded(Hangul.composed(sentence), now: now)
        reader.settleYears(said, now: now)
        let marked = DayReader.masked(said, words: .shared) { reader.countFromEvents($0, now: now, context: .empty) }
        if reader.endsCounted(marked) { return (marked, reader) }
        reader.counted = []
        return (DayReader.masked(said, words: .shared), reader)
    }
}

extension SpanReader {
    /// 읽을 글 — 다르게 적은 때를 바꾸고(`reworded`) 때가 아닌 것을 가리며(`DayReader.masked`) 앞 사건에서 센 때를 센(`countFromEvents`) 글. 바꾼 낱말 · 때마다의 해 고르기 · 센 답은 이 손에 든다.
    mutating func prepared(_ sentence: String, now: Date, context: SpokenReading.Context) -> String {
        let said = reworded(Hangul.composed(sentence), now: now)
        settleYears(said, now: now)
        return DayReader.masked(said, words: words) { countFromEvents($0, now: now, context: context) }
    }
}
