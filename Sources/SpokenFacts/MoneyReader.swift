import Foundation
import SpokenBase

/// 문장에서 돈을 읽는 손 — 원문의 띄어쓰기를 그대로 두고 읽는다(빈칸을 지우면 앞말의 끝 글자가 수로 붙는다: 「친구 만 원」).
struct MoneyReader {
    /// 금액을 말한 자리. `value` 가 nil 이면 말했으나 하나로 읽히지 않는다(「몇 만 원」 · 「5, 6만 원」).
    struct Phrase { let value: Double?; let range: Range<Int> }

    let c: [Character]
    let words: FactWords
    let letters = NumeralLetters.shared
    /// 금액처럼 생겼으나 돈이 아닌 자리(「만원 버스」).
    private let masked: [Range<Int>]

    init(_ sentence: String, words: FactWords = .shared) {
        let s = sentence.precomposedStringWithCanonicalMapping
        c = Array(s)
        self.words = words
        masked = Rx.all(s, words.patterns.notMoney).map { s.distance(from: s.startIndex, to: $0.lowerBound)..<s.distance(from: s.startIndex, to: $0.upperBound) }
    }

    /// 처음 말한 금액 — 그것이 하나로 읽히지 않으면 뒤의 금액으로 메우지 않는다. `about` 은 그 금액을 말하는 자리(금액부터 다음 금액이나 문장 끝까지)다.
    func read() -> (value: Int?, about: Range<Int>)? {
        let won = phrases(won: true)
        let bare = won.isEmpty || isTag(won[0].range.upperBound) ? phrases(won: false) : []
        guard let first = won.first ?? bare.first else { return nil }
        let later = (won + bare).filter { $0.range.lowerBound >= first.range.upperBound }.sorted { $0.range.lowerBound < $1.range.lowerBound }
        let stop = sentence(first.range.lowerBound).upperBound
        let about = first.range.lowerBound..<min(stop, later.first?.range.lowerBound ?? stop)
        return (settle(first, later: later, stop: stop).map { Int($0.rounded()) }, about)
    }

    // ── 금액의 자리

    /// 앞에서부터 — `won` 이면 「원」을 단 것, 아니면 「원」 없이 만 · 억으로 말한 아라비아 수(「95만」).
    private func phrases(won: Bool) -> [Phrase] {
        var out: [Phrase] = []
        var i = 0
        while i < c.count {
            guard isNumberLike(i) else { i += 1; continue }
            let end = runEnd(i)
            if let m = masked.first(where: { $0.contains(i) }) { i = max(end, m.upperBound); continue }
            if let p = starts(i, end).lazy.compactMap({ phrase(from: $0, runEnd: end, won: won) }).first ?? (won ? unclear(i, end) : nil) {
                out.append(p)
                i = max(end, p.range.upperBound)
            } else { i = end }
        }
        return out
    }

    private func isNumberLike(_ i: Int) -> Bool { NumeralLetters.isArabic(c[i]) || letters.isLetter(c[i]) }

    /// 붙어 선 수 글자의 끝 — 쉼표 · 소수점은 아라비아 수 사이의 것만.
    private func runEnd(_ i: Int) -> Int {
        var j = i
        while j < c.count {
            if isNumberLike(j) { j += 1; continue }
            guard c[j] == "," || c[j] == ".", j > i, NumeralLetters.isArabic(c[j - 1]), j + 1 < c.count, NumeralLetters.isArabic(c[j + 1]) else { break }
            j += 1
        }
        return j
    }

    /// 한 덩이에서 수가 시작할 수 있는 자리 — 온 덩이 · 날 뒤(「5일3만」) · 앞 낱말의 끝 글자 뒤(「회사12만 · 친구만」).
    private func starts(_ i: Int, _ end: Int) -> [Int] {
        if i > 0, Rx.has(String(c[(i - 1)...i]), words.patterns.numberedNoun) { return i + 1 < end ? [i + 1] : [] }
        var out = [i]
        if NumeralLetters.isArabic(c[i]) {
            if let d = c[i..<end].firstIndex(where: { !NumeralLetters.isArabic($0) }), String(c[d]) == words.dayMark, d + 1 < end { out.append(d + 1) }
        } else if let a = c[i..<end].firstIndex(where: NumeralLetters.isArabic) { out.append(a) }
        return out
    }

    private func phrase(from s: Int, runEnd end: Int, won: Bool) -> Phrase? {
        let glued = s > 0 && c[s - 1].isLetter
        var stack = NumeralStack()
        guard let tokens = letters.tokens(c[s..<end]), stack.push(tokens) else { return nil }
        let lone = tokens.count == 1 && !stack.hasUnit && !stack.hasArabic
        // 앞말에 붙은 낱글자(「친구」의 구)와 자리 글자(「너만」의 만)는 뒤의 수를 끌어오지 않는다
        let whole = glued && (lone || !stack.hasDigit) ? (stack: stack, end: end) : extend(stack, from: end, won: won)
        return won ? wonPhrase(s, whole, runEnd: end, glued: glued, lone: lone) : barePhrase(s, whole)
    }

    /// 띄어 쓴 뒷자리를 잇는다(「3만 5천」 · 「25 만」 · 「이백 오십만」) — 가장 긴 수.
    private func extend(_ first: NumeralStack, from end: Int, won: Bool) -> (stack: NumeralStack, end: Int) {
        var stack = first, end = end
        while let next = nextRun(end), let tokens = letters.tokens(c[next]), joins(stack, tokens, won: won) {
            var longer = stack
            guard longer.push(tokens) else { break }
            (stack, end) = (longer, next.upperBound)
        }
        return (stack, end)
    }

    private func nextRun(_ end: Int) -> Range<Int>? {
        var j = end
        while j < c.count, c[j].isWhitespace { j += 1 }
        guard j > end, j < c.count, isNumberLike(j) else { return nil }
        return j..<runEnd(j)
    }

    /// 빈칸 뒤의 토막이 앞의 수를 잇는가 — 자리 글자 없는 낱자(「이 · 오」)와 「원」 없는 말의 작은 수(「3만 5개」)는 잇지 않는다.
    private func joins(_ stack: NumeralStack, _ next: [NumeralToken], won: Bool) -> Bool {
        guard let first = next.first else { return false }
        switch stack.last {
        case .group:
            guard next.count == 1 else { return true }
            return switch first {
            case .digits(let n): won || n >= 100
            case .digit: false
            case .power, .group: true
            }
        case .power:
            if first.isUnit { return true }
            if next.count > 1, case .power = next[1] { return true }
            if case .digits(let n) = first { return n >= 10 && stack.hasArabic }
            return false
        case .digit, .digits: return first.isUnit
        case nil: return false
        }
    }

    /// 「원」이 선 자리의 끝 — `gap` 은 그 앞에 빈칸이 있었나.
    private func wonAfter(_ end: Int) -> (end: Int, gap: Bool)? {
        var j = end
        if j < c.count, String(c[j]) == words.over { j += 1 }
        let start = j
        while j < c.count, c[j].isWhitespace { j += 1 }
        guard j < c.count, String(c[j]) == words.won, !Rx.has(tail(j + 1), words.patterns.wonWord) else { return nil }
        return (j + 1, j > start)
    }

    private func wonPhrase(_ s: Int, _ n: (stack: NumeralStack, end: Int), runEnd: Int, glued: Bool, lone: Bool) -> Phrase? {
        guard n.stack.hasUnit || n.stack.hasArabic, let won = wonAfter(n.end) else { return nil }
        let range = s..<won.end
        if glued, !n.stack.hasArabic {
            // 「너만 원했다」 · 「그것만 원한다」 — 붙은 자리 글자는 앞말의 토씨다
            if won.gap, !n.stack.hasDigit || Rx.has(tail(won.end), words.patterns.wanting) { return nil }
            // 「월급이백만원」 — 임자 토씨로도 수로도 읽힌다
            if isThis(s), Hangul.hasFinal(c[s - 1]) { return Phrase(value: nil, range: range) }
        }
        // 「이 만 원」 — 가리키는 말로도 수로도 읽힌다
        if !glued, lone, isThis(s), n.end > runEnd { return Phrase(value: nil, range: range) }
        return Phrase(value: isUnclear(before: s, after: won.end) ? nil : n.stack.value, range: range)
    }

    private func barePhrase(_ s: Int, _ n: (stack: NumeralStack, end: Int)) -> Phrase? {
        guard NumeralLetters.isArabic(c[s]), n.stack.hasGroup, n.stack.last?.isUnit == true || n.stack.endsInFourDigits,
              !Rx.has(tail(n.end), words.patterns.otherUnit) else { return nil }
        return Phrase(value: isUnclear(before: s, after: n.end) ? nil : n.stack.value, range: s..<n.end)
    }

    private func isThis(_ s: Int) -> Bool { String(c[s]) == words.this }

    /// 수의 꼴이 아닌 덩이 뒤에 「원」이 섰다(「이삼만 원」 · 「2,3만 원」) — 말한 금액이되 하나로 읽히지 않는다.
    private func unclear(_ s: Int, _ end: Int) -> Phrase? {
        guard c[s..<end].contains(where: { NumeralLetters.isArabic($0) || letters.places[$0] != nil || letters.groups[$0] != nil }), let won = wonAfter(end) else { return nil }
        return Phrase(value: nil, range: s..<won.end)
    }

    private func isUnclear(before s: Int, after end: Int) -> Bool {
        let head = String(c[max(0, s - 12)..<s])
        return Rx.has(head, words.patterns.vagueLead) || Rx.has(head, words.patterns.rangeLead) || Rx.has(tail(end), words.patterns.rangeTail)
    }

    /// `i` 부터의 글(꼴을 맞추기에 넉넉한 길이까지).
    private func tail(_ i: Int) -> String { String(c[min(i, c.count)..<min(i + 40, c.count)]) }

    // ── 「…짜리」 — 값표에 개수를 곱한다

    private func isTag(_ end: Int) -> Bool { Rx.has(tail(end), words.patterns.tag) }

    private func settle(_ p: Phrase, later: [Phrase], stop: Int) -> Double? {
        guard let each = p.value else { return nil }
        guard isTag(p.range.upperBound) else { return each }
        // 「3만 원짜리를 2만 원에 샀다」 — 치른 값이 값표를 이긴다
        if let paid = later.first(where: { $0.range.lowerBound < stop && Rx.has(tail($0.range.upperBound), words.patterns.paid) }) { return paid.value }
        let rest = String(c[p.range.upperBound..<stop])
        let half = Rx.has(rest, words.patterns.half) ? 0.5 : 1
        return switch PieceReader(rest, words: words).read() {
        case .none: each * half
        case .unclear: nil
        case .count(let n): each * Double(n) * half
        }
    }

    // ── 문장

    /// `i` 가 든 문장 — 소수점은 문장을 끊지 않는다.
    func sentence(_ i: Int) -> Range<Int> {
        func ends(_ k: Int) -> Bool {
            guard ".!?\n".contains(c[k]) else { return false }
            return !(c[k] == "." && k > 0 && NumeralLetters.isArabic(c[k - 1]) && k + 1 < c.count && NumeralLetters.isArabic(c[k + 1]))
        }
        var from = min(i, c.count), to = from
        while from > 0, !ends(from - 1) { from -= 1 }
        while to < c.count, !ends(to) { to += 1 }
        return from..<to
    }
}

/// 한글 음절의 받침.
enum Hangul {
    /// 받침의 차례(없으면 0) — 한글 음절이 아니면 nil.
    static func final(_ c: Character) -> Int? {
        guard let v = c.unicodeScalars.first?.value, (0xAC00...0xD7A3).contains(v) else { return nil }
        return Int(v - 0xAC00) % 28
    }
    static func hasFinal(_ c: Character) -> Bool { final(c) ?? 0 != 0 }
}
