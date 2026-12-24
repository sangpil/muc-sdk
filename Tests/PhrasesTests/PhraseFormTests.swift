import Foundation
import Phrases
import Testing

struct PhraseFormTests {
    private func faults(_ text: String, inSubstitution: Bool = false) -> [String] {
        PhraseForm(text, inSubstitution: inSubstitution).faults.map { "\($0.text) \($0.reason.rawValue)" }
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
    }

    @Test func kindsThatAreNotTextOrInteger() {
        #expect(faults("%1$(ratio)f") == ["%1$(ratio)f unknownKind"])
        #expect(faults("%1$(ratio).1f") == ["%1$(ratio).1f unknownKind"])
        #expect(faults("%1$(count)d") == ["%1$(count)d unknownKind"])
    }

    @Test func oneNumberIsOneValue() {
        #expect(faults("%1$(name)@ · %1$(name)@").isEmpty)
        #expect(faults("%1$(name)@ · %1$(count)lld") == ["%1$(count)lld conflictingSlots"])
    }

    @Test func percentSigns() {
        #expect(faults("100% 다 찼어요").isEmpty && faults("100% full").isEmpty && faults("100%").isEmpty)
        #expect(faults("%1$(share)lld%% 찼어요").isEmpty)
        #expect(faults("%1$(share)lld% 찼어요") == ["% barePercent"])
    }

    @Test func countsThatVary() {
        let form = PhraseForm("%#@trees@ · %#@ponds@")
        #expect(form.substitutions == ["trees", "ponds"] && form.slots.isEmpty && form.faults.isEmpty)
        #expect(faults("%arg trees", inSubstitution: true).isEmpty)
        #expect(faults("%arg trees") == ["%arg strayArgument"])
    }

    @Test func particlesOutsideTheClosedList() {
        #expect(faults("%1$(name)@{를|을} 옮김") == ["{를|을} unknownParticle"])
        #expect(faults("{그대로} 두는 괄호").isEmpty && PhraseForm("{그대로}").particles.isEmpty)
        for marker in KoreanParticle.markers { #expect(PhraseForm("나무\(marker)").particles == [marker] && faults("나무\(marker)").isEmpty) }
    }
}
