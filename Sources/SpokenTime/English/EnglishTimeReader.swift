import Foundation
import SpokenBase

// 영어의 때 읽개 — 낱말 · 꼴은 `Resources/words.en.json`. 읽는 꼴은 닫혀 있다: 날 낱말 · N일 · 주 · 달 · 해 전 · 뒤 · 지난 · 이번 · 다음 주 · 달 · 해 · 앞말 있는 요일 · 주말 ·
//   날짜(해가 있거나 방향이 서는 달 · 날) · 달 · 해 · 계절 · 구간 · 나이 · 나잇대 · 연대 · 기준 사건. 문장의 때를 남김없이 설명할 때만 답하고, 남은 때 낱말 · 두 읽기 · 두 때는 묻는다.
//   해 없는 달 · 달과 날 · 계절 · 앞말 없는 요일 · 두 세기가 서는 두 자리 해는 시제로 정하지 않는다 — 지난 것 · (오늘을 품은 것) · 앞의 것을 후보로 묻고,
//   부르는 쪽이 `.future` 를 넘기면 앞의 것으로 답한다. 시제는 말이 해를 정한 때(「this May」)와 어긋날 때 묻고 「in N days」 가 길이인지를 가르는 데만 쓴다.
//   되풀이는 시점이 아니고, 따옴표 안 · 견줌 · 길이 · 시각은 때가 아니라 지나친다. 주는 월요일에 시작한다. 학교 · 어린 시절은 묻는다.
//   앞말 없는 요일은 문장 첫머리 · 「on + 요일」 · 「starts + 요일」 꼴만 답하고, 그 밖의 자리는 후보로 묻기만 한다. 날짜를 함께 말한 명절은 때가 아니라 사건의 이름이다.

struct EnglishTimeReader: LanguageTimeReader {
    func read(_ sentence: String, now: Date, zone: TimeZone, context: SpokenReading.Context, direction: SpokenReading.Direction) -> SpokenReading {
        EnglishParse(sentence, now: now, zone: zone, context: context, direction: direction).reading
    }

    func day(_ sentence: String, now: Date, zone: TimeZone, direction: SpokenReading.Direction) -> SpokenReading.Day? {
        let p = EnglishParse(sentence, now: now, zone: zone, context: .empty, direction: direction)
        guard case .span(let s) = p.reading else { return nil }
        if let f = p.finds.first(where: { $0.head != nil }), let head = f.head {
            return p.stored(head)
        }
        return p.made(p.dates.civil(s.anchor), s.precision)
    }

    func end(_ sentence: String, start: SpokenReading.Day?, now: Date, zone: TimeZone, direction: SpokenReading.Direction) -> SpokenReading.Day? {
        if let s = start, !DayReader.inCalendar(s) { return nil }
        let p = EnglishParse(sentence, now: now, zone: zone, context: .empty, direction: direction)
        // 해 없이 말한 끝은 받은 시작이 해를 정한다
        if let start, let said = p.saidEnd { return p.continued(said, from: start).map(p.stored) }
        guard p.spoke else { return nil }
        if let tail = p.finds.first(where: { $0.tail != nil })?.tail { return p.stored(tail) }
        if let nights = p.nights(), !p.negated, let s = start, s.precision == .exact {
            return p.made(CivilDay(s.year, s.month, s.day).adding(.day, nights), .exact)
        }
        return nil
    }

    func ending(_ sentence: String, start: SpokenReading.Day?, now: Date, zone: TimeZone, direction: SpokenReading.Direction) -> SpokenReading.Ending? {
        if let s = start, !DayReader.inCalendar(s) { return nil }
        let p = EnglishParse(sentence, now: now, zone: zone, context: .empty, direction: direction)
        guard p.spoke || start != nil && p.saidEnd != nil else { return nil }
        if p.finds.contains(where: { $0.open }) || p.runsToNow {
            let today = p.made(p.dates.today, .exact)
            if let s = start, (s.year, s.month, s.day) > (today.year, today.month, today.day) { return nil }
            return SpokenReading.Ending(day: today, basis: .now)
        }
        if let stated = end(sentence, start: start, now: now, zone: zone, direction: direction) {
            return SpokenReading.Ending(day: stated, basis: p.finds.contains { $0.tail != nil || $0.yearless != nil } ? .said : .length)
        }
        guard let s = start, s.precision != .period, !p.negated, let (n, unit) = p.length() else { return nil }
        let first = CivilDay(s.year, s.month, s.day)
        let months = unit == .month ? n : unit == .year ? 12 * n : 0
        let last = DateMath.lastDay(from: first, months: months, days: unit == .week ? 7 * n : n)
        return SpokenReading.Ending(day: p.made(last, s.precision), basis: .length)
    }

    func hasSpanSignal(_ sentence: String) -> Bool {
        let words = EnglishWords.shared
        var text = EnglishText(sentence, words: words)
        for m in text.matches(words.frame.quotes) { text.hide(m.range) }
        return text.has(words.lengths.spanSignal)
    }
}

extension EnglishParse {
    /// 읽은 토막들의 답 — 생년 · 기준 사건이 없어 묻는 것 → 되풀이 → 남은 때 낱말 → 때 없음 · 끝 없는 때 → 때 하나(둘이면 묻기).
    var reading: SpokenReading {
        for f in finds {
            if case .ask(let reason, let key, let rule) = f.value, reason == .needsBirth || reason == .needsAnchor {
                return ask(reason, key: key, rule: rule)
            }
        }
        if recurring {
            if finds.contains(where: { $0.pinned }) { return ask(.conflict) }
            return !vagues.isEmpty && finds.isEmpty ? vague() : .recurring
        }
        if otherHabit { return finds.isEmpty && vagues.isEmpty && !blocked ? .recurring : ask(.conflict) }
        if blocked {
            return !finds.isEmpty || vagues.isEmpty ? ask(.conflict) : vague()
        }
        if finds.isEmpty { return vagues.isEmpty ? ask(.noExpression) : vague() }
        if !vagues.isEmpty { return ask(.conflict) }

        var spans: [(from: CivilDay, to: CivilDay, rule: String, soft: Bool, range: Range<Int>)] = []
        for f in finds {
            switch f.value {
            case .span(let from, let to, let rule, let soft): spans.append((from, to, rule, soft, f.range))
            case .choice(let list, let rule): spans += list.map { ($0.0, $0.1, rule, false, f.range) }
            case .ask(let reason, let key, let rule): return finds.count == 1 ? ask(reason, key: key, rule: rule) : ask(.conflict)
            }
        }
        var distinct: [(from: CivilDay, to: CivilDay, rule: String, soft: Bool, range: Range<Int>)] = []
        for s in spans where !distinct.contains(where: { $0.from == s.from && $0.to == s.to }) { distinct.append(s) }
        let made = { (s: (from: CivilDay, to: CivilDay, rule: String, soft: Bool, range: Range<Int>)) in
            dates.span(s.from, s.to, rule: s.rule, soft: s.soft, phrase: text.phrase([s.range]))
        }
        if distinct.count > 1 { return ask(.conflict, candidates: distinct.map(made)) }
        let s = distinct[0]
        return .span(dates.span(s.from, s.to, rule: s.rule, soft: spans.contains { $0.soft }, phrase: text.phrase(finds.map(\.range))))
    }

    private func ask(_ reason: SpokenReading.Ask.Reason, key: String? = nil, rule: String? = nil, candidates: [SpokenReading.Span] = []) -> SpokenReading {
        let label: EnglishRuleName = reason == .conflict ? .conflict : reason == .unbounded ? .vague : reason == .needsAnchor ? .lifeEvent : .none
        return .ask(SpokenReading.Ask(reason: reason, anchorKey: key, rule: rule ?? label.rawValue, candidates: candidates))
    }

    /// 끝 없는 때 — 낱말들이 품은 방향이 하나면 그것.
    private func vague() -> SpokenReading {
        let ways = Set(vagues.compactMap { $0 })
        return .ask(SpokenReading.Ask(reason: .unbounded, anchorKey: nil, rule: EnglishRuleName.vague.rawValue, direction: ways.count == 1 ? ways.first : nil))
    }

    /// 날 구간의 저장 날(첫 날 · 구간의 정밀도).
    func stored(_ span: (CivilDay, CivilDay)) -> SpokenReading.Day {
        let (anchor, precision) = DateMath.store(span.0, span.1, soft: false)
        return made(anchor, precision)
    }
    func made(_ d: CivilDay, _ precision: SpokenReading.Precision) -> SpokenReading.Day {
        SpokenReading.Day(date: dates.noon(d), year: d.y, month: d.m, day: d.d, precision: precision)
    }

    /// 끝 · 길이를 낼 수 있는 글 — 때를 읽었거나, 때 낱말이 아예 없다(길이만 말한 글 · 날은 부른 쪽이 건넨 시작).
    var spoke: Bool {
        switch reading {
        case .span: true
        case .ask(let a): a.reason == .noExpression && finds.isEmpty
        case .recurring: false
        }
    }

    /// 문장이 말한 해 없는 끝 — 그 구간 하나만 읽었고 남은 것이 없을 때.
    var saidEnd: (month: Int?, day: Int?)? {
        guard finds.count == 1, !blocked, !recurring, !otherHabit, vagues.isEmpty, let said = finds[0].yearless, said.month != nil else { return nil }
        return said
    }

    var negated: Bool { plain.has(words.lengths.negation) }

    /// 「지금까지」가 읽은 때 바로 뒤에 붙어 있다.
    var runsToNow: Bool {
        plain.matches(words.lengths.untilNow).contains { said in
            finds.contains { f in
                f.range.upperBound <= said.range.lowerBound
                    && !(f.range.upperBound..<said.range.lowerBound).contains { plain.work[$0].isLetter || plain.work[$0].isNumber }
            }
        }
    }

    /// 견줌 밖의 맞음.
    private func counts(_ pattern: String) -> [(range: Range<Int>, groups: [String])] {
        plain.matches(pattern).filter { m in !compared.contains { $0.overlaps(m.range) } }
    }

    /// 「N nights」 하나 — 둘 이상이면 고르지 않는다.
    func nights() -> Int? {
        let found = counts(words.lengths.nights)
        guard found.count == 1, !plain.has(words.lengths.nightsRange), !plain.has(words.lengths.lengthDoubt), let n = words.number(found[0].groups[0]), n > 0 else { return nil }
        return n
    }

    /// 해 없이 말한 끝을 받은 시작에서 잇는다 — 시작보다 앞이면 다음 해. 시작이 없으면 nil.
    func continued(_ said: (month: Int?, day: Int?), from start: SpokenReading.Day?) -> (CivilDay, CivilDay)? {
        guard let s = start, let m = said.month else { return nil }
        let first = CivilDay(s.year, s.month, s.day)
        for y in s.year...(s.year + 1) {
            guard let span = said.day.map({ d in dates.valid(y, m, d).map { ($0, $0) } }) ?? DateMath.month(y, m), span.1 >= first else { continue }
            return span
        }
        return nil
    }
    /// 「for N units」 하나 — 둘 이상이면 고르지 않는다.
    func length() -> (Int, DistanceUnit)? {
        let found = counts(words.lengths.forLength)
        guard found.count == 1, !plain.has(words.lengths.lengthDoubt), let n = words.number(found[0].groups[0]), let unit = words.unit(found[0].groups[1]), (1...2000).contains(n) else { return nil }
        return (n, unit)
    }
}
