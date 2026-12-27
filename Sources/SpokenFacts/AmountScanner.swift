import Foundation
import SpokenBase

/// 말한 금액 하나. `value` 가 nil 이면 말했으나 하나로 읽히지 않는다(「몇 만 원」 · 「5, 6만 원」).
struct Amount { let value: Double?; let range: Range<Int> }

/// 글에서 금액이 선 자리를 찾는 손 — 원문의 띄어쓰기를 그대로 두고 읽는다(빈칸을 지우면 앞말의 끝 글자가 수로 붙는다: 「친구 만 원」).
struct AmountScanner {
    /// 한글로만 말한 수에서 돈이 움직인 말까지의 글자 수(「삼만오천 정도 친구한테 보냈다」).
    private static let near = 14

    let text: MoneyText
    let deeds: Deeds
    private let letters = NumeralLetters.shared
    /// 금액처럼 생겼으나 돈이 아닌 자리(「만원 버스」).
    private let masked: [Range<Int>]
    private var c: [Character] { text.c }
    private var words: FactWords { text.words }
    private var p: FactWords.Patterns { text.p }

    init(_ text: MoneyText, deeds: Deeds) {
        (self.text, self.deeds) = (text, deeds)
        masked = text.places(text.p.notMoney)
    }

    /// 말한 차례대로 — 「원」을 단 금액과, 「원」 없이 만 · 억으로 말한 금액(「95만」).
    /// 「원」을 단 금액이 글에 있으면 「원」 없는 수는 돈인 것이 뚜렷할 때만 금액이다(「월세 95만 냈고 …」 — 「구독자 3만 넘어서 …」는 아니다).
    func amounts() -> [Amount] {
        let won = scan(won: true), bare = scan(won: false)
        guard !won.isEmpty else { return shortened(bare) }
        var out: [Amount] = [], k = 0
        for (j, b) in bare.enumerated() {
            while k < won.count, won[k].range.upperBound <= b.range.lowerBound { out.append(won[k]); k += 1 }
            if k < won.count, won[k].range.overlaps(b.range) { continue }
            let next = [k < won.count ? won[k] : nil, j + 1 < bare.count ? bare[j + 1] : nil].compactMap { $0.map { text.lead($0.range.lowerBound, from: b.range.upperBound) } }.min() ?? c.count
            if isMoney(b, before: next, after: out.last) { out.append(b) }
        }
        return shortened(out + won[k...])
    }

    /// 만으로 말한 금액 뒤에 만을 빼고 말한 값까지(「45만에 올라온 거 40으로 네고해서 샀다」) — 흥정하거나 사고판 말이 바로 뒤에 서고 앞 금액과 크기가 비슷할 때만이다.
    private func shortened(_ told: [Amount]) -> [Amount] {
        told.enumerated().flatMap { k, a -> [Amount] in
            let from = a.range.upperBound, end = min(k + 1 < told.count ? told[k + 1].range.lowerBound : c.count, from + MoneyText.reach)
            guard let v = a.value, v.truncatingRemainder(dividingBy: 10_000) == 0, from < end else { return [a] }
            let gap = text[from..<((from..<end).first { Sentence.ends(c, $0) } ?? end)]
            let clear = Rx.first(gap, p.short)
            guard let r = clear ?? Rx.first(gap, p.shortUnsure), let n = Double(r.g[0]).map({ $0 * 10_000 }), (v / 4...v * 2).contains(n) else { return [a] }
            let at = from + gap.distance(from: gap.startIndex, to: r.range.lowerBound)
            // 「코트 80만 원인데 55로 샀다」 — 값으로도 치수로도 읽힌다. 「패딩 60만 원인데 95로 샀다」의 95는 치수다
            if clear == nil, n >= v || Rx.has(gap, p.sized) { return [a] }
            return [a, Amount(value: clear == nil ? nil : n, range: at..<at + r.g[0].count)]
        }
    }

    /// 「원」 없는 수가 돈인 것이 뚜렷한가 — 앞이 돈 이름이거나(「월세 95만」) 뒤에서 돈이 움직이거나(「3만 썼다」) 값표에 치른 값이다(「3만 원짜리를 2만에」).
    private func isMoney(_ b: Amount, before next: Int, after last: Amount?) -> Bool {
        let from = b.range.lowerBound, end = b.range.upperBound
        if [p.moneyLead, p.shareLead].contains(where: { Rx.has(text.before(from), $0) }) { return true }
        let after = text.after(end)
        if last != nil, Rx.has(after, p.paid) { return true }
        if [p.tag, p.asked, p.stated, p.each].contains(where: { Rx.has(after, $0) }) || isListed(b, before: next) { return true }
        let near = from..<min(next, end + MoneyText.reach), stop = near.first { Sentence.ends(c, $0) } ?? near.upperBound
        return deeds.moves(in: from..<stop)
    }

    /// 다음 금액과 벌여 말한 금액인가(「3만5천, 간식 6만 원」 · 「할머니 5만 아빠 3만 원」) — 사이에 이름씨만 서고, 쉼표로 끊지 않았으면 만 아래까지 말한 수이거나 사람의 몫이다.
    private func isListed(_ b: Amount, before next: Int) -> Bool {
        guard next < c.count, let v = b.value else { return false }
        let gap = text[b.range.upperBound..<next]
        guard Rx.has(gap, p.listed) || PeopleReader.personWord(gap.trimmingCharacters(in: .whitespaces), words.people) != nil else { return false }
        return !Rx.has(gap, p.verbal) && (v.truncatingRemainder(dividingBy: 10_000) != 0 || Rx.has(gap, p.listMark) || PeopleReader(text.before(b.range.lowerBound), words: words).read().names.isEmpty == false)
    }

    /// 앞에서부터 — `won` 이면 「원」을 단 것, 아니면 「원」 없이 만 · 억으로 말한 아라비아 수.
    private func scan(won: Bool) -> [Amount] {
        var out: [Amount] = []
        var i = 0, m = 0
        while i < c.count {
            guard isNumberLike(i) else { i += 1; continue }
            let end = runEnd(i)
            while m < masked.count, masked[m].upperBound <= i { m += 1 }
            if m < masked.count, masked[m].contains(i) { i = max(end, masked[m].upperBound); continue }
            if let p = starts(i, end).lazy.compactMap({ amount(from: $0, runEnd: end, won: won) }).first ?? (won ? unclear(i, end) : nil) {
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
        // 「15만이라더니」 — 자리 글자 뒤의 「이」는 풀이말의 첫 글자다
        if j - i > 1, isThis(j - 1), letters.groups[c[j - 2]] != nil || letters.places[c[j - 2]] != nil && !isCounting(j), Rx.has(text.after(j - 1), p.isWord) { j -= 1 }
        return j
    }

    /// 띄어 쓴 만 · 억이나 「원」을 세는 낱자의 끝인가(「이십이 만 원 · 이십이 원」의 이).
    private func isCounting(_ end: Int) -> Bool {
        let j = skipSpaces(end)
        return j > end && j < c.count && (letters.groups[c[j]] != nil || String(c[j]) == words.won) && Rx.has(text.after(j + 1), p.unitAlone)
    }

    /// 한 덩이에서 수가 시작할 수 있는 자리 — 온 덩이 · 날 뒤(「5일3만」) · 앞 낱말의 끝 글자 뒤(「회사12만 · 친구만」).
    private func starts(_ i: Int, _ end: Int) -> [Int] {
        if i > 0, Rx.has(String(c[(i - 1)...i]), p.numberedNoun) { return i + 1 < end ? [i + 1] : [] }
        var out = [i]
        if NumeralLetters.isArabic(c[i]) {
            if let d = c[i..<end].firstIndex(where: { !NumeralLetters.isArabic($0) }), String(c[d]) == words.dayMark, d + 1 < end { out.append(d + 1) }
        } else if let a = c[i..<end].firstIndex(where: NumeralLetters.isArabic) { out.append(a) }
        return out
    }

    private func amount(from s: Int, runEnd end: Int, won: Bool) -> Amount? {
        let glued = s > 0 && c[s - 1].isLetter
        var stack = NumeralStack()
        guard let tokens = letters.tokens(c[s..<end]), stack.push(tokens) else { return nil }
        let lone = tokens.count == 1 && !stack.hasUnit && !stack.hasArabic
        // 앞말에 붙은 낱글자(「친구」의 구)와 자리 글자(「너만」의 만)는 뒤의 수를 끌어오지 않는다
        let whole = glued && (lone || !stack.hasDigit) ? (stack: stack, end: end) : extend(stack, from: end, won: won)
        return won ? wonAmount(s, whole, runEnd: end, glued: glued, lone: lone) : bareAmount(s, whole)
    }

    /// 띄어 쓴 뒷자리를 잇는다(「3만 5천」 · 「25 만」 · 「이백 오십만」 · 「이십 삼 만」) — 가장 긴 수.
    private func extend(_ first: NumeralStack, from end: Int, won: Bool) -> (stack: NumeralStack, end: Int) {
        var stack = first, end = end
        while let next = nextRun(end), let tokens = letters.tokens(c[next]), joins(stack, tokens, won: won) && !isWordHead(tokens, next.upperBound) || isLeading(stack, tokens, next.upperBound) {
            var longer = stack
            guard longer.push(tokens) else { break }
            (stack, end) = (longer, next.upperBound)
        }
        return (stack, end)
    }

    /// 띄어 쓴 자리 글자 하나가 다른 낱말의 첫 글자인가(「오후 3 만나기로」의 만) — 자리 글자이면 말이 거기서 끝나거나 「원」 · 토씨가 붙는다.
    private func isWordHead(_ next: [NumeralToken], _ end: Int) -> Bool { next.count == 1 && next[0].isUnit && !Rx.has(text.after(end), p.unitAlone) }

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
        case .group(let g):
            // 「십일조 3만 원」의 십일조는 자리가 아니다 — 조 바로 뒤에는 억을 말하고(「일조 3억」), 한글로 말한 수는 한글로 잇는다(「1조 5만 원」은 한 수다)
            if g >= 1e12, !stack.hasArabic, !next.contains(.group(1e8)) {
                if case .digits = first { return false }
                if next.contains(.group(1e4)) { return false }
            }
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
        guard j < c.count, String(c[j]) == words.won, !Rx.has(text.after(j + 1), p.wonWord) else { return nil }
        // 「12:30 원고료」 — 띄어 쓴 「원…」은 그 글자로 시작하는 이름씨가 흔하다
        if j > start, Rx.has(text.after(j + 1), p.wonNoun) { return nil }
        return (j + 1, j > start)
    }

    private func wonAmount(_ s: Int, _ n: (stack: NumeralStack, end: Int), runEnd: Int, glued: Bool, lone: Bool) -> Amount? {
        guard n.stack.hasUnit || n.stack.hasArabic, let won = wonAfter(n.end) else { return nil }
        let range = s..<won.end
        if glued, !n.stack.hasArabic {
            // 「너만 원했다」 · 「그것만 원한다」 — 붙은 자리 글자는 앞말의 토씨다
            if won.gap, !n.stack.hasDigit || Rx.has(text.after(won.end), p.wanting) { return nil }
            // 「월급이백만원」 — 임자 토씨로도 수로도 읽힌다
            if isThis(s), Hangul.hasFinal(c[s - 1]) { return Amount(value: nil, range: range) }
        }
        // 「이 만 원」 — 가리키는 말로도 수로도 읽힌다
        if !glued, lone, isThis(s), n.end > runEnd { return Amount(value: nil, range: range) }
        return Amount(value: isUnclear(before: s, after: won.end) ? nil : n.stack.money, range: range)
    }

    /// 「원」 없이 말한 금액 — 사람의 수(「승객 3만」)는 바로 뒤에서 치렀을 때만 돈이다(「승객이 3만 냈다」). 센 것의 수(「좋아요 3만 보냈다」)는 돈이 아니다.
    private func bareAmount(_ s: Int, _ n: (stack: NumeralStack, end: Int)) -> Amount? {
        // 「조」로 끝난 수는 돈이 아닌 것이 더 흔하다(「피자 3조각 · 2조로 나눴다」)
        guard NumeralLetters.isArabic(c[s]) || isSpelled(s, n.end), n.stack.hasGroup, n.stack.group < 1_000_000_000_000, n.stack.last?.isUnit == true || n.stack.endsInFourDigits,
              !Rx.has(text.after(n.end), p.otherUnit), !Rx.has(text.before(s), p.countLead) || Rx.has(text.after(n.end), p.paysNext) && !Rx.has(text.before(s), p.tallyLead) else { return nil }
        return Amount(value: isUnclear(before: s, after: n.end) ? nil : n.stack.money, range: s..<n.end)
    }

    /// 한글로만 말한 수가 돈인 것이 뚜렷한가(「저녁값 삼만오천 냄」) — 앞이 돈 이름이거나 바로 뒤에서 돈이 움직인다. 「이만 가자 · 천만 다행」은 수가 아니다.
    private func isSpelled(_ s: Int, _ end: Int) -> Bool {
        guard s == 0 || !c[s - 1].isLetter, letters.digits[c[s]] != nil ? end - s > 2 || !isThis(s) : end - s > 1 else { return false }
        // 「오만 거 다 샀다」 — 수와 풀이말 사이에 이름씨가 서면 돈이 아니다
        return Rx.has(text.before(s), p.moneyLead) || deeds.said(in: end..<min(end + Self.near, c.count)).contains { $0.act.moves && Rx.has(text[end..<max(end, $0.range.lowerBound)], p.spelledGap) }
    }

    private func isThis(_ s: Int) -> Bool { String(c[s]) == words.this }

    /// 수의 꼴이 아닌 덩이 뒤에 「원」이 섰다(「이삼만 원」 · 「2,3만 원」) — 말한 금액이되 하나로 읽히지 않는다.
    private func unclear(_ s: Int, _ end: Int) -> Amount? {
        guard c[s..<end].contains(where: { NumeralLetters.isArabic($0) || letters.places[$0] != nil || letters.groups[$0] != nil }), let won = wonAfter(end) else { return nil }
        return Amount(value: nil, range: s..<won.end)
    }

    private func isUnclear(before s: Int, after end: Int) -> Bool {
        let head = text.before(s)
        // 「이천에서 3만 원 냈다」 — 한글로만 말한 앞말은 아라비아 수로 말한 금액과 한 범위가 아니다(「십만에서 20만 원」은 범위다)
        let isPlace = NumeralLetters.isArabic(c[s]) && Rx.has(head, p.placeLeadNumber) && !Rx.has(text.after(end), p.amid)
        return Rx.has(head, p.vagueLead) || !isPlace && Rx.has(head, p.rangeLead) || Rx.has(text.after(end), p.rangeTail)
    }
}

private extension NumeralStack {
    /// 돈으로 말한 수 — 억 · 조 뒤에 묶음 글자 없이 자리 글자로 끝난 수나 네 자리 아라비아 수는 바로 아래 묶음의 수다(「1억 2천」 = 1억 2천만 · 「2억 500」의 500 은 그대로).
    var money: Double? {
        let rest = section + (held ?? 0)
        guard hasGroup, group > 10_000, rest > 0, rest < 10_000, held == nil || endsInFourDigits else { return value }
        return Self.whole(total + rest * group / 10_000)
    }

    /// 억 · 조 뒤에 선 네 자리 아라비아 수(「1억 5000」)인가.
    var endsInFourDigits: Bool { hasGroup && group > 10_000 && held.map { $0 >= 1_000 && $0 == $0.rounded() } ?? false }
}
