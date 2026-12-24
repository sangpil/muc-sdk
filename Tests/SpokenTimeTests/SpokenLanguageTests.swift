import Foundation
import Testing
@testable import SpokenTime

// 문장의 언어 — 한국어의 답은 언어를 받지 않는 함수와 같고, 읽을 줄 모르는 언어는 「때를 말하지 않음」과 다른 답이다.

@Suite struct SpokenLanguageTests {
    static let sentences = [
        "어제 연못을 팠다", "3년 전에 배웠다", "작년 가을에 심었다", "2039년 5월 3일부터 8일까지 걸었다", "5월 3일~8일 걸었다", "반년 동안 배웠다", "2039년에 반년 동안 배웠다", "10월 5일부터 지금까지 가꾼다",
        "2박 3일 다녀왔다", "스무 살 때 심었다", "결혼하고 두 달 뒤에 심었다", "예전에 심었다", "매주 물을 준다", "점심을 먹었다", "다음 달에 심을 거야", "90년대에 심었다", "",
    ]
    static let unread = ["", "-", "k", "kor", "korean", "x-ko", "zz", "zz-KR"]
    let now = day("2040-10-10")

    /// 다섯 함수 모두 — 언어를 받지 않는 함수와 한국어 표지로 부른 답이 같다.
    @Test(arguments: ["ko", "ko-KR", "KO_kr"])
    func koreanIsTheDefault(language: String) {
        for sentence in Self.sentences {
            for direction in SpokenReading.Direction.allCases {
                let context = contexts["full"]!
                #expect(SpokenReading.read(sentence, language: language, now: now, zone: zone, context: context, direction: direction)
                    == SpokenReading.read(sentence, now: now, zone: zone, context: context, direction: direction), "\(sentence)")
                let start = SpokenReading.day(sentence, now: now, zone: zone, direction: direction)
                #expect(SpokenReading.day(sentence, language: language, now: now, zone: zone, direction: direction) == start, "\(sentence)")
                #expect(SpokenReading.end(sentence, language: language, start: start, now: now, zone: zone, direction: direction)
                    == SpokenReading.end(sentence, start: start, now: now, zone: zone, direction: direction), "\(sentence)")
                #expect(SpokenReading.ending(sentence, language: language, start: start, now: now, zone: zone, direction: direction)
                    == SpokenReading.ending(sentence, start: start, now: now, zone: zone, direction: direction), "\(sentence)")
            }
            #expect(SpokenReading.hasSpanSignal(sentence, language: language) == SpokenReading.hasSpanSignal(sentence), "\(sentence)")
        }
    }

    /// 읽을 줄 모르는 언어 — 문장이 때를 말했든 아니든 까닭은 하나다 · 나머지 넷은 비운다.
    @Test(arguments: unread)
    func unreadLanguage(language: String) {
        let start = SpokenReading.Day(year: 2039, month: 5, day: 3, precision: .exact, zone: zone)
        for sentence in Self.sentences {
            let reading = SpokenReading.read(sentence, language: language, now: now, zone: zone)
            guard case .ask(let ask) = reading else { Issue.record("묻기가 아니다 — \(sentence)"); continue }
            #expect(ask.reason == .unreadLanguage && ask.rule == "none" && ask.anchorKey == nil && ask.candidates.isEmpty && ask.direction == nil)
            #expect(SpokenReading.day(sentence, language: language, now: now, zone: zone) == nil)
            #expect(SpokenReading.end(sentence, language: language, start: start, now: now, zone: zone) == nil)
            #expect(SpokenReading.ending(sentence, language: language, start: start, now: now, zone: zone) == nil)
            #expect(!SpokenReading.hasSpanSignal(sentence, language: language))
        }
    }

    /// 「때를 말하지 않음」과 「읽을 줄 모름」은 다른 까닭이고, 까닭은 글자 그대로 실렸다 돌아온다.
    @Test func unreadIsNotSilence() throws {
        guard case .ask(let silent) = SpokenReading.read("점심을 먹었다", language: "ko", now: now, zone: zone),
              case .ask(let unread) = SpokenReading.read("점심을 먹었다", language: "zz", now: now, zone: zone) else { Issue.record("묻기가 아니다"); return }
        #expect(silent.reason == .noExpression && unread.reason == .unreadLanguage)
        let data = try JSONEncoder().encode(unread)
        #expect(String(decoding: data, as: UTF8.self).contains("\"unreadLanguage\""))
        #expect(try JSONDecoder().decode(SpokenReading.Ask.self, from: data) == unread)
    }

    /// 읽는 언어 — 언어를 더하는 자리는 등록부의 한 줄이다.
    @Test func readers() { #expect(TimeReaders.all.languages == ["ko", "en"]) }
}
