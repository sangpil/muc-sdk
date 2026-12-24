import Foundation
import Phrases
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
    }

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

    @Test func bracesThatAreNotMarkersStay() {
        #expect(speaking(.korean) { phrase(.Garden.braces) } == "{그대로} 두는 괄호")
        #expect(speaking(.english) { phrase(.Garden.braces) } == "{kept} braces")
        #expect(speaking(.korean) { phrase(.Garden.quoted(name: "{a|b}")) } == "「{a|b}」가 피었어요")
    }

    @Test func tablesLookUpKeysThatComeFromData() {
        let names = PhraseTable("PlantNames", bundle: .module)
        #expect(speaking(.english) { names.text("Tree") } == "Tree")
        #expect(speaking(.korean) { names.text("Tree") } == "나무")
        #expect(speaking(.english) { names.text("Moss") } == "이끼")
        #expect(speaking(.english) { names.text("Unheard") } == nil)
        #expect(speaking(.english) { names.text("water.full") } == "100% water")
    }
}
