import Foundation
import Testing
import SpokenBase
@testable import SpokenTime

// 낱말 표 — 자원이 읽히고 · 꼴이 서고 · 표의 크기와 맞물림이 그대로다.

@Suite struct WordsTests {
    static var resource: Data { get throws { try Data(contentsOf: #require(Words.resourceURL)) } }

    /// 자원이 번들에 실려 읽힌다.
    @Test func resourceReads() throws {
        _ = Words.shared
        _ = try Words.decode(Self.resource)
    }

    /// 꼴은 모두 정규식으로 선다(끼움을 푼 뒤) — 목록 칸의 꼴과 바로 뒤에 낱말을 이어 붙여 쓰는 꼴 포함.
    @Test func everyPatternCompiles() throws {
        let w = Words.shared
        var all = Mirror(reflecting: w.patterns).children.compactMap { $0.value as? String }
        all += w.grades.map(\.pattern) + w.atForms.map(\.form.pattern) + w.modifiers.map(\.pattern) + w.afterForms.map(\.form.pattern)
        all += w.monthOffset.map { $0.word + w.patterns.dayAfterWord }
        all += w.dayOffset.map { $0.word + w.patterns.dayWordGuard } + w.joinedDays.map { $0 + w.patterns.joinedWordGuard } + ["^\\s*" + w.patterns.choiceCount, "^\\s*" + w.patterns.seasonWord]
        all += w.steps.map { "^(?:" + $0.pattern + ")$" }
        for p in all { #expect((try? NSRegularExpression(pattern: p)) != nil, "\(p)") }
        #expect(!all.contains { $0.contains("{") && $0.range(of: #"\{[A-Za-z]+\}"#, options: .regularExpression) != nil }, "풀리지 않은 끼움")
    }

    /// 자원의 꼴 이름 = 읽는 쪽의 칸 이름(남는 꼴 0 · 빠진 꼴은 읽기 실패).
    @Test func wordsUseEveryPattern() throws {
        let fields = Set(Mirror(reflecting: Words.shared.patterns).children.compactMap(\.label))
        #expect(try Words.patternNames(Self.resource) == fields)
    }

    /// 낱말 표의 크기 — 줄 하나가 빠지면 빨강(자원이 이 모듈의 정본이다).
    @Test func vocabularyIsWhole() {
        let w = Words.shared
        let patterns: Int = Mirror(reflecting: w.patterns).children.count
        let lists: [Int] = [w.grades.count, w.atForms.count, w.modifiers.count, w.stages.count]
        let numbers: [Int] = [w.weekday.count, w.nativeCount.count, w.sinoCount.count, w.nativeTens.count, w.nativeOnes.count]
        let offsets: [Int] = [w.nativeDays.count, w.weekOffset.count, w.yearOffset.count, w.monthOffset.count, w.dayOffset.count]
        let seasons: [Int] = [w.seasonShift.count, w.seasons.count, w.parts.count, w.fixedDays.count, w.monthUnits.count, w.weekUnits.count]
        let shifts: [Int] = [w.monthShift.past.count, w.monthShift.future.count, w.school.entry.count, w.school.graduation.count]
        #expect(patterns == 386)
        #expect(w.joinedDays.count == 1 && w.gates.count == 33 && w.thisWords.count == 3)
        #expect(w.afterForms.count == 12 && w.events.count == 8 && w.approxCounts.count == 11)
        #expect(w.nowWords.count == 5 && w.steps.count == 11)
        #expect(lists == [3, 11, 9, 6])
        #expect(numbers == [7, 12, 10, 10, 13])
        #expect(offsets == [15, 6, 7, 6, 11])
        #expect(seasons == [6, 6, 5, 1, 2, 2])
        #expect(shifts == [3, 3, 5, 5])
    }

    /// 「때를 말한 글인가」(`timeSign`)는 읽는 손이 읽는 때를 하나도 놓치지 않는다 — 놓친 문장은 이름씨에 딸린 때를 가리지 않는다.
    @Test func theTimeSignSeesEveryTimeWord() {
        let w = Words.shared, p = w.patterns
        var said = (w.yearOffset + w.monthOffset + w.dayOffset).map(\.word) + w.seasons.map(\.word) + w.weekOffset.keys.map { $0 + " 주" }
        said += w.nativeDays.flatMap { [$0.word, $0.word + " 전에", $0.word + " 뒤에"] }
        said += ["며칠 전에", "얼마 전에", "조금 전에", "몇 달 전에", "세 달 전에", "2년 전에", "스무 살 때", "고3 때", "2085년에", "5월에", "20일에", "지난 금요일에", "대학 때"]
        for text in said { #expect(Rx.has(text, p.timeSign), "\(text)") }
    }

    /// 사건 등록부 — 키는 한 번씩 · 행마다 「뒤」 꼴이 있고 「때」 꼴이 없는 행은 대학뿐(학교의 때를 읽는 꼴이 맡는다). 어림수 꼴의 낱말 = 값 표의 낱말.
    @Test func countedTablesAgree() {
        let w = Words.shared
        #expect(Set(w.events.map(\.key)).count == w.events.count)
        #expect(w.events.allSatisfy { !$0.after.isEmpty && $0.at.isEmpty == ($0.university == true) })
        #expect(w.events.filter { $0.university == true }.count == 1)
        let approx = w.patterns.approxCount.dropFirst(3).dropLast().split(separator: "|").map(String.init)
        #expect(Set(approx) == Set(w.approxCounts.keys))
    }

    /// 꼴에 적힌 수 낱말마다 수 표에 값이 있다 — 값 없는 낱말은 맞고도 수가 되지 않는다.
    @Test(arguments: ["native", "nativeAge", "nativeAgeEo", "countWord", "compoundOne", "compoundTen", "farCompound", "roundTens"])
    func numberWordsInPatternsHaveValues(_ name: String) throws {
        let w = Words.shared
        let pattern = try #require(Mirror(reflecting: w.patterns).children.first { $0.label == name }?.value as? String)
        var rest = withoutLookarounds(pattern), written: [String] = []
        // 글자 무리(`[…]`)는 글자 하나가 낱말 하나다
        while let r = rest.range(of: #"\[[^\]]*\]"#, options: .regularExpression) {
            written += rest[r].dropFirst().dropLast().map(String.init)
            rest.replaceSubrange(r, with: " ")
        }
        written += rest.split { !$0.unicodeScalars.allSatisfy { (0xAC00...0xD7A3).contains($0.value) } }.map(String.init)
        written.removeAll { !$0.unicodeScalars.allSatisfy { (0xAC00...0xD7A3).contains($0.value) } }
        #expect(written.count > 5)
        for word in written {
            #expect(w.number(word) != nil, "\(name): \(word)")
        }
    }

    /// 계절 표 — 첫 달 · 달 수(봄 3 · 여름 6 · 가을 9 · 겨울 12 · 방학은 여름 7~8 · 겨울 12~2).
    @Test func seasonTable() {
        #expect(Words.shared.seasons.map { "\($0.first)/\($0.months)" } == ["7/2", "12/3", "3/3", "6/3", "9/3", "12/3"])
    }
}
