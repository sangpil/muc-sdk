import Foundation
@testable import Phrases
import Testing

func speaking<T>(_ code: LanguageCode, _ body: () throws -> T) rethrows -> T {
    try CurrentLanguage.$override.withValue(code, operation: body)
}

struct PhraseTests {
    @Test func constantsAndValues() {
        #expect(speaking(.korean) { phrase(.Garden.title) } == "정원")
        #expect(speaking(.english) { phrase(.Garden.title) } == "Garden")
        #expect(speaking(.english) { [1, 2, 0].map { phrase(.Garden.daysLeft(days: $0)) } } == ["1 day left", "2 days left", "0 days left"])
        #expect(speaking(.korean) { phrase(.Garden.moved(name: "장미", place: "서울")) } == "장미를 서울로 옮겼어요")
        #expect(speaking(.korean) { phrase(.Garden.moved(name: "연꽃", place: "부산")) } == "연꽃을 부산으로 옮겼어요")
        #expect(speaking(.english) { phrase(.Garden.moved(name: "연꽃", place: "Busan")) } == "Moved 연꽃 to Busan")
        #expect(speaking(.english) { phrase(.Garden.percentOf(share: 40)) } == "40% full")
        #expect(speaking(.english) { phrase(.Garden.fullPercent) } == "100% full")
        #expect(speaking(.korean) { phrase(.Garden.fullPercent) } == "100% 다 찼어요")
    }

    @Test func aMissingTranslationFallsToTheBase() {
        #expect(speaking(.english) { phrase(.Garden.onlyBase) } == "옮기지 않은 글")
        #expect(speaking(.english) { phrase(.Garden.onlyBaseWithName(name: "책")) } == "책은 옮기지 않은 글")
        #expect(speaking(.english) { phrase(.Garden.leftBlank) } == "비워 둔 글")
        #expect(speaking(.english) { phrase(.Garden.leftBlankWithName(name: "책")) } == "책은 비워 둔 글")
    }

    #if DEBUG && compiler(>=6.2)
    /// 바탕 언어에도 없는 글은 화면이 비지 않게 열쇠를 돌려주지만, 디버그 빌드는 그 자리에서 멈춰 알린다.
    @Test func aTextMissingInTheBaseStopsADebugBuild() async {
        #expect(speaking(.english) { phrase(.Garden.onlyEnglish) } == "Not written yet")
        await #expect(processExitsWith: .failure) { _ = phrase(.Garden.onlyEnglish) }
    }
    #endif

    /// 어순이 다른 언어에서도 번호가 값을 가리킨다.
    @Test func orderAndPlurals() {
        speaking(.english) {
            #expect(phrase(.Garden.photos(name: "Rose", count: 1)) == "1 photo of Rose")
            #expect(phrase(.Garden.photos(name: "Rose", count: 3)) == "3 photos of Rose")
            #expect(phrase(.Garden.planted(name: "a rose", place: "the yard", when: "Monday")) == "On Monday in the yard: planted a rose")
            #expect(phrase(.Garden.twoCounts(trees: 1, ponds: 2)) == "1 tree · 2 ponds")
            #expect(phrase(.Garden.twoCounts(trees: 2, ponds: 1)) == "2 trees · 1 pond")
        }
        speaking(.korean) {
            #expect(phrase(.Garden.photos(name: "장미", count: 1)) == "장미 사진 1장")
            #expect(phrase(.Garden.planted(name: "장미", place: "마당", when: "월요일")) == "장미를 마당에 월요일에 심었어요")
            #expect(phrase(.Garden.twoCounts(trees: 1, ponds: 2)) == "나무 1그루 · 연못 2곳")
        }
    }

    /// 한 언어가 쓰지 않는 값이 있어도 나머지는 제 번호의 값이다.
    @Test func aLanguageMayLeaveOutAValue() {
        #expect(speaking(.korean) { phrase(.Garden.watered(name: "장미", times: 3)) } == "장미에 물을 3번 줬어요")
        #expect(speaking(.english) { [1, 3].map { phrase(.Garden.watered(name: "Rose", times: $0)) } } == ["Watered 1 time", "Watered 3 times"])
        #expect(speaking(.korean) { phrase(.Garden.halfOff(name: "모자")) } == "모자 · 50% 할인" && speaking(.english) { phrase(.Garden.halfOff(name: "모자")) } == "Everything · 50% off")
    }

    /// 지역이 붙은 표지(`ko-KR`)의 글도 조사를 푼다 — 그 표에 없는 글은 바탕 언어의 글이다.
    @Test func aRegionOfALanguageIsThatLanguage() {
        speaking(LanguageCode(rawValue: "ko-KR")) {
            #expect(phrase(.Garden.regional(name: "책")) == "책은 이 지역에 있어요" && phrase(.Garden.title) == "정원")
        }
        #expect(["ko", "KO-kr", "ko_KR"].allSatisfy { LanguageCode(rawValue: $0).speaks(.korean) } && !["kor", "k", "", "-ko", "en"].contains { LanguageCode(rawValue: $0).speaks(.korean) })
    }

    /// 수에는 천 단위 쉼표가 붙는다 — 해처럼 쉼표 없이 보일 수는 글로 끼운다.
    @Test func numbersAreGrouped() {
        #expect(speaking(.korean) { phrase(.Garden.daysLeft(days: 2026)) } == "2,026일 남음")
        #expect(speaking(.english) { phrase(.Garden.daysLeft(days: 2026)) } == "2,026 days left")
        #expect(speaking(.korean) { phrase(.Garden.until(when: "2026")) } == "2026으로 미뤘어요")
    }

    /// 기기마다 다른 글 — 시스템이 이 기기(Mac)의 것을 고른다.
    @Test func textsThatDifferByDevice() {
        #expect(speaking(.korean) { phrase(.Garden.choose) } == "클릭하세요" && speaking(.english) { phrase(.Garden.choose) } == "Click")
        #expect(speaking(.korean) { phrase(.Garden.chooseNamed(name: "연못")) } == "연못을 클릭하세요" && speaking(.english) { phrase(.Garden.chooseNamed(name: "Pond")) } == "Click Pond")
    }

    @Test func bracesThatAreNotMarkersStay() {
        #expect(speaking(.korean) { phrase(.Garden.braces) } == "{그대로} 두는 괄호")
        #expect(speaking(.english) { phrase(.Garden.braces) } == "{kept} braces")
        #expect(speaking(.korean) { phrase(.Garden.quoted(name: "{a|b}")) } == "「{a|b}」가 피었어요")
    }

    /// 사람이 적은 글에 표시와 같은 글자가 들어도 그 글은 그대로다 — 글 표에 적힌 표시만 푼다.
    @Test func markersInsideAValueStay() {
        speaking(.korean) {
            #expect(phrase(.Garden.quoted(name: "강당{이|가}")) == "「강당{이|가}」가 피었어요" && phrase(.Garden.quoted(name: "{책{을|를}|b}")) == "「{책{을|를}|b}」가 피었어요")
            #expect(phrase(.Garden.moved(name: "{을|를} *표*", place: "{으로|로}")) == "{을|를} *표*를 {으로|로}로 옮겼어요")
            #expect(phrase(.Garden.moved(name: "강당", place: "[서울](a){을|를}")) == "강당을 [서울](a){을|를}로 옮겼어요")
            #expect(phrase(.Garden.photos(name: "강당{이|가}", count: 2)) == "강당{이|가} 사진 2장" && phrase(.Garden.chooseNamed(name: "강당{이|가}")) == "강당{이|가}를 클릭하세요")
            #expect(phrase(.Garden.joined(first: "책{을|", second: "를}")) == "책{을|를}을 이었어요", "두 값이 이어져 표시가 되었다")
        }
    }

    /// 여러 말 꼴로 갈리는 글에서도 같다 — 갈래 밖과 안의 표시는 풀고, 값의 것은 둔다.
    @Test func markersInATextWithForms() {
        speaking(.korean) {
            #expect(phrase(.Garden.tied(name: "장미", bunches: 3)) == "장미를 3다발로 묶었어요" && phrase(.Garden.tied(name: "연꽃", bunches: 1)) == "연꽃을 1다발로 묶었어요")
            #expect(phrase(.Garden.tied(name: "강당{이|가}", bunches: 3)) == "강당{이|가}를 3다발로 묶었어요")
        }
        #expect(speaking(.english) { [1, 2].map { phrase(.Garden.tied(name: "Rose", bunches: $0)) } } == ["Tied Rose in 1 bunch", "Tied Rose in 2 bunches"])
    }

    /// 같은 열쇠를 값 없이 먼저 불러도, 값을 들고 부르면 채운다. 기본 글을 손으로 적은 상수도 상수다 — 열쇠와 같은 글이 번역이다.
    @Test func howATextWasAskedForIsNotRemembered() {
        let garden = PhraseTable("Garden", bundle: .module)
        let echo = LocalizedStringResource("Echo", defaultValue: "메아리", table: "Garden", bundle: .atURL(Bundle.module.bundleURL))
        speaking(.english) {
            for _ in 0..<2 { #expect(garden.text("askedTwice") == "Calls %1$@ twice" && phrase(.Garden.askedTwice(name: "Rose")) == "Calls Rose twice") }
            for _ in 0..<2 { #expect(phrase(echo) == "Echo" && garden.text("Echo") == "Echo" && phrase(.Garden.echo) == "Echo") }
        }
    }

    @Test func tablesLookUpKeysThatComeFromData() {
        let names = PhraseTable("PlantNames", bundle: .module)
        #expect(speaking(.english) { names.text("Tree") } == "Tree")
        #expect(speaking(.korean) { names.text("Tree") } == "나무")
        #expect(speaking(.english) { names.text("Moss") } == "이끼")
        #expect(speaking(.english) { names.text("Unheard") } == nil)
        #expect(speaking(.english) { names.text("water.full") } == "100% water")
        #expect(speaking(.english) { names.text("Fern") } == "고사리")
        #expect(speaking(.korean) { names.text("Reed") } == nil && speaking(.english) { names.text("Reed") } == "Reed")
    }

    /// 여러 스레드가 다른 언어로 함께 불러도 섞이지 않는다.
    @Test func manyAtOnce() async {
        let wrong = await withTaskGroup(of: Bool.self) { group in
            for i in 0..<4_000 {
                group.addTask {
                    let korean = i % 2 == 0, days = i % 900 + 2
                    return speaking(korean ? .korean : .english) {
                        phrase(.Garden.title) != (korean ? "정원" : "Garden") || phrase(.Garden.daysLeft(days: days)) != (korean ? "\(days)일 남음" : "\(days) days left")
                    }
                }
            }
            return await group.reduce(0) { $0 + ($1 ? 1 : 0) }
        }
        #expect(wrong == 0)
    }

    /// 화면 한 장이 글을 수백 번 푼다 — 최적화하지 않은 빌드에서도 상수는 쥔 것에서 곧 나오고, 값이 드는 글은 시스템이 채우는 값에 조금 더 든다.
    /// 시스템이 같은 글을 푸는 값과 번갈아 재어 견준다 — 기기가 느리거나 바쁘면 둘이 함께 느려진다.
    @Test func phrasesAreCheapInADebugBuild() throws {
        let folder = try #require(Bundle.module.path(forResource: "ko", ofType: "lproj").flatMap(Bundle.init(path:)))
        func filledBySystem() -> String {
            var resource = LocalizedStringResource.Garden.moved(name: "연꽃", place: "부산")
            resource.locale = Locale(identifier: "ko")
            return String(localized: resource)
        }
        /// 한 번에 드는 값 — 묶음 하나를 쉬지 않고 돈 것.
        func each(_ count: Int, _ body: () -> Void) -> Duration { ContinuousClock().measure { for _ in 0..<count { body() } } / count }
        speaking(.korean) {
            var looked = Duration.seconds(1), constant = Duration.seconds(1), filled = Duration.seconds(1), value = Duration.seconds(1)
            for _ in 0..<20 {   // 저마다 가장 빠른 것
                looked = min(looked, each(200) { _ = folder.localizedString(forKey: "title", value: nil, table: "Garden") })
                constant = min(constant, each(500) { _ = phrase(.Garden.title) })
                filled = min(filled, each(50) { _ = filledBySystem() })
                value = min(value, each(50) { _ = phrase(.Garden.moved(name: "연꽃", place: "부산")) })
            }
            #expect(constant * 2 < looked, "상수 \(constant) · 글 표에서 바로 찾기 \(looked)")
            #expect(value < filled * 2, "값 끼움 \(value) · 시스템이 채우기 \(filled)")
        }
    }
}
