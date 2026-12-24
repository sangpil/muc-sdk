import Foundation
import Observation
import Phrases
import Testing

private let both = ProjectLanguages(base: .korean, shipping: [.korean, .english])
private let waiting = ProjectLanguages(base: .korean, shipping: [.korean], preparing: [.english])
private let japanese = LanguageCode(rawValue: "ja")

struct LanguageChoiceTests {
    @Test func theDeviceOrderDecides() {
        #expect(CurrentLanguage.resolve(.system, of: both, device: ["en-KR", "ko-KR"]) == .english)
        #expect(CurrentLanguage.resolve(.system, of: both, device: ["ko-KR", "en-KR"]) == .korean)
        #expect(CurrentLanguage.resolve(.system, of: both, device: ["fr-FR", "ko-KR"]) == .korean)
    }

    @Test func noSharedLanguageMeansEnglishThenTheBase() {
        #expect(CurrentLanguage.resolve(.system, of: both, device: ["fr-FR"]) == .english)
        #expect(CurrentLanguage.resolve(.system, of: both, device: []) == .english)
        #expect(CurrentLanguage.resolve(.system, of: waiting, device: ["fr-FR"]) == .korean)
    }

    @Test func scriptsAndRegionsAreMatched() {
        let chinese = LanguageCode(rawValue: "zh-Hant")
        let three = ProjectLanguages(base: .korean, shipping: [.korean, chinese, .english])
        #expect(CurrentLanguage.resolve(.system, of: three, device: ["zh-Hant-TW", "en-US"]) == chinese)
        #expect(CurrentLanguage.resolve(.fixed(chinese), of: three, device: ["ko-KR"]) == chinese)
    }

    /// 표지의 글자가 달라도 시스템이 같은 말로 보는 것은 맞은 것이고, 글자 갈래가 다른 것은 맞지 않은 것이다.
    @Test func theSystemDecidesWhatMatches() {
        let shipped = ProjectLanguages(base: .korean, shipping: ["ko", "zh-Hant", "no", "en"].map(LanguageCode.init(rawValue:)))
        for (device, want) in [("yue-Hant-HK", "zh-Hant"), ("nb-NO", "no"), ("ko_KR", "ko"), ("zh-Hans-CN", "en"), ("xx", "en"), ("", "en")] {
            #expect(CurrentLanguage.resolve(.system, of: shipped, device: [device]).rawValue == want, "\(device)")
        }
        #expect(CurrentLanguage.resolve(.system, of: shipped, device: ["zh-Hans-CN", "ko-KR"]) == .korean)
    }

    @Test func aFixedLanguageWinsWhenItShips() {
        #expect(CurrentLanguage.resolve(.fixed(.english), of: both, device: ["ko-KR"]) == .english)
        #expect(CurrentLanguage.resolve(.fixed(japanese), of: both, device: ["ko-KR"]) == .korean)
    }

    @Test func aPreparingLanguageOpensOnlyByHand() {
        #expect(CurrentLanguage.resolve(.fixed(.english), of: waiting, device: ["en-US"]) == .korean)
        #expect(CurrentLanguage.resolve(.system, of: waiting, device: ["en-US"]) == .korean)
        let opened = waiting.opening(.english)
        #expect(CurrentLanguage.resolve(.fixed(.english), of: opened, device: ["ko-KR"]) == .english)
        #expect(opened.shipping == [.korean, .english] && opened.preparing.isEmpty)
        #expect(waiting.opening(japanese) == waiting && both.opening(.english) == both)
    }

    @Test func theBaseAlwaysShips() {
        let odd = ProjectLanguages(base: .korean, shipping: [.english, .english], preparing: [.english, japanese, japanese])
        #expect(odd.shipping == [.korean, .english] && odd.preparing == [japanese])
        #expect(ProjectLanguages(base: .korean, shipping: [.english, .korean]).shipping == [.english, .korean])
    }

    @Test func choicesAreStoredAsText() {
        for choice in [LanguageChoice.system, .fixed(.korean), .fixed(.english), .fixed(japanese)] { #expect(LanguageChoice(stored: choice.stored) == choice) }
        #expect(LanguageChoice.system.stored == "system" && LanguageChoice.fixed(.english).stored == "en")
        #expect(LanguageChoice(stored: nil) == .system && LanguageChoice(stored: "") == .system)
    }

    @Test func codesAreOpenAndCodeAsText() throws {
        #expect(LanguageCode.known == [.korean, .english])
        #expect(try JSONEncoder().encode([LanguageCode.korean, japanese]) == Data(#"["ko","ja"]"#.utf8))
        #expect(try JSONDecoder().decode([LanguageCode].self, from: Data(#"["en","xx"]"#.utf8)) == [.english, LanguageCode(rawValue: "xx")])
    }
}

/// 지금 언어는 프로세스에 하나다 — 이 묶음만 그것을 바꾸고, 다른 시험은 `override` 로 읽는다.
@Suite(.serialized) struct CurrentLanguageTests {
    private static func restore() { CurrentLanguage.shared.use(.fixed(.korean), of: both, device: ["ko-KR"]) }

    @Test func aReaderIsToldOnlyWhenTheLanguageChanges() {
        defer { Self.restore() }
        CurrentLanguage.shared.use(.fixed(.korean), of: both, device: ["ko-KR"])
        let told = Told()
        let before = withObservationTracking { phrase(.Garden.title) } onChange: { told.raise() }
        CurrentLanguage.shared.use(.fixed(.korean), of: both, device: ["en-US"])
        CurrentLanguage.shared.use(.system, of: both, device: ["ko-KR"])
        #expect(before == "정원" && !told.raised, "같은 언어를 다시 골랐는데 화면에 알렸다")
        CurrentLanguage.shared.use(.fixed(.english), of: both, device: ["ko-KR"])
        #expect(told.raised && phrase(.Garden.title) == "Garden")
    }

    /// 바탕 언어로 떨어진 글은 바탕 언어가 바뀔 때도 다시 그려진다.
    @Test func aReaderThatFellToTheBaseIsToldWhenTheBaseChanges() {
        defer { Self.restore() }
        CurrentLanguage.shared.use(.fixed(.english), of: both, device: ["ko-KR"])
        let told = Told(), untouched = Told()
        let fell = withObservationTracking { phrase(.Garden.onlyBase) } onChange: { told.raise() }
        let own = withObservationTracking { phrase(.Garden.title) } onChange: { untouched.raise() }
        CurrentLanguage.shared.use(.fixed(.english), of: ProjectLanguages(base: .english, shipping: [.english]), device: ["ko-KR"])
        #expect(fell == "옮기지 않은 글" && own == "Garden" && told.raised && !untouched.raised)
        #expect(CurrentLanguage.base == .english && CurrentLanguage.code == .english)
    }

    @Test func anOverrideDoesNotFollowTheScreen() {
        defer { Self.restore() }
        CurrentLanguage.shared.use(.fixed(.korean), of: both, device: ["ko-KR"])
        let told = Told()
        let read = withObservationTracking { CurrentLanguage.$override.withValue(.english) { phrase(.Garden.title) } } onChange: { told.raise() }
        CurrentLanguage.shared.use(.fixed(.english), of: both, device: ["ko-KR"])
        #expect(read == "Garden" && !told.raised)
        #expect(CurrentLanguage.$override.withValue(.korean) { CurrentLanguage.code } == .korean && CurrentLanguage.code == .english)
    }
}

final class Told: @unchecked Sendable {
    private let lock = NSLock()
    private var value = false
    func raise() { lock.withLock { value = true } }
    var raised: Bool { lock.withLock { value } }
}
