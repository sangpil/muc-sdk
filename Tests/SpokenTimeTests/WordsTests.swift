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
        all += ["^\\s*" + w.patterns.choiceCount, "^\\s*" + w.patterns.seasonWord]
        all += (w.steps.map(\.pattern) + w.fixedDays.map(\.word) + w.lunarDays.map(\.word)).map { "^(?:" + $0 + ")$" } + w.rewordings.map(\.pattern)
        all += w.arranged.ahead + w.arranged.toldAhead + w.arranged.near + w.arranged.nounNear + w.arranged.toldNear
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
        let shifts: [Int] = [w.monthShift.past.count, w.monthShift.future.count, w.monthShift.current.count, w.school.entry.count, w.school.graduation.count]
        #expect(patterns == 517)
        #expect(w.gates.count == 40 && w.rewordings.count == 51 && w.lunarDays.count == 3)
        #expect(w.afterForms.count == 12 && w.events.count == 8 && w.approxCounts.count == 11)
        #expect(w.nowWords.count == 5 && w.steps.count == 14)
        #expect([w.arranged.ahead, w.arranged.toldAhead, w.arranged.near, w.arranged.nounNear, w.arranged.toldNear].map(\.count) == [8, 3, 20, 2, 3])
        #expect(lists == [3, 11, 9, 6])
        #expect(numbers == [7, 12, 10, 10, 13])
        #expect(offsets == [15, 6, 7, 6, 13])
        #expect(seasons == [6, 6, 5, 21, 2, 2])
        #expect(shifts == [3, 3, 1, 5, 5])
    }

    /// 자원의 때 낱말은 하나도 빠짐없이 이름씨를 꾸미는 때로도 읽힌다 — 풀이말의 때(「오늘」)에 진다.
    @Test func everyTimeWordCanDescribeANoun() {
        let w = Words.shared
        var words = (w.yearOffset + w.monthOffset + w.dayOffset).map(\.word) + w.weekOffset.keys.map { $0 + " 주" }
        words += w.nativeDays.map { $0.word + " 전" } + ["세 달 전", "2년 전", "2033년", "5월", "지난 금요일", "작년 봄"]
        let ahead = Set((w.yearOffset + w.monthOffset + w.dayOffset).filter { $0.value > 0 }.map(\.word) + w.weekOffset.filter { $0.value > 0 }.keys.map { $0 + " 주" })
        // 달 없이 말한 날은 앞의 일이 있어야 때다
        for word in words + ["20일"] {
            let got = said("\(word)에 산 책을 오늘 읽었다")
            #expect(got == "2040-10-10..2040-10-10 exact relative none", "\(word) → \(got)")
            // 앞날의 낱말은 앞일 풀이말에, 나머지는 지난 풀이말에 걸려 홀로도 때다
            let alone = ahead.contains(word) ? said("\(word)에 책을 읽을 거다", direction: .future) : said("\(word)에 책을 읽었다")
            #expect(word == "20일" || !alone.hasPrefix("ask"), "\(word) — 홀로 서면 때로 읽지 않는 낱말이다")
            #expect(!ahead.contains(word) || said("\(word)에 책을 읽었다") == "ask:noExpression", "\(word) — 앞날의 낱말을 지난 풀이말의 때로 읽었다")
        }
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
