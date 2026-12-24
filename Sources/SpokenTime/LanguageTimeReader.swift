import Foundation
import SpokenBase

/// 한 언어의 때 읽개 — `SpokenReading` 의 공개 함수 다섯이 하는 일을 그 언어의 낱말로 한다.
/// 결과 형의 뜻은 언어와 무관하다: 날은 기준 시간대의 정오 · 앵커는 구간의 첫 날 · 정밀도는 구간의 폭 · 정하지 못하면 지어내지 않고 묻는다.
protocol LanguageTimeReader: Sendable {
    func read(_ sentence: String, now: Date, zone: TimeZone, context: SpokenReading.Context, direction: SpokenReading.Direction) -> SpokenReading
    func day(_ sentence: String, now: Date, zone: TimeZone, direction: SpokenReading.Direction) -> SpokenReading.Day?
    func end(_ sentence: String, start: SpokenReading.Day?, now: Date, zone: TimeZone, direction: SpokenReading.Direction) -> SpokenReading.Day?
    func ending(_ sentence: String, start: SpokenReading.Day?, now: Date, zone: TimeZone, direction: SpokenReading.Direction) -> SpokenReading.Ending?
    func hasSpanSignal(_ sentence: String) -> Bool
}

/// 언어 → 때 읽개의 등록부 — 언어를 더하는 자리는 `all` 의 한 줄이다. 읽개는 제 언어의 낱말 자원을 스스로 든다.
enum TimeReaders {
    /// 언어를 받지 않는 함수가 읽는 언어.
    static let korean = "ko"
    static let all = LanguageReaders<any LanguageTimeReader>([
        (korean, KoreanTimeReader()),
        ("en", EnglishTimeReader()),
    ])
}
