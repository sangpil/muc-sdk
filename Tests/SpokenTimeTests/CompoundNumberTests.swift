import Foundation
import Testing
@testable import SpokenTime

// 겹수 — 「열두 달 뒤」 · 「스물한 해 전」 · 「십이 년 전」은 온전한 수다(뒤 글자만 읽지 않는다). 기준 날 2096-10-10(수) · 시간대 UTC+9 고정 오프셋.
// 흐린 겹수(「열두어 달」 · 「수십 년」)는 날을 내지 않는다 · 다른 낱말의 끝 글자 「열」(「진열 두 달 뒤」)은 겹수가 아니다.
// 기대 글은 `CountedFromEventTests` 와 같은 꼴.

/// 맥락 없이 읽은 답의 글 — `CountedFromEventTests` 와 같은 꼴.
func reading(_ sentence: String, now: String = "2096-10-10", hour: Int = 12, direction: SpokenReading.Direction = .past, in z: TimeZone = zone) -> String {
    switch SpokenReading.read(sentence, now: day(now, hour: hour, in: z), zone: z, context: .empty, direction: direction) {
    case .span(let s): return "\(text(s.from, in: z))..\(text(s.to, in: z)) \(s.precision.rawValue) \(s.rule) \(s.soft ? "soft" : "none")"
    case .ask(let a): return "ask:\(a.reason.rawValue)"
    case .recurring: return "recurring"
    }
}

private let tens = [10: "열", 20: "스물", 30: "서른"]
private let ones = [1: "한", 2: "두", 3: "세", 4: "네", 5: "다섯", 6: "여섯", 7: "일곱", 8: "여덟", 9: "아홉"]
private let wholeNumbers = Array(11...19) + [21, 25, 32, 34, 39]
private func word(_ n: Int) -> String { tens[n / 10 * 10]! + ones[n % 10]! }
private let units = ["일", "주", "주일", "달", "개월", "년", "해"]

@Suite struct CompoundNumberTests {
    /// 겹수 낱말의 읽음은 숫자의 읽음과 같다 — 단위 일곱 × 방향 넷(「안에」는 앞일).
    @Test(arguments: units)
    func wordReadsAsItsDigits(_ unit: String) {
        for n in wholeNumbers {
            for way in ["전", "뒤", "후", "안에"] {
                let direction: SpokenReading.Direction = way == "안에" ? .future : .past
                let digits = reading("\(n)\(unit) \(way)", direction: direction)
                #expect(!digits.hasPrefix("ask:"), "숫자 읽기가 선다 — \(n)\(unit) \(way)")
                #expect(reading("\(word(n)) \(unit) \(way)", direction: direction) == digits, "\(word(n)) \(unit) \(way)")
            }
        }
    }

    @Test(arguments: [
        ("열두 달 뒤", "2097-10-01..2097-10-31 month relative none"),
        ("열두 달 전", "2095-10-01..2095-10-31 month relative none"),
        ("열한 주 뒤", "2096-12-26..2096-12-26 exact relative none"),
        ("열두 해 전", "2084-01-01..2084-12-31 year relative none"),
        ("열다섯 일 뒤", "2096-10-25..2096-10-25 exact relative none"),
        ("열두 일 뒤", "2096-10-22..2096-10-22 exact relative none"),
        ("스물한 달 전", "2095-01-01..2095-01-31 month relative none"),
        ("서른두 해 전", "2064-01-01..2064-12-31 year relative none"),
        ("아흔아홉 해 전", "1997-01-01..1997-12-31 year relative none"),
        ("열석 달 전", "2095-09-01..2095-09-30 month relative none"),
        ("열넉 달 뒤", "2097-12-01..2097-12-31 month relative none"),
        ("열 두 달 뒤", "2097-10-01..2097-10-31 month relative none"),
        ("딱 열 두 달 뒤", "2097-10-01..2097-10-31 month relative none"),
        ("아마 열 두 달 전", "2095-10-01..2095-10-31 month relative none"),
        ("벌써 열 두 해 전", "2084-01-01..2084-12-31 year relative none"),
        ("내가 열 한 달 전", "2095-11-01..2095-11-30 month relative none"),
        ("휴가를 열 두 달 전에 썼다", "2095-10-01..2095-10-31 month relative none"),
        ("결혼하고열두달뒤","2097-10-01..2097-10-31 month relative none"),
        ("십이 년 전", "2084-01-01..2084-12-31 year relative none"),
        ("이십 년 전", "2076-01-01..2076-12-31 year relative none"),
        ("삼십오 년 전", "2061-01-01..2061-12-31 year relative none"),
        ("십오 년 뒤", "2111-01-01..2111-12-31 year relative none"),
        ("십이 개월 뒤", "2097-10-01..2097-10-31 month relative none"),
        ("이십일 전", "2096-09-20..2096-09-20 exact relative none"),
        ("십일 일 뒤", "2096-10-21..2096-10-21 exact relative none"),
        ("십이 년 전 3월", "2084-03-01..2084-03-31 month relative none"),
    ])
    func wholeNumber(_ s: String, _ expect: String) { #expect(reading(s) == expect, "\(s)") }

    @Test func withinTakesTheWholeNumber() {
        #expect(reading("열두 달 안에", direction: .future) == "2097-10-01..2097-10-31 circa relative soft")
        #expect(reading("열 두 달 안에", direction: .future) == "2097-10-01..2097-10-31 circa relative soft")
        #expect(reading("스물한 해 이내", direction: .future) == "2117-01-01..2117-12-31 circa relative soft")
    }

    /// 달 끝 · 윤년 · 해 넘김 · 시간대.
    @Test func calendarEdges() {
        #expect(reading("열한 달 뒤", now: "2096-01-31") == "2096-12-01..2096-12-31 month relative none")
        #expect(reading("열두 달 뒤", now: "2096-02-29") == "2097-02-01..2097-02-28 month relative none")
        #expect(reading("열두 해 뒤", now: "2096-02-29") == "2108-01-01..2108-12-31 year relative none")
        #expect(reading("열두 일 뒤", now: "2096-02-20") == "2096-03-03..2096-03-03 exact relative none")
        #expect(reading("열두 일 뒤", now: "2096-12-30") == "2097-01-11..2097-01-11 exact relative none")
        #expect(reading("열두 일 전", now: "2096-01-05") == "2095-12-24..2095-12-24 exact relative none")
        let west = TimeZone(secondsFromGMT: -10 * 3600)!
        #expect(reading("열두 일 뒤", hour: 1, in: zone) == "2096-10-22..2096-10-22 exact relative none")
        let late = day("2096-10-10", hour: 1)
        guard case .span(let s) = SpokenReading.read("열두 일 뒤", now: late, zone: west, context: .empty) else { Issue.record("읽지 못함"); return }
        #expect(text(s.from, in: west) == "2096-10-21")
    }

    /// 그대로인 말.
    @Test(arguments: [
        ("열 달 뒤", "2097-08-01..2097-08-31 month relative none"),
        ("두 달 뒤", "2096-12-01..2096-12-31 month relative none"),
        ("한두 달 뒤", "2096-11-01..2096-12-31 circa relative soft"),
        ("한 열 달 전", "2095-12-01..2095-12-31 month relative none"),
        ("열흘 뒤", "2096-10-20..2096-10-20 exact relative none"),
        ("스무 해 전", "2076-01-01..2076-12-31 year relative none"),
        ("여남은 날 뒤", "2096-10-20..2096-10-22 circa relative soft"),
        ("스물두 살 때", "ask:needsBirth"),
        ("열두 시", "ask:noExpression"),
        ("12개월 뒤", "2097-10-01..2097-10-31 month relative none"),
        ("진열 두 달 뒤", "2096-12-01..2096-12-31 month relative none"),
        ("진열한 일 뒤", "ask:noExpression"),
        ("치열한 일 년 전", "2095-01-01..2095-12-31 year relative none"),
        ("가게 열 두 달 전", "2096-08-01..2096-08-31 month relative none"),
        ("문을 열 두 달 전", "2096-08-01..2096-08-31 month relative none"),
        ("회사 쉰 한 달", "ask:noExpression"),
    ])
    func unchanged(_ s: String, _ expect: String) { #expect(reading(s) == expect, "\(s)") }

    /// 앞 낱말의 끝 글자(「동생이 · 친구 · 회사」)는 빈칸 건너 「십」과 붙어 겹수가 되지 않는다.
    @Test(arguments: [
        ("동생이 십 년 전", "2086-01-01..2086-12-31 year relative none"),
        ("친구 십 년 전", "2086-01-01..2086-12-31 year relative none"),
        ("회사 십 년 전", "2086-01-01..2086-12-31 year relative none"),
        ("친구십년 전", "2086-01-01..2086-12-31 year relative none"),
        ("우리 사이 십 년 전","2086-01-01..2086-12-31 year relative none"),
        ("교육 십 년 전", "2086-01-01..2086-12-31 year relative none"),
        ("선수 십 년 전", "2086-01-01..2086-12-31 year relative none"),
        ("공백 십 년 전", "2086-01-01..2086-12-31 year relative none"),
        ("휴일 이십 년 전", "2076-01-01..2076-12-31 year relative none"),
        ("직장인 십일 년 전", "2085-01-01..2085-12-31 year relative none"),
        ("진열 한두 달 뒤", "2096-11-01..2096-12-31 circa relative soft"),
        ("이백 이십 년 전", "ask:noExpression"),
        ("오륙십 년 전", "ask:noExpression"),
    ])
    func wordsStayApart(_ s: String, _ expect: String) { #expect(reading(s) == expect, "\(s)") }

    /// 겹수 꼴의 낱말은 값 표에 있다 — 십 단위와 낱수를 모두 곱해 수로 읽는다.
    @Test func everyCompoundWordHasAValue() {
        let w = Words.shared, p = w.patterns
        func parts(_ f: String) -> [String] { f.dropFirst(3).dropLast().split(separator: "|").map(String.init) }
        #expect(Set(parts(p.compoundTen)) == Set(w.nativeTens.keys).subtracting(["스무"]))
        for ten in parts(p.compoundTen) {
            for one in parts(p.compoundOne) {
                let value = w.nativeCount[one] ?? w.nativeOnes[one]
                #expect(value != nil && w.number(ten + one) == value.map { w.nativeTens[ten]! + $0 }, "\(ten)\(one)")
            }
        }
    }

    /// 끝자리 없는 십 단위도 수다 — 「쉰」은 해 · 년 · 살 앞에서만.
    @Test func roundTensHaveAValue() {
        for (word, n) in [("스무", 20), ("스물", 20), ("서른", 30), ("마흔", 40), ("쉰", 50), ("예순", 60), ("일흔", 70), ("여든", 80), ("아흔", 90)] {
            for unit in ["해 전", "년 뒤"] {
                #expect(!reading("\(n)\(unit)").hasPrefix("ask:"), "\(n)\(unit)")
                #expect(reading("\(word) \(unit)") == reading("\(n)\(unit)"), "\(word) \(unit)")
            }
        }
    }

    /// 흐린 겹수 · 백 단위가 붙은 수는 날을 내지 않는다(뒤 글자만 읽지 않는다).
    @Test(arguments: [
        "열두어 달 뒤", "열 몇 달 전", "열한두 달 뒤", "열두세 달 뒤", "열서너 달 뒤", "열댓 달 전", "열대여섯 달 전", "스무남은 해 전", "스물댓 해 전",
        "이삼십 년 전", "사오십 년 뒤", "수십 년 전", "몇십 년 전", "이십 몇 년 전", "십몇 년 전", "백이십 년 전", "결혼하고 열한두 달 뒤에",
    ])
    func vagueNumberGivesNoDay(_ s: String) { #expect(reading(s).hasPrefix("ask:"), "\(s) → \(reading(s))") }

    /// 말한 글자는 그대로 낸다(겹수를 숫자로 바꿔 내지 않는다).
    @Test func phraseKeepsTheWords() {
        guard case .span(let s) = SpokenReading.read("우리 열두 달 뒤에 보자", now: day("2096-10-10"), zone: zone, context: .empty) else { Issue.record("읽지 못함"); return }
        #expect(s.phrase == "열두달뒤")
    }
}
