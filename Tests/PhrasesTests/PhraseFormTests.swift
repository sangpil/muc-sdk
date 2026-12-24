import Foundation
import Phrases
import Testing

struct PhraseFormTests {
    private func faults(_ text: String, inSubstitution: Bool = false, keyTakesValues: Bool = false) -> [String] {
        PhraseForm(text, inSubstitution: inSubstitution, keyTakesValues: keyTakesValues).faults.map { "\($0.text) \($0.reason.rawValue)" }
    }

    @Test func rightForms() {
        let form = PhraseForm("%1$(name)@{을|를} %2$(place)@{으로|로} %3$(count)lld번 옮겼어요")
        #expect(form.slots == [.init(number: 1, name: "name", kind: .text), .init(number: 2, name: "place", kind: .text), .init(number: 3, name: "count", kind: .integer)])
        #expect(form.particles == ["{을|를}", "{으로|로}"] && form.faults.isEmpty && form.substitutions.isEmpty)
        let turned = PhraseForm("On %3$(when)@ in %2$(place)@: planted %1$(name)@")
        #expect(turned.slots.map(\.number) == [3, 2, 1] && turned.faults.isEmpty)
    }

    @Test func valuesWithoutANumberOrAName() {
        #expect(faults("%@ 옮김") == ["%@ unnumbered"])
        #expect(faults("%lld개") == ["%lld unnumbered"])
        #expect(faults("%(name)@ 옮김") == ["%(name)@ unnumbered"])
        #expect(faults("%1$@ 옮김") == ["%1$@ unnamed"])
        #expect(faults("%(name)1$@ 옮김") == ["%(name)1$@ misplacedNumber"])
        #expect(faults("%0$(name)@ 옮김") == ["%0$(name)@ unnumbered"] && faults("%1$()@ 옮김") == ["%1$()@ unnamed"])
    }

    /// 값이 끼지 않고 글자 그대로 나오는 토막 — 글 표 컴파일러는 이것들을 글자로 둔다.
    @Test func piecesThatWouldShowAsWritten() {
        for broken in ["%1$ (name)@", "%1(name)@", "%-1$(name)@", "% 1$(name)@", "%1$(name)", "%1$(name", "%1$", "%$(name)@", "%(name)", "$(name)@", "$(count)lld"] {
            #expect(faults("\(broken) 옮김") == ["\(broken) brokenSlot"], "\(broken)")
        }
        #expect(faults("1$(name)@ 옮김") == ["$(name)@ brokenSlot"])
        #expect(faults("%1$(name)@{을|를} %2(place)@에") == ["%2(place)@ brokenSlot"])
    }

    /// 값처럼 보이지만 글인 것.
    @Test func plainTextIsLeftAlone() {
        for text in ["100% (전체) 찼어요", "100%(전체) 찼어요", "50% $5", "100% 5$", "$5 (정원)", "a % b", "50%~60%", "50%-60%", "5%·6%", "(전체) @", "월|화|수", "{정원} | 연못"] {
            #expect(faults(text).isEmpty, "\(text) — \(faults(text))")
        }
    }

    @Test func kindsThatAreNotTextOrInteger() {
        #expect(faults("%1$(ratio)f") == ["%1$(ratio)f unknownKind"])
        #expect(faults("%1$(ratio).1f") == ["%1$(ratio).1f unknownKind"])
        #expect(faults("%1$(count)d") == ["%1$(count)d unknownKind"])
    }

    @Test func oneNumberIsOneValue() {
        #expect(faults("%1$(name)@ · %1$(name)@").isEmpty)
        #expect(faults("%1$(name)@ · %1$(count)lld") == ["%1$(count)lld conflictingSlots"])
        #expect(faults("%1$(name)@ · %1$(name)lld") == ["%1$(name)lld conflictingSlots"])
        #expect(faults("%1$(name)@ · %2$(name)@") == ["%2$(name)@ conflictingSlots"])
    }

    @Test func percentSigns() {
        #expect(faults("100% 다 찼어요").isEmpty && faults("100% full").isEmpty && faults("100%").isEmpty)
        #expect(faults("%1$(share)lld%% 찼어요").isEmpty)
        #expect(faults("%1$(share)lld% 찼어요") == ["% barePercent"])
        #expect(faults("%#@trees@ 100%") == ["% barePercent"] && faults("%arg 100%", inSubstitution: true) == ["% barePercent"])
        #expect(faults("100%% 다 찼어요") == ["%% doubledPercent"])
        #expect(faults("3%p 올랐어요") == ["%p unnumbered"] && faults("%1$(change)@%%p 올랐어요").isEmpty)
    }

    /// 같은 열쇠의 다른 언어나 갈래에 값이 들면, 값을 쓰지 않는 글도 시스템이 값을 끼우는 꼴로 읽는다.
    @Test func aTextWithoutValuesUnderAKeyThatTakesThem() {
        #expect(faults("Everything · 50%% off", keyTakesValues: true).isEmpty && faults("Everything", keyTakesValues: true).isEmpty)
        #expect(faults("Everything · 50% off", keyTakesValues: true) == ["% barePercent"])
    }

    @Test func countsThatVary() {
        let form = PhraseForm("%#@trees@ · %#@ponds@")
        #expect(form.substitutions == ["trees", "ponds"] && form.slots.isEmpty && form.faults.isEmpty)
        #expect(faults("%arg trees", inSubstitution: true).isEmpty)
        #expect(faults("%arg trees") == ["%arg strayArgument"])
        #expect(PhraseForm("%1$#@trees@").substitutions == ["trees"] && faults("%1$#@trees@").isEmpty)
        #expect(faults("%0$#@trees@") == ["%0$#@trees@ unnumbered"] && PhraseForm("%0$#@trees@").substitutions.isEmpty)
    }

    @Test func particlesOutsideTheClosedList() {
        #expect(faults("%1$(name)@{를|을} 옮김") == ["{를|을} unknownParticle"])
        #expect(faults("%1$(name)@{을|를 옮김") == ["{을|를 unknownParticle"] && faults("%1$(name)@을|를} 옮김") == ["|를} unknownParticle"])
        #expect(faults("{그대로} 두는 괄호").isEmpty && PhraseForm("{그대로}").particles.isEmpty)
        #expect(KoreanParticle.markers.count == 7)
        for marker in KoreanParticle.markers { #expect(PhraseForm("나무\(marker)").particles == [marker] && faults("나무\(marker)").isEmpty) }
    }
}
