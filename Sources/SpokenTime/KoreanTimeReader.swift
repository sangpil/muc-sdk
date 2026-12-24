import Foundation
import SpokenBase

/// 한국어의 때 읽개 — 낱말 · 꼴은 `Resources/words.json`. 읽는 차례와 규칙은 `SpokenReading.swift` 머리에 있다.
struct KoreanTimeReader: LanguageTimeReader {
    func read(_ sentence: String, now: Date, zone: TimeZone, context: SpokenReading.Context, direction: SpokenReading.Direction) -> SpokenReading {
        var reader = SpanReader(zone: zone, words: .shared, direction: direction)
        let sentence = Hangul.composed(sentence)
        reader.renamed = DayReader.renamed(sentence, words: .shared)
        let text = DayReader.masked(sentence, words: .shared) { reader.countFromEvents($0, now: now, context: context) }
        return reader.read(text, now: now, context: context)
    }

    func day(_ sentence: String, now: Date, zone: TimeZone, direction: SpokenReading.Direction) -> SpokenReading.Day? {
        var reader = SpanReader(zone: zone, words: .shared, direction: direction)
        let text = DayReader.masked(Hangul.composed(sentence), words: .shared) { reader.countFromEvents($0, now: now, context: .empty) }
        return reader.storedDay(text, now: now)
    }

    func end(_ sentence: String, start: SpokenReading.Day?, now: Date, zone: TimeZone, direction: SpokenReading.Direction) -> SpokenReading.Day? {
        let read = endText(sentence, now: now, zone: zone, direction: direction)
        return DayReader(zone: zone, words: .shared).resolveEnd(read.text, start: start, now: now, future: direction == .future, counted: read.counted)
    }

    func ending(_ sentence: String, start: SpokenReading.Day?, now: Date, zone: TimeZone, direction: SpokenReading.Direction) -> SpokenReading.Ending? {
        let read = endText(sentence, now: now, zone: zone, direction: direction)
        return DayReader(zone: zone, words: .shared).resolveEnding(read.text, start: start, now: now, future: direction == .future, counted: read.counted)
    }

    func hasSpanSignal(_ sentence: String) -> Bool {
        DayReader.spanSignal(DayReader.masked(Hangul.composed(sentence), words: .shared), words: .shared)
    }

    /// 끝 날 손이 읽는 글 — 「A부터 B까지」의 B 가 앞 사건에서 센 때면 센 토막을 자리표로 바꾼 글과 그 답을 든 손(`day` 와 같은 셈 · 빈 맥락) · 그 밖은 말한 글 그대로.
    private func endText(_ sentence: String, now: Date, zone: TimeZone, direction: SpokenReading.Direction) -> (text: String, counted: SpanReader?) {
        var reader = SpanReader(zone: zone, words: .shared, direction: direction)
        let sentence = Hangul.composed(sentence)
        let marked = DayReader.masked(sentence, words: .shared) { reader.countFromEvents($0, now: now, context: .empty) }
        return reader.endsCounted(marked) ? (marked, reader) : (DayReader.masked(sentence, words: .shared), nil)
    }
}
