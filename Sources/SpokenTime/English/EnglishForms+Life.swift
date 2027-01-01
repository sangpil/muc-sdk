import Foundation
import SpokenBase

// 생애의 셈 — 연대 · 나잇대 · 나이 · 인생 사건.

extension EnglishParse {
    /// 연대 · 나잇대 · 나이 · 학교.
    mutating func readLife(_ rule: EnglishWords.Rule, _ range: Range<Int>, _ g: [String]) {
        switch rule.kind {
        case .decade: decade(range, part: g[0], start: Int(g[1]))
        case .decadeShort:
            guard let n = Int(g[1]) else { return }
            shortDecade(range, part: g[0], n: n)
        case .ageBand: ageBand(range, part: g[0], band: g[1])
        case .ageWas: age(range, g[0])
        case .ageAt:
            guard !plain.has(words.people.otherPerson), plain.has(words.people.firstPerson) || plain.has(words.tense.subjectless), ownAge(range) else { return }
            age(range, g[0])
        case .ageBare:
            guard ownAge(range), !plain.has(words.people.notAgeValue) else { return }
            guard plain.has(words.people.firstPerson), !plain.has(words.people.otherPerson), plain.first(words.people.notAge)?.upperBound ?? .max > range.lowerBound, let n = Int(g[0]), (13...99).contains(n) else { return }
            age(range, g[0])
        case .school:
            let name = rule.rule ?? EnglishRuleName.vague.rawValue
            add(.ask(context.birth == nil ? .needsBirth : .unbounded, key: nil, rule: context.birth == nil ? name : EnglishRuleName.vague.rawValue), range)
        case .childhood:
            add(.ask(context.birth == nil ? .needsBirth : .unbounded, key: nil, rule: (context.birth == nil ? EnglishRuleName.era : EnglishRuleName.vague).rawValue), range)
        default: break
        }
    }

    /// 나이 말이 말한 사람의 것인가 — 마디 첫머리면 바로 뒤가 나를 이르는 말(또는 글 끝) · 아니면 같은 마디 앞에 나를 이르는 말이 있거나 임자말 없는 글.
    private func ownAge(_ range: Range<Int>) -> Bool {
        let before = before(range.lowerBound)
        if before.allSatisfy(\.isWhitespace) { return Rx.has(after(range.upperBound), words.people.selfSubject) }
        return Rx.has(before, words.people.firstPerson) || plain.has(words.tense.subjectless)
    }

    private mutating func decade(_ range: Range<Int>, part: String, start: Int?) {
        guard let start, !plain.has(words.around.notDecade) else { return }
        add(span(decadeSpan(part, start), .absolute, soft: true), range)
    }

    private func decadeSpan(_ part: String, _ start: Int) -> (CivilDay, CivilDay) {
        let p = words.values.parts[part]
        return (CivilDay(start + (p == 1 ? 4 : p == 2 ? 7 : 0), 1, 1), CivilDay(start + (p == 0 ? 3 : p == 1 ? 6 : 9), 12, 31))
    }

    /// 두 자리 연대 — 지난 연대는 2000년대 · 지금 연대와 앞으로 마흔 해 안의 것은 두 세기를 함께 묻고 · 그 너머는 1900년대. 부르는 쪽이 앞일이라고 하면 앞의 것, 벌어진 일이라고 하면 말한 토막(「late 20s」)이 아직 시작하지 않은 연대는 뺀다.
    private mutating func shortDecade(_ range: Range<Int>, part: String, n: Int) {
        let y = dates.today.y, recent = 2000 + n
        if callerFuture {
            guard (y - 9...y + 40).contains(recent) else { return unclear(range) }
            return decade(range, part: part, start: recent)
        }
        if recent + 9 < y { return decade(range, part: part, start: recent) }
        if recent > y + 40 || callerPast && decadeSpan(part, recent).0 > dates.today {
            guard direction != .future else { return unclear(range) }
            return decade(range, part: part, start: recent - 100)
        }
        guard !plain.has(words.around.notDecade) else { return }
        choose([decadeSpan(part, recent - 100), decadeSpan(part, recent)], .absolute, soft: true, range)
    }

    private mutating func ageBand(_ range: Range<Int>, part: String, band: String) {
        guard let base = words.values.bands[band.replacingOccurrences(of: "'", with: "")] else { return }
        let teens = base == 13
        let p = words.values.parts[part]
        if teens, p != nil { return unclear(range) }
        guard let birth = context.birth.map(dates.civil) else {
            return add(.ask(.needsBirth, key: nil, rule: EnglishRuleName.ageBand.rawValue), range)
        }
        let lo = base + (p == 1 ? 4 : p == 2 ? 7 : 0)
        let hi = teens ? 20 : base + (p == 0 ? 4 : p == 1 ? 7 : 10)
        let from = dates.birthday(birth, lo), to = dates.birthday(birth, hi).adding(.day, -1)
        guard from <= dates.today || direction == .future else { return unclear(range) }
        add(span((from, to), .ageBand, soft: true), range)
    }

    private mutating func age(_ range: Range<Int>, _ number: String) {
        guard let n = words.number(number), (1...120).contains(n) else { return }
        guard let birth = context.birth.map(dates.civil) else { return add(.ask(.needsBirth, key: nil, rule: EnglishRuleName.age.rawValue), range) }
        let from = dates.birthday(birth, n)
        guard from <= dates.today || direction == .future else { return unclear(range) }
        add(span((from, dates.birthday(birth, n + 1).adding(.day, -1)), .age), range)
    }

    // ── 인생 사건

    mutating func event(_ rule: EnglishWords.Rule, _ range: Range<Int>, _ g: [String]) {
        guard let relation = rule.relation, let said = g.last, !said.isEmpty else { return }
        guard let found = words.events.first(where: { said.range(of: $0.shape, options: .regularExpression) != nil }) else { return }
        // 「the wedding」 · 「the move」 는 남의 것일 수 있다 — 남의 것을 말한 글이면 읽지 않는다
        if said.range(of: words.people.firstPerson, options: .regularExpression) == nil, plain.has(words.people.othersEvent) { blocked = true; return text.hide(range) }
        var anchors = context.anchors.filter { $0.key == found.key }.sorted { $0.start < $1.start }
        let needsFirst = anchors.count > 1
        if needsFirst, said.range(of: words.people.firstChild, options: .regularExpression) != nil { anchors = [anchors[0]] }
        guard let anchor = anchors.first else { return add(.ask(.needsAnchor, key: found.key, rule: EnglishRuleName.lifeEvent.rawValue), range) }
        guard anchors.count == 1 else { return add(.ask(.conflict, key: found.key, rule: EnglishRuleName.conflict.rawValue), range) }
        let e = dates.civil(anchor.start)
        var out: (CivilDay, CivilDay)
        switch relation {
        case .unitsAfter, .unitsBefore:
            guard g.count == 3, let n = words.number(g[0]), let unit = words.unit(g[1]), n <= 2000 else { return }
            let k = relation == .unitsAfter ? n : -n
            out = DateMath.whole(moved(e, unit, k), unit == .week ? .day : unit)
        case .yearAfter: out = DateMath.year(e.y + 1)
        case .yearBefore: out = DateMath.year(e.y - 1)
        case .soonAfter: out = (e, e.adding(.month, 3).adding(.day, -1))
        case .soonBefore: out = (e.adding(.month, -3), e.adding(.day, -1))
        case .after: out = (e, e.adding(.year, 1).adding(.day, -1))
        case .before: out = (e.adding(.year, -1), e.adding(.day, -1))
        case .day: out = (e, e)
        case .week: out = DateMath.whole(e, .week)
        case .month: out = DateMath.month(e.y, e.m)
        case .year: out = DateMath.year(e.y)
        }
        guard out.0 <= dates.today || direction == .future else { return unclear(range) }
        add(span(out, .lifeEvent, soft: true), range)
    }
}
