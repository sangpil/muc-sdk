import Foundation
import SpokenBase

/// 수를 이루는 토막.
enum NumeralToken: Equatable {
    /// 아라비아 수 — 소수면 뒤에 자리 글자가 와야 선다(「1.5만」).
    case digits(Double)
    /// 한자어 수 한 글자(「일 … 구」).
    case digit(Double)
    /// 묶음 안의 자리(「십 · 백 · 천」).
    case power(Double)
    /// 묶음(「만 · 억 · 조」).
    case group(Double)

    var isUnit: Bool { switch self { case .power, .group: true; case .digits, .digit: false } }
}

/// 자리 차례대로 쌓는 수 — 차례가 어긋나면(「이삼」 · 「십백」 · 「3만 4만」) 받지 않는다.
struct NumeralStack {
    private var total = 0.0, section = 0.0
    private var held: Double?
    private var power = Double.infinity, group = Double.infinity
    private(set) var last: NumeralToken?
    private(set) var hasUnit = false, hasGroup = false, hasArabic = false, hasDigit = false

    mutating func push(_ token: NumeralToken) -> Bool {
        switch token {
        case .digits(let n), .digit(let n):
            guard held == nil, n < power, n < group else { return false }
            held = n
            hasDigit = true
            if case .digits = token { hasArabic = true }
        case .power(let p):
            guard p < power, held != 0 else { return false }
            section += (held ?? 1) * p
            (held, power, hasUnit) = (nil, p, true)
        case .group(let g):
            guard g < group, held != 0 else { return false }
            let front = section + (held ?? 0)
            total += (front == 0 ? 1 : front) * g
            (section, held, power, group, hasUnit, hasGroup) = (0, nil, .infinity, g, true, true)
        }
        last = token
        return true
    }

    mutating func push(_ tokens: [NumeralToken]) -> Bool {
        for t in tokens where !push(t) { return false }
        return true
    }

    /// 말한 글자 그대로의 수(「일억삼천」 = 100,003,000).
    var literal: Double? { whole(total + section + (held ?? 0)) }

    /// 돈으로 말한 수 — 억 · 조 뒤에 묶음 글자 없이 자리 글자로 끝난 수나 네 자리 아라비아 수는 바로 아래 묶음의 수다(「1억 2천」 = 1억 2천만 · 「2억 500」의 500 은 그대로).
    var value: Double? {
        let rest = section + (held ?? 0)
        guard hasGroup, group > 10_000, rest > 0, rest < 10_000, held == nil || endsInFourDigits else { return literal }
        return whole(total + rest * group / 10_000)
    }

    /// 이 아래의 바른수만 낸다 — `Double` 이 원 하나까지 가르고 `Int` 로 옮길 수 있는 크기다.
    static let limit = 1e15
    private func whole(_ v: Double) -> Double? { v > 0 && v < Self.limit && v == v.rounded() ? v : nil }

    /// 억 · 조 뒤에 선 네 자리 아라비아 수(「1억 5000」)인가.
    var endsInFourDigits: Bool { hasGroup && group > 10_000 && (held ?? 0) >= 1_000 }
}

/// 글자를 수의 토막으로 가르는 손.
struct NumeralLetters: Sendable {
    let digits, places, groups: [Character: Double]

    static let shared = NumeralLetters(NumberWords.shared)

    init(_ words: NumberWords) {
        func table(_ t: [String: Int]) -> [Character: Double] { Dictionary(uniqueKeysWithValues: t.map { (Character($0.key), Double($0.value)) }) }
        digits = table(words.sinoCount.filter { $0.value < 10 })
        places = table(words.sinoPlaces)
        groups = table(words.sinoGroups)
    }

    static func isArabic(_ c: Character) -> Bool { c.isASCII && c.isNumber }
    func isLetter(_ c: Character) -> Bool { digits[c] != nil || places[c] != nil || groups[c] != nil }

    /// 토막 한 줄 — 쉼표는 세 자리마다 선 것만 · 수의 꼴이 아니면 nil.
    func tokens(_ run: ArraySlice<Character>) -> [NumeralToken]? {
        var out: [NumeralToken] = []
        var i = run.startIndex
        while i < run.endIndex {
            if Self.isArabic(run[i]) {
                var j = i
                while j < run.endIndex, Self.isArabic(run[j]) || run[j] == "," || run[j] == "." { j += 1 }
                guard let n = Self.arabic(String(run[i..<j])) else { return nil }
                out.append(.digits(n))
                i = j
                continue
            }
            if let d = digits[run[i]] { out.append(.digit(d)) }
            else if let p = places[run[i]] { out.append(.power(p)) }
            else if let g = groups[run[i]] { out.append(.group(g)) }
            else { return nil }
            i += 1
        }
        return out.isEmpty ? nil : out
    }

    static func arabic(_ s: String) -> Double? {
        let parts = s.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count <= 2, let whole = parts.first, !whole.isEmpty, s.count <= 20 else { return nil }
        let threes = whole.split(separator: ",", omittingEmptySubsequences: false)
        if threes.count > 1 { guard (1...3).contains(threes[0].count), threes.dropFirst().allSatisfy({ $0.count == 3 }) else { return nil } }
        if parts.count == 2 { guard !parts[1].isEmpty, !parts[1].contains(",") else { return nil } }
        return Double(threes.joined() + (parts.count == 2 ? "." + parts[1] : ""))
    }
}
