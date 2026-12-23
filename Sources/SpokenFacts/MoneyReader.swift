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
        // 맞은 자리를 글자의 차례로 — 앞자리에서 이어 센다(처음부터 다시 세면 긴 글에서 느려진다)
        var at = s.startIndex, n = 0
        masked = Rx.all(s, words.patterns.notMoney).map { r in
            let from = n + s.distance(from: at, to: r.lowerBound)
            (at, n) = (r.upperBound, from + s.distance(from: r.lowerBound, to: r.upperBound))
            return from..<n
        }
    }

    /// 읽은 금액. `about` 은 그 금액을 말하는 자리(금액부터 다음 금액이나 문장 끝까지), `others` 는 다른 금액들의 그 자리다.
    struct Reading { let value: Int?; let about: Range<Int>; let others: [Range<Int>] }

    /// 처음 말한 금액 — 그것이 하나로 읽히지 않으면 뒤의 금액으로 메우지 않는다.
    func read() -> Reading? {
        let said = phrases()
        guard let first = said.first else { return nil }
        let abouts = abouts(said)
        func reading(_ value: Int?, _ k: Int) -> Reading { Reading(value: value, about: abouts[k], others: abouts.enumerated().filter { $0.offset != k }.map(\.element)) }
        guard let each = first.value else { return reading(nil, 0) }
        guard isTag(first.range.upperBound) else { return reading(Int(each), 0) }
        let rest = String(c[first.range.upperBound..<abouts[0].upperBound])
        // 「3만 원짜리를 2만 원에 샀다」 — 치른 값이 값표를 이긴다. 그 물건을 이미 사고 · 받고 · 판 뒤의 금액은 다른 일의 것이다
        if said.count > 1, abouts[0].upperBound == said[1].range.lowerBound, Rx.has(tail(said[1].range.upperBound), words.patterns.paid), !Rx.has(rest, words.patterns.settled) {
            return reading(said[1].value.map { Int($0) }, 1)
        }
        return reading(pieces(each, rest), 0)
    }

    /// 금액마다 그것을 말하는 자리 — 금액부터 다음 금액이나 문장 끝까지.
    private func abouts(_ said: [Phrase]) -> [Range<Int>] {
        said.enumerated().map { k, p in
            let next = k + 1 < said.count ? said[k + 1].range.lowerBound : c.count
            var end = p.range.upperBound
            while end < next, !Sentence.ends(c, end) { end += 1 }
            return p.range.lowerBound..<end
        }
    }

    /// 금액의 방향 — 금액을 말하는 자리의 말이 먼저이고, 없으면 그 문장의 나머지, 그래도 없으면 글의 나머지다. 다른 금액을 말하는 자리는 보지 않는다.
    func direction() -> SpokenMoney.Direction {
        guard let r = read() else { return way(String(c)) ?? .unknown }
        let whole = sentence(r.about.lowerBound), said = String(c[r.about]), lead = String(c[whole.lowerBound..<r.about.lowerBound]), p = words.patterns
        if Rx.has(said, p.given) {
            // 가까운 사람이 준 돈은 들어온 돈이고, 그 사람이 남에게 준 돈은 내 돈이 아니다
            if Rx.has(lead, p.giverToOther) { return .unknown }
            if Rx.has(lead, p.giver) { return Rx.has(said, p.toOther) ? .unknown : .incoming }
        }
        if let w = way(said) { return w }
        if Rx.has(lead, p.givenBy) { return .incoming }
        return way(outside(r, whole)) ?? way(outside(r, 0..<c.count)) ?? .unknown
    }

    /// 그 자리에서 다른 금액들을 말하는 자리를 뺀 글.
    private func outside(_ r: Reading, _ whole: Range<Int>) -> String {
        var out = "", at = whole.lowerBound
        for o in r.others where o.lowerBound >= at && o.lowerBound < whole.upperBound {
            out += String(c[at..<o.lowerBound]) + " "
            at = o.upperBound
        }
        return at < whole.upperBound ? out + String(c[at..<whole.upperBound]) : out
    }

    /// 값표에 개수를 곱한 값 — 개수가 하나로 읽히지 않거나 셈이 넘치면 nil.
    private func pieces(_ each: Double, _ rest: String) -> Int? {
        let n: Double
        switch PieceReader(rest, words: words).read() {
        case .none: n = 1
        case .unclear: return nil
        case .count(let k): n = Double(k)
        }
        let v = (each * n * (Rx.has(rest, words.patterns.half) ? 0.5 : 1)).rounded()
        return v < NumeralStack.limit ? Int(v) : nil
    }

    // ── 금액의 자리

    /// 말한 차례대로 — 「원」을 단 금액과, 「원」 없이 만 · 억으로 말한 금액(「95만」).
    /// 「원」을 단 금액이 글에 있으면 「원」 없는 수는 돈인 것이 뚜렷할 때만 금액이다(「월세 95만 냈고 …」 — 「구독자 3만 넘어서 …」는 아니다).
    private func phrases() -> [Phrase] {
        let won = scan(won: true), bare = scan(won: false)
        guard !won.isEmpty else { return bare }
        var out: [Phrase] = [], k = 0
        for (j, b) in bare.enumerated() {
            while k < won.count, won[k].range.upperBound <= b.range.lowerBound { out.append(won[k]); k += 1 }
            if k < won.count, won[k].range.overlaps(b.range) { continue }
            let next = min(k < won.count ? won[k].range.lowerBound : c.count, j + 1 < bare.count ? bare[j + 1].range.lowerBound : c.count)
            if isMoney(b, before: next, after: out.last) { out.append(b) }
        }
        return out + won[k...]
    }

    /// 「원」 없는 수가 돈인 것이 뚜렷한가 — 앞이 돈 이름이거나(「월세 95만」) 뒤에서 돈이 움직이거나(「3만 썼다」) 값표에 치른 값이다(「3만 원짜리를 2만에」).
    private func isMoney(_ b: Phrase, before next: Int, after last: Phrase?) -> Bool {
        let from = b.range.lowerBound, p = words.patterns
        if Rx.has(String(c[max(0, from - 12)..<from]), p.moneyLead) { return true }
        if let last, isTag(last.range.upperBound), Rx.has(tail(b.range.upperBound), p.paid) { return true }
        let near = c[from..<min(next, b.range.upperBound + 40)]
        return way(String(c[from..<(near.indices.first { Sentence.ends(c, $0) } ?? near.endIndex)])) != nil
    }

    /// 말이 이르는 돈의 방향 — 나간 말이 들어온 말을 이긴다 · 말이 없으면 nil.
    private func way(_ s: String) -> SpokenMoney.Direction? {
        if Rx.has(s, words.patterns.outgoing) { return .outgoing }
        return Rx.has(s, words.patterns.incoming) ? .incoming : nil
    }

    /// 앞에서부터 — `won` 이면 「원」을 단 것, 아니면 「원」 없이 만 · 억으로 말한 아라비아 수.
    private func scan(won: Bool) -> [Phrase] {
        var out: [Phrase] = []
        var i = 0, m = 0
        while i < c.count {
            guard isNumberLike(i) else { i += 1; continue }
            let end = runEnd(i)
            while m < masked.count, masked[m].upperBound <= i { m += 1 }
            if m < masked.count, masked[m].contains(i) { i = max(end, masked[m].upperBound); continue }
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

    /// 띄어 쓴 뒷자리를 잇는다(「3만 5천」 · 「25 만」 · 「이백 오십만」 · 「이십 삼 만」) — 가장 긴 수.
    private func extend(_ first: NumeralStack, from end: Int, won: Bool) -> (stack: NumeralStack, end: Int) {
        var stack = first, end = end
        while let next = nextRun(end), let tokens = letters.tokens(c[next]), joins(stack, tokens, won: won) || isLeading(stack, tokens, next.upperBound) {
            var longer = stack
            guard longer.push(tokens) else { break }
            (stack, end) = (longer, next.upperBound)
        }
        return (stack, end)
    }

    /// 빈칸 뒤의 수 덩이 — 줄이 바뀌면 다른 문장이다.
    private func nextRun(_ end: Int) -> Range<Int>? {
        let j = skipSpaces(end)
        guard j > end, j < c.count, isNumberLike(j) else { return nil }
        return j..<runEnd(j)
    }

    private func skipSpaces(_ i: Int) -> Int {
        var j = i
        while j < c.count, c[j].isWhitespace, !c[j].isNewline { j += 1 }
        return j
    }

    /// 자리 글자 뒤의 낱자가 그 뒤의 묶음을 세는가(「이십 삼 만」의 삼).
    private func isLeading(_ stack: NumeralStack, _ next: [NumeralToken], _ end: Int) -> Bool {
        guard case .power = stack.last, next.count == 1, case .digit = next[0], let after = nextRun(end), let unit = letters.tokens(c[after])?.first else { return false }
        return unit.isUnit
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
            // 「3천 5백 · 이백 오십만」
            if next.count > 1, case .power = next[1] { return true }
            if case .digits(let n) = first { return n >= 10 && stack.hasArabic }
            // 「이십 삼만」
            return next.count > 1 && next[1].isUnit
        case .digit, .digits: return first.isUnit
        case nil: return false
        }
    }

    /// 「원」이 선 자리의 끝 — `gap` 은 그 앞에 빈칸이 있었나.
    private func wonAfter(_ end: Int) -> (end: Int, gap: Bool)? {
        var j = end
        if j < c.count, String(c[j]) == words.over { j += 1 }
        let start = j
        j = skipSpaces(j)
        guard j < c.count, String(c[j]) == words.won, !Rx.has(tail(j + 1), words.patterns.wonWord) else { return nil }
        // 「12:30 원고료」 — 띄어 쓴 「원…」은 그 글자로 시작하는 이름씨가 흔하다
        if j > start, Rx.has(tail(j + 1), words.patterns.wonNoun) { return nil }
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
              !Rx.has(tail(n.end), words.patterns.otherUnit), !Rx.has(String(c[max(0, s - 12)..<s]), words.patterns.countLead) else { return nil }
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

    /// 「…짜리」인가.
    private func isTag(_ end: Int) -> Bool { Rx.has(tail(end), words.patterns.tag) }

    // ── 문장

    /// `i` 가 든 문장.
    private func sentence(_ i: Int) -> Range<Int> {
        var from = min(i, c.count), to = from
        while from > 0, !Sentence.ends(c, from - 1) { from -= 1 }
        while to < c.count, !Sentence.ends(c, to) { to += 1 }
        return from..<to
    }
}
