import Foundation
import SpokenBase

// 문장 하나를 꼴 차례로 읽는다 — `words.en.json` 의 `rules` 를 위에서부터 맞추고, 읽은 토막은 가려 뒤의 꼴이 다시 읽지 않게 한다. 토막마다의 셈은 `EnglishForms`.
//   읽은 뒤 남은 때 낱말(`leftovers`)이 하나라도 있으면 그 문장은 읽지 않는다(`blocked`) — 읽은 것이 문장의 때 전부를 설명할 때만 답한다.

/// 읽은 토막 하나.
struct EnglishFind: Sendable {
    enum Value: Sendable {
        case span(CivilDay, CivilDay, rule: String, soft: Bool)
        /// 읽기가 둘 — 고르지 않는다.
        case choice([(CivilDay, CivilDay)], rule: String)
        case ask(SpokenReading.Ask.Reason, key: String?, rule: String)
    }
    var value: Value
    var range: Range<Int>
    /// 날 · 날에서 센 때 — 되풀이 곁에 서면 고르지 않는다.
    var definite = false
    /// 흐림 낱말이 앞뒤에 붙어 흐려질 수 있는 꼴.
    var softens = false
    /// 구간 「A … B」의 A 와 B(저마다의 첫 날 · 끝 날).
    var head: (CivilDay, CivilDay)?
    var tail: (CivilDay, CivilDay)?
    /// 「지금까지」로 열린 구간.
    var open = false
    /// 구간의 B 를 해 없이 말했으면 말한 달 · 날 — 끝 날은 받은 시작의 해에서 잇는다.
    var yearless: (month: Int?, day: Int?)?

    /// 날을 짚었거나 두 끝을 말한 때 — 되풀이 곁에 서면 버리지 않고 묻는다.
    var pinned: Bool {
        if definite || tail != nil { return true }
        switch value {
        case .span(let from, let to, _, _): return from == to
        case .choice(let list, _): return list.allSatisfy { $0.0 == $0.1 }
        case .ask: return false
        }
    }
}

struct EnglishParse {
    let words: EnglishWords
    let dates: EnglishDates
    let context: SpokenReading.Context
    /// 따옴표 안만 가린 글 — 말밖(앞뒤 낱말 · 시제)을 본다.
    let plain: EnglishText
    /// 문장이 가리키는 쪽 — 시제가 가리면 그것 · 가리지 않으면 부른 쪽이 `.future` 를 넘겼을 때만 앞일 · 그 밖은 모른다.
    let direction: SpokenReading.Direction?
    /// 부른 쪽이 `.future` 를 넘겼다.
    let callerFuture: Bool
    /// 시제를 보는 글 — `plain` 에서 때를 말하지 않는 앞일 말을 가린 것.
    var told: EnglishText
    var text: EnglishText
    var finds: [EnglishFind] = []
    var recurring = false
    /// 때 낱말이 아닌 것의 「every X」 — 읽은 때가 없을 때만 되풀이.
    var otherHabit = false
    /// 읽지 않는 꼴 · 남은 때 낱말이 섰다.
    var blocked = false
    var vagues: [SpokenReading.Direction?] = []

    init(_ sentence: String, now: Date, zone: TimeZone, context: SpokenReading.Context, direction: SpokenReading.Direction, words: EnglishWords = .shared) {
        self.words = words
        self.context = context
        dates = EnglishDates(zone: zone, now: now)
        var t = EnglishText(sentence, words: words)
        for m in t.matches(words.quotes) { t.hide(m.range) }
        text = t
        plain = t
        var tensed = t
        for m in tensed.matches(words.commemorative) { tensed.hide(m.range) }
        told = tensed
        let past = tensed.has(words.past), future = tensed.has(words.future)
        callerFuture = direction == .future
        self.direction = past && !future && !t.has(words.prospective) ? .past : future && !past ? .future : callerFuture ? .future : nil
        run()
    }

    private mutating func run() {
        for rule in words.rules {
            for match in text.matches(rule.shape) { read(rule, match.range, match.groups) }
        }
        finds.sort { $0.range.lowerBound < $1.range.lowerBound }
        settle()
        if words.leftovers.contains(where: { text.has($0) }) { blocked = true }
    }

    // ── 말밖 — 고친 말 · 「since」 · 상한 · 흐림 · 다른 것을 꾸미는 때

    private mutating func settle() {
        dropCorrected()
        applyModifiers()
        dropBackground()
    }

    /// 말 고침 — 두 토막 사이에 고침 표지(와 군말)만 있으면 앞의 것을 버린다.
    private mutating func dropCorrected() {
        var i = 0
        while i + 1 < finds.count {
            let gap = finds[i].range.upperBound..<finds[i + 1].range.lowerBound
            let marks = plain.matches(words.correction, in: gap)
            guard !marks.isEmpty else { i += 1; continue }
            var rest = plain
            for m in marks { rest.hide(m.range) }
            if rest.string(gap).replacingOccurrences(of: String(EnglishText.blank), with: " ").range(of: words.correctionGap, options: .regularExpression) != nil {
                finds.remove(at: i)
            } else {
                i += 1
            }
        }
    }

    /// 토막의 앞뒤 낱말 — 흐림(「about · -ish」) · 상한(「until · by」) · 다른 것을 꾸미는 때.
    private mutating func applyModifiers() {
        for i in finds.indices {
            var f = finds[i]
            let start = clauseStart(before: f.range.lowerBound)
            let before = plain.string(start..<f.range.lowerBound)
            let after = plain.string(f.range.upperBound..<plain.count)
            let has = { (s: String, p: String) in s.range(of: p, options: .regularExpression) != nil }
            let soft = f.softens && (has(before, words.softBefore) || has(after, words.softAfter) || has(plain.string(f.range), words.softWord))
            if soft, case .span(let a, let b, let rule, _) = f.value { f.value = .span(a, b, rule: rule, soft: true) }
            if case .span = f.value, f.head == nil, has(before, words.bounded) {
                f.value = .ask(.unbounded, key: nil, rule: EnglishRuleName.vague.rawValue)
            }
            let described = has(after, words.possessiveAfter)
                || (!soft && has(before, words.descriptiveBefore) && !has(before, words.asOf))
                || (has(before, words.determinerBefore) && has(after, words.nounAfter))
                || has(before, words.relative)
            if described { blocked = true }
            finds[i] = f
        }
    }

    /// 「since 2019 …, … this spring」 — 다른 때가 있으면 「since」의 때는 배경이다 · 그것뿐이면 그 때부터 지금까지.
    private mutating func dropBackground() {
        let since = finds.indices.filter { i in
            let f = finds[i]
            if case .ask = f.value { return false }
            let before = plain.string(clauseStart(before: f.range.lowerBound)..<f.range.lowerBound)
            return before.range(of: words.since, options: .regularExpression) != nil || plain.string(f.range).range(of: words.sinceWord, options: .regularExpression) != nil
        }
        guard !since.isEmpty else { return }
        if since.count < finds.count {
            for i in since.reversed() { finds.remove(at: i) }
        } else {
            for i in since { finds[i].open = true }
        }
    }

    /// 토막이 든 마디 — 마디 첫머리의 토막은 바로 뒤의 쉼표를 넘어 읽는다(「Saturday, we …」) · 앞에 말이 있으면 그 마디는 가름에서 끝난다.
    func clause(around range: Range<Int>, breaks: String) -> Range<Int> {
        let start = plain.matches(breaks, in: 0..<range.lowerBound).last?.range.upperBound ?? 0
        let spoken = { (i: Int) -> Bool in plain.work[i].isLetter || plain.work[i].isNumber }
        let leading = plain.string(start..<range.lowerBound).range(of: words.leadIn, options: .regularExpression) != nil
        let next = !leading ? range.upperBound : (range.upperBound..<plain.count).first(where: spoken) ?? plain.count
        let end = plain.matches(breaks, in: next..<plain.count).first?.range.lowerBound ?? plain.count
        return start..<max(end, range.upperBound)
    }

    /// 해를 말하지 않은 때의 쪽 — 문장의 쪽과 그 때가 든 마디의 시제가 같을 때만. 마디에 시제가 없으면 모른다(부른 쪽이 `.future` 를 넘겼고 지난 낱말이 없으면 앞일).
    func side(_ range: Range<Int>) -> SpokenReading.Direction? {
        let around = clause(around: range, breaks: words.dateBreak)
        let past = told.has(words.past, in: around), future = told.has(words.future, in: around)
        if !past, !future { return callerFuture && !told.has(words.past) ? .future : nil }
        guard let direction, direction == .past ? past && !future : future && !past else { return nil }
        return direction
    }

    /// 토막이 든 마디의 시작.
    private func clauseStart(before index: Int) -> Int {
        plain.matches(words.clauseStart, in: 0..<index).last?.range.upperBound ?? 0
    }
    /// 그 자리 뒤 마디의 끝.
    func clauseEnd(after index: Int) -> Int {
        plain.matches(words.clauseEnd, in: index..<plain.count).first?.range.lowerBound ?? plain.count
    }

    // ── 토막 넣기

    mutating func add(_ value: EnglishFind.Value, _ range: Range<Int>, definite: Bool = false, softens: Bool = false,
                      head: (CivilDay, CivilDay)? = nil, tail: (CivilDay, CivilDay)? = nil, open: Bool = false, yearless: (month: Int?, day: Int?)? = nil) {
        finds.append(EnglishFind(value: value, range: range, definite: definite, softens: softens, head: head, tail: tail, open: open, yearless: yearless))
        text.hide(range)
    }
}
