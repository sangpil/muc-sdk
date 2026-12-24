import Foundation
import Observation
import Phrases
import Testing

private let both = ProjectLanguages(base: .korean, shipping: [.korean, .english])
private let waiting = ProjectLanguages(base: .korean, shipping: [.korean], preparing: [.english])
private let onlyEnglish = ProjectLanguages(base: .english, shipping: [.english])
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
        let american = LanguageCode(rawValue: "en-US")
        #expect(CurrentLanguage.resolve(.system, of: ProjectLanguages(base: .korean, shipping: [.korean, american]), device: ["fr-FR"]) == american)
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
        let wordless = LanguageCode(rawValue: "zxx")
        #expect(CurrentLanguage.resolve(.system, of: ProjectLanguages(base: .korean, shipping: [.korean, wordless]), device: ["zxx"]) == wordless)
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

#if compiler(>=6.2)
/// 바탕 언어를 바꾸는 시험 — `override` 는 바탕 언어를 가리지 않으므로, 나란한 시험에 닿지 않게 저마다 다른 프로세스에서 돈다.
struct BaseLanguageTests {
    /// 바탕 언어로 떨어진 글은 바탕 언어가 바뀔 때도 다시 그려진다.
    @Test func aReaderThatFellToTheBaseIsToldWhenTheBaseChanges() async {
        await #expect(processExitsWith: .success) {
            CurrentLanguage.shared.use(.fixed(.english), of: both, device: ["ko-KR"])
            let told = Told(), untouched = Told()
            let fell = withObservationTracking { phrase(.Garden.onlyBase) } onChange: { told.raise() }
            let own = withObservationTracking { phrase(.Garden.title) } onChange: { untouched.raise() }
            CurrentLanguage.shared.use(.fixed(.english), of: onlyEnglish, device: ["ko-KR"])
            #expect(fell == "옮기지 않은 글" && own == "Garden" && told.raised && !untouched.raised)
            #expect(CurrentLanguage.base == .english && CurrentLanguage.code == .english)
        }
    }

    /// 함께 부른 두 선택은 섞이지 않는다 — 지금 언어와 바탕 언어는 늘 한 선택의 짝이다.
    @Test func choicesMadeAtOnceDoNotMix() async {
        await #expect(processExitsWith: .success) {
            var mixed = 0
            for _ in 0..<2_000 {
                let ready = [Told(), Told()]
                await withTaskGroup(of: Void.self) { group in
                    for i in 0..<2 {
                        group.addTask {
                            var waited = 0
                            ready[i].raise()
                            while !ready[1 - i].raised, waited < 10_000 { waited += 1 }
                            CurrentLanguage.shared.use(.fixed(i == 0 ? .korean : .english), of: i == 0 ? both : onlyEnglish, device: [])
                        }
                    }
                }
                if CurrentLanguage.code != CurrentLanguage.base { mixed += 1 }
            }
            #expect(mixed == 0)
        }
    }
}
#endif

final class Told: @unchecked Sendable {
    private let lock = NSLock()
    private var value = false
    func raise() { lock.withLock { value = true } }
    var raised: Bool { lock.withLock { value } }
}
