import Foundation

// 수 글자를 쌓아 수로 읽는 손 — 돈 읽기와 때 읽기가 함께 쓴다. 글자의 값은 `NumberWords` 의 표에서 온다.

/// 수를 이루는 토막.
package enum NumeralToken: Equatable {
    /// 아라비아 수 — 소수면 뒤에 자리 글자가 와야 선다(「1.5만」).
    case digits(Double)
    /// 한자어 수 한 글자(「일 … 구」).
    case digit(Double)
    /// 묶음 안의 자리(「십 · 백 · 천」).
    case power(Double)
    /// 묶음(「만 · 억 · 조」).
    case group(Double)

    package var isUnit: Bool { switch self { case .power, .group: true; case .digits, .digit: false } }
}

/// 자리 차례대로 쌓는 수 — 차례가 어긋나면(「이삼」 · 「십백」 · 「3만 4만」) 받지 않는다.
package struct NumeralStack {
    package private(set) var total = 0.0, section = 0.0
    package private(set) var held: Double?
    package private(set) var group = Double.infinity
    private var power = Double.infinity
    package private(set) var last: NumeralToken?
    package private(set) var hasUnit = false, hasGroup = false, hasArabic = false, hasDigit = false

    package mutating func push(_ token: NumeralToken) -> Bool {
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

    /// 쌓은 것이 없는 더미.
    package init() {}

    /// 붙어 선 수 글자 한 덩이(「이십삼만 · 3만5천」) — 수의 꼴이 아니면 nil.
    package init?(_ run: ArraySlice<Character>) {
        guard let tokens = NumeralLetters.shared.tokens(run), push(tokens) else { return nil }
    }

    /// 한자어 수로만 적은 낱말(「이천팔십 · 삼만」) — 다른 글자가 들면 nil.
    package init?(word: String) {
        let run = Array(word)
        guard run.allSatisfy(NumeralLetters.shared.isLetter) else { return nil }
        self.init(run[...])
    }

    package mutating func push(_ tokens: [NumeralToken]) -> Bool {
        for t in tokens where !push(t) { return false }
        return true
    }

    /// 말한 글자 그대로의 수(「일억삼천」 = 100,003,000).
    package var value: Double? { Self.whole(total + section + (held ?? 0)) }

    /// 이 아래의 바른수만 낸다 — `Double` 이 원 하나까지 가르는 크기다(2의 53제곱).
    package static let limit = 0x1p53

    /// 바른수만 — 소수에 자리를 곱하며 생긴 끝자리 오차(「1.1백」 = 110.00000000000001)는 지운다.
    package static func whole(_ v: Double) -> Double? {
        let n = v.rounded()
        return n > 0 && n < limit && abs(v - n) <= 8 * v.ulp ? n : nil
    }
}

/// 글자를 수의 토막으로 가르는 손.
package struct NumeralLetters: Sendable {
    package let digits, places, groups: [Character: Double]

    package static let shared = NumeralLetters(NumberWords.shared)

    init(_ words: NumberWords) {
        func table(_ t: [String: Int]) -> [Character: Double] { Dictionary(uniqueKeysWithValues: t.map { (Character($0.key), Double($0.value)) }) }
        digits = table(words.sinoCount.filter { $0.value < 10 })
        places = table(words.sinoPlaces)
        groups = table(words.sinoGroups)
    }

    package static func isArabic(_ c: Character) -> Bool { c.isASCII && c.isNumber }
    package func isLetter(_ c: Character) -> Bool { digits[c] != nil || places[c] != nil || groups[c] != nil }

    /// 토막 한 줄 — 쉼표는 세 자리마다 선 것만 · 수의 꼴이 아니면 nil.
    package func tokens(_ run: ArraySlice<Character>) -> [NumeralToken]? {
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
