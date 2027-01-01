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
    /// 문장 안의 앞말 없는 요일 — 다른 때가 함께 서면 그 때에 딸린 요일일 수 있다.
    var isInside = false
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
    /// 마디를 가르는 자리들(쉼표 · 마침표 · 「but」) — 앞에서부터.
    let edges: [Range<Int>]
    /// 토막의 앞뒤에서 보는 글자 수의 상한 — 쉼표 없는 긴 글도 길이만큼만 일한다.
    static let near = 400
    /// 문장의 시제 — 해를 정하지 않는다. 말이 해를 정한 때와 어긋나면 묻고, 「in N days」 가 길이인지 때인지를 가른다.
    let direction: SpokenReading.Direction?
    /// 부른 쪽이 앞일이라고 했다 — 해 없는 때를 앞의 것 하나로 답한다.
    let callerFuture: Bool
    /// 부른 쪽이 벌어진 일이라고 한 글의 지금 읽는 토막이 지난 일이다 — 해 없는 때를 지난 것 하나로 답한다.
    private(set) var callerPast = false
    /// 벌어진 일로 부른 글 — 앞날의 일을 잡아 둔 말(「booked · tickets · invited」)이 있으면 아니다.
    private let happened: Bool
    /// 글에 앞일의 말(「will · is Saturday」)이 있다 — 그때는 토막마다 제 마디를 본다.
    private let speaksAhead: Bool
    var text: EnglishText
    var finds: [EnglishFind] = []
    var recurring = false
    /// 때 낱말이 아닌 것의 「every X」 — 읽은 때가 없을 때만 되풀이.
    var otherHabit = false
    /// 읽지 않는 꼴 · 남은 때 낱말이 섰다.
    var blocked = false
    /// 견줌으로 가린 토막 — 거기서는 길이 · 박 수를 세지 않는다.
    var compared: [Range<Int>] = []
    var vagues: [SpokenReading.Direction?] = []

    init(_ sentence: String, now: Date, zone: TimeZone, context: SpokenReading.Context, hint: TimeHint, words: EnglishWords = .shared) {
        self.words = words
        self.context = context
        dates = EnglishDates(zone: zone, now: now)
        let t = EnglishText(sentence, words: words)
        text = t
        plain = t
        edges = t.matches(words.frame.clauseEdge).map(\.range)
        let past = t.has(words.tense.past), future = t.has(words.tense.future)
        let prospective = t.has(words.tense.prospective)
        callerFuture = hint.direction == .future && !t.has(words.tense.lastSaid)
        happened = hint.hasHappened && !prospective
        speaksAhead = future || t.has(words.tense.arrangedDay)
        // 영문 밖 숫자 글자는 값을 읽지 못한다 — 읽지 않고 묻는다
        blocked = sentence.unicodeScalars.contains { !$0.isASCII && $0.properties.numericType == .decimal }
        direction = past && !future && !prospective ? .past : future && !past ? .future : callerFuture ? .future : nil
        run()
    }

    private mutating func run() {
        for rule in words.rules {
            for match in text.matches(rule.shape) {
                callerPast = happened && (!speaksAhead || tellsPast(match.range))
                read(rule, match.range, match.groups)
            }
        }
        finds.sort { $0.range.lowerBound < $1.range.lowerBound }
        compared.sort { $0.lowerBound < $1.lowerBound }
        settle()
        if words.leftovers.contains(where: { text.has($0) }) { blocked = true }
    }

    /// 그 때의 마디가 지난 일만 말하나(「We moved in December and will stay」) — 시제 없는 마디(「In May, we sailed」)는 다음 마디를 본다.
    private func tellsPast(_ range: Range<Int>) -> Bool {
        let end = clauseEnd(after: range.upperBound), next = clauseEnd(after: min(end + 1, plain.count))
        let own = before(range.lowerBound) + plain.string(range.lowerBound..<min(end, range.upperBound + EnglishParse.near))
        for clause in [own, plain.string(end..<min(next, end + EnglishParse.near))] {
            let past = Rx.has(clause, words.tense.past), ahead = Rx.has(clause, words.tense.future) || Rx.has(clause, words.tense.arrangedDay)
            if past || ahead { return past && !ahead }
        }
        return false
    }

    // ── 말밖 — 고친 말 · 「since」 · 상한 · 흐림 · 다른 것을 꾸미는 때

    private mutating func settle() {
        dropCorrected()
        // 「last week the furnace died Tuesday」 — 지난주의 화요일이지 지금에 가까운 화요일이 아니다
        if finds.contains(where: \.isInside), !finds.allSatisfy(\.isInside) { blocked = true }
        applyModifiers()
        dropBackground()
    }

    /// 말 고침 — 두 토막 사이에 고침 표지(와 군말)만 있으면 앞의 것을 버린다.
    private mutating func dropCorrected() {
        var kept: [EnglishFind] = []
        for f in finds {
            if let last = kept.last, corrects(last.range.upperBound..<f.range.lowerBound) { kept.removeLast() }
            kept.append(f)
        }
        finds = kept
    }
    /// 두 토막 사이가 고침 표지와 군말뿐인가.
    private func corrects(_ gap: Range<Int>) -> Bool {
        let marks = plain.matches(words.frame.correction, in: gap)
        guard !marks.isEmpty else { return false }
        var rest = gap.map { plain.work[$0] == EnglishText.blank ? " " : plain.work[$0] }
        for i in marks.flatMap(\.range) { rest[i - gap.lowerBound] = " " }
        return Rx.has(String(rest), words.frame.correctionGap)
    }

    /// 토막의 앞뒤 낱말 — 흐림(「about · -ish」) · 상한(「until · by」) · 다른 것을 꾸미는 때.
    private mutating func applyModifiers() {
        for i in finds.indices {
            var f = finds[i]
            let before = before(f.range.lowerBound), after = after(f.range.upperBound)
            let soft = f.softens && (Rx.has(before, words.around.softBefore) || Rx.has(after, words.around.softAfter) || Rx.has(plain.string(f.range), words.around.softWord))
            if soft, case .span(let a, let b, let rule, _) = f.value { f.value = .span(a, b, rule: rule, soft: true) }
            if case .span = f.value, f.head == nil, Rx.has(before, words.around.bounded) {
                f.value = .ask(.unbounded, key: nil, rule: EnglishRuleName.vague.rawValue)
            }
            let described = Rx.has(after, words.around.possessiveAfter)
                || (!soft && Rx.has(before, words.around.descriptiveBefore) && !Rx.has(before, words.around.asOf))
                || (Rx.has(before, words.around.determinerBefore) && Rx.has(after, words.around.nounAfter))
                || Rx.has(before, words.around.relative)
            if described { blocked = true }
            finds[i] = f
        }
    }

    /// 「since 2019 …, … this spring」 — 다른 때가 있으면 「since」의 때는 배경이다 · 그것뿐이면 그 때부터 지금까지.
    private mutating func dropBackground() {
        let since = finds.indices.filter { i in
            let f = finds[i]
            if case .ask = f.value { return false }
            return Rx.has(before(f.range.lowerBound), words.frame.since) || Rx.has(plain.string(f.range), words.frame.sinceWord)
        }
        guard !since.isEmpty else { return }
        if since.count < finds.count {
            let background = Set(since)
            finds = finds.indices.filter { !background.contains($0) }.map { finds[$0] }
        } else {
            // 아직 오지 않은 날부터 「지금까지」는 설 수 없다
            for i in since {
                if case .span(let from, _, _, _) = finds[i].value, from > dates.today {
                    finds[i].value = .ask(.conflict, key: nil, rule: EnglishRuleName.conflict.rawValue)
                } else {
                    finds[i].open = true
                }
            }
        }
    }

    /// 같은 마디에서 그 자리 앞의 글.
    func before(_ index: Int) -> String {
        let n = edges.end(while: { $0.upperBound <= index })
        return plain.string(max(n > 0 ? edges[n - 1].upperBound : 0, index - EnglishParse.near)..<index)
    }
    /// 그 자리 뒤의 글.
    func after(_ index: Int) -> String { plain.string(index..<min(plain.count, index + EnglishParse.near)) }
    /// 그 자리 뒤 마디의 끝.
    func clauseEnd(after index: Int) -> Int {
        let n = edges.end(while: { $0.lowerBound < index })
        return n < edges.count ? edges[n].lowerBound : plain.count
    }

    // ── 토막 넣기

    mutating func add(_ value: EnglishFind.Value, _ range: Range<Int>, definite: Bool = false, softens: Bool = false,
                      head: (CivilDay, CivilDay)? = nil, tail: (CivilDay, CivilDay)? = nil, open: Bool = false, yearless: (month: Int?, day: Int?)? = nil) {
        finds.append(EnglishFind(value: value, range: range, definite: definite, softens: softens, head: head, tail: tail, open: open, yearless: yearless))
        text.hide(range)
    }
}
