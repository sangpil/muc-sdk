import Foundation
import Testing
@testable import SpokenTime

// 시험이 함께 쓰는 손 — 시간대 · 날 · 맥락 · 읽은 답의 글 · 수 낱말.

let zone = TimeZone(secondsFromGMT: 9 * 3600)!
func calendar(_ z: TimeZone = zone) -> Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = z; return c }
func day(_ s: String, hour: Int = 12, in z: TimeZone = zone) -> Date {
    let p = s.split(separator: "-").map { Int($0)! }
    return calendar(z).date(from: DateComponents(year: p[0], month: p[1], day: p[2], hour: hour))!
}
func text(_ d: Date, in z: TimeZone = zone) -> String {
    let c = calendar(z).dateComponents([.year, .month, .day], from: d)
    return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
}
let contexts: [String: SpokenReading.Context] = [
    "none": .empty,
    "born": .init(birth: day("2050-05-10")),
    "early": .init(birth: day("1950-01-10")),
    "full": .init(birth: day("2050-05-10"), anchors: [
        .init(key: "wedding", start: day("2081-10-10")), .init(key: "military-enlist", start: day("2070-03-10")),
        .init(key: "military-discharge", start: day("2071-09-10")), .init(key: "first-job", start: day("2075-01-10")),
        .init(key: "university", start: day("2069-03-02")),
    ]),
    "enlisted": .init(birth: day("2050-05-10"), anchors: [.init(key: "military-enlist", start: day("2070-03-10"))]),
]
let later = "2090-10-10"
/// 읽음 하나의 기대 글 — 구간 「첫 날..끝 날 정밀도 규칙 soft|none」 · 묻기 「ask:까닭[:키]」 · 「recurring」.
func answer(_ reading: SpokenReading, in z: TimeZone = zone) -> String {
    switch reading {
    case .span(let s): return "\(text(s.from, in: z))..\(text(s.to, in: z)) \(s.precision.rawValue) \(s.rule) \(s.soft ? "soft" : "none")"
    case .ask(let a): return "ask:\(a.reason.rawValue)" + (a.anchorKey.map { ":" + $0 } ?? "")
    case .recurring: return "recurring"
    }
}

/// `contexts` 의 맥락으로 읽은 답 — 앵커도 본다.
func said(_ sentence: String, _ context: String = "none", now: String = "2040-10-10", direction: SpokenReading.Direction = .past) -> String {
    let reading = SpokenReading.read(sentence, now: day(now), zone: zone, context: contexts[context]!, direction: direction)
    if case .span(let s) = reading { #expect(s.anchor == s.from, "앵커는 늘 구간 첫 날 — \(sentence)") }
    return answer(reading)
}

/// 맥락 없이 읽은 답.
func reading(_ sentence: String, now: String = "2096-10-10", hour: Int = 12, direction: SpokenReading.Direction = .past, in z: TimeZone = zone) -> String {
    answer(SpokenReading.read(sentence, now: day(now, hour: hour, in: z), zone: z, context: .empty, direction: direction), in: z)
}

/// 주어진 맥락으로 읽은 답 — 앵커 · 자리표 글자도 함께 보고, 묻기의 후보가 있으면 뒤에 「{첫 날..끝 날,…}」.
func told(_ sentence: String, context: SpokenReading.Context, direction: SpokenReading.Direction = .past) -> String {
    let reading = SpokenReading.read(sentence, now: day("2096-10-10"), zone: zone, context: context, direction: direction)
    switch reading {
    case .span(let s):
        #expect(s.anchor == s.from, "앵커는 늘 구간 첫 날 — \(sentence)")
        #expect(!s.phrase.unicodeScalars.contains { (0xE000...0xF8FF).contains($0.value) }, "자리표 글자가 새지 않는다 — \(sentence)")
        return answer(reading)
    case .ask(let a):
        return answer(reading) + (a.candidates.isEmpty ? "" : "{" + a.candidates.map { "\(text($0.from))..\(text($0.to))" }.joined(separator: ",") + "}")
    case .recurring: return answer(reading)
    }
}

/// 수 낱말 — 토박이(「스물한」)와 한자(「이십일」). 0 … 99.
enum SpelledNumbers {
    private static let ones = ["", "한", "두", "세", "네", "다섯", "여섯", "일곱", "여덟", "아홉"]
    private static let tens = ["", "열", "스물", "서른", "마흔", "쉰", "예순", "일흔", "여든", "아흔"]
    private static let digits = ["", "일", "이", "삼", "사", "오", "육", "칠", "팔", "구"]
    static func native(_ n: Int) -> String { n == 20 ? "스무" : tens[n / 10] + ones[n % 10] }
    static func sino(_ n: Int) -> String { (n >= 20 ? digits[n / 10] : "") + (n >= 10 ? "십" : "") + digits[n % 10] }
}

/// 저장 꼴 한 줄 — 「날 정밀도」.
func shown(_ d: SpokenReading.Day) -> String { "\(d.text) \(d.precision.rawValue)" }

/// 꼴에서 앞뒤 보기를 걷은 글.
func withoutLookarounds(_ pattern: String) -> String {
    var s = pattern
    while let r = s.range(of: #"\(\?<?[=!]"#, options: .regularExpression) {
        var depth = 0, i = r.lowerBound
        while i < s.index(before: s.endIndex) {
            if s[i] == "(" { depth += 1 } else if s[i] == ")" { depth -= 1; if depth == 0 { break } }
            i = s.index(after: i)
        }
        s.removeSubrange(r.lowerBound...i)
    }
    return s
}

/// 낱말 고름 꼴의 낱말 — 앞뒤 보기 · 겉 묶음을 걷고 갈라, 한글(과 빈칸)만인 것.
func listed(_ pattern: String) -> [String] {
    var s = withoutLookarounds(pattern).replacingOccurrences(of: #"\s{0,2}"#, with: " ").replacingOccurrences(of: "(?:식)?", with: "")
    if s.hasPrefix("(?:"), s.hasSuffix(")") { s = String(s.dropFirst(3).dropLast()) }
    return s.split(separator: "|").map(String.init).filter { $0.unicodeScalars.allSatisfy { $0 == " " || (0xAC00...0xD7A3).contains($0.value) } }
}
