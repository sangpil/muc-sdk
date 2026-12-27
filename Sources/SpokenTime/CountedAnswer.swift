import Foundation
import SpokenBase

// 센 토막의 답 — 잰 곳(`Base`)에서 거리(`Total`)만큼 간 구간과, 글의 자리표가 가리키는 답을 내는 손.
//   날을 알면 그 날에서 달력으로 센다 · 말한 때뿐이면 그 구간을 민다(늘 흐림) · 지난 일인데 센 날이 오늘 뒤면 묻는다.

extension SpanReader {
    enum Way: Sendable { case after, before, within }
    /// 이어 센 거리(「전」은 음수) — 단위는 가장 굵은 토막의 것 · 흐림은 하나라도 흐리면 · 「안에」가 하나라도 있으면 구간.
    ///   토막은 말한 차례로 달력에 더한다(1월 30일의 「하루 뒤 · 한 달 뒤」는 1월 31일에서 한 달이다).
    struct Total: Sendable {
        typealias Step = (months: Int, days: Int)
        private var steps: [(early: Step, late: Step)] = []
        var unit = DistanceUnit.day
        var soft = false, within = false
        /// 「안에」 토막이 열두 달 이상의 달 거리인가 — 끝은 그 날의 전날이다.
        private(set) var closesYear = false

        mutating func add(_ n: Distance, _ way: Way, soft said: Bool) {
            switch way {
            case .after: steps.append((n.lo, n.hi))
            case .before: steps.append(((-n.hi.months, -n.hi.days), (-n.lo.months, -n.lo.days)))
            case .within: steps.append(((0, 0), n.hi))
            }
            unit = max(unit, n.unit)
            within = within || way == .within
            closesYear = closesYear || way == .within && n.hi.months >= 12 && n.hi.days == 0
            soft = soft || said || n.approximate || way == .within
        }
        /// `a` 에서 이른 쪽 · 늦은 쪽으로 센 날.
        func early(from a: D) -> D { steps.reduce(a) { $0.adding(.month, $1.early.months).adding(.day, $1.early.days) } }
        func late(from a: D) -> D { steps.reduce(a) { $0.adding(.month, $1.late.months).adding(.day, $1.late.days) } }

        /// 두 달이 넘는 때(나이 · 해 · 철)를 한 달에 못 미치게 가는가 — 그러면 구간을 며칠 밀지 않고 말한 때를 답으로 낸다(끝 무렵에서 센 날은 그 때를 며칠 넘을 수 있다).
        func stays(in said: S) -> Bool {
            let a = said.from
            return a.adding(.month, 2) <= said.to && early(from: a) > a.adding(.month, -1) && late(from: a) < a.adding(.month, 1)
        }
    }
    /// 센 거리를 재는 곳 — 사건의 키 · 맥락의 날(말한 때가 있으면 그 안의 것) · 말한 때 · 「A로부터」로 밝힌 자리인가.
    struct Base: Sendable {
        let key: String?
        let days: [D]
        let said: S?
        var stated = false
        /// 다시 겪은 사건인데(「새 회사에 들어가고」) 첫 기록이 날에 들었는가 — 첫 기록은 그 일이 아니다.
        var again = false

        /// 달력의 걸음(「이튿날 · 이듬해」)을 재는 곳 — 그 때가 든 날 · 주 · 달 · 해로 넓힌다(「작년 12월」의 이듬해는 올해다). 해를 넘긴 계절은 시작한 해의 것이다(「겨울에 결혼했고」의 1월도 그렇다).
        func opened(_ unit: DistanceUnit) -> Base {
            let opening = said.flatMap { unit == .year && $0.from.y < $0.to.y && $0.to < $0.from.adding(.month, 6) ? $0.from.m : nil }
            let wide = said.map { x in
                guard Base.fits(x, unit) else { return x }
                let (from, to) = DateMath.whole(x.from, unit)
                var y = x
                (y.from, y.to) = (from, to)
                return y
            }
            let days = days.map { a in DateMath.whole(opening.map { a.m < $0 } ?? false ? a.adding(.year, -1) : a, unit).0 }
            return Base(key: key, days: days, said: wide, stated: stated, again: again)
        }
        /// 때 `x` 가 단위 하나에 드는가 — 해를 넘긴 계절은 시작한 해의 것이다.
        static func fits(_ x: S, _ unit: DistanceUnit) -> Bool { x.to <= DateMath.whole(x.from, unit).1 || unit == .year && x.to < x.from.adding(.month, 6) }
    }

    /// 맥락의 날이 말한 때 안인가 — 해를 기준 해로 채운 때(「5월에」)는 해를 따지지 않는다.
    func inside(_ a: D, _ said: S) -> Bool {
        guard said.bare else { return said.from <= a && a <= said.to }
        let x = (a.m, a.d), from = (said.from.m, said.from.d), to = (said.to.m, said.to.d)
        return from <= to ? (from <= x && x <= to) : (x >= from || x <= to)
    }

    /// 날 `a` 에서 센 구간.
    private func count(from a: D, _ t: Total, phrase: String) -> S {
        if t.within {
            var to = t.late(from: a)
            if t.closesYear { to = to.adding(.day, -1) }
            return S(from: t.early(from: a), to: to, rule: "lifeEvent", soft: true, phrase: phrase)
        }
        let x = t.early(from: a), y = t.late(from: a)
        return S(from: DateMath.whole(min(x, y), t.unit).0, to: DateMath.whole(max(x, y), t.unit).1, rule: "lifeEvent", soft: t.soft, phrase: phrase)
    }

    /// 말한 때의 구간을 센 거리만큼 민 것(늘 흐림).
    func shift(_ said: S, _ t: Total, phrase: String) -> S {
        let past = said.to.adding(.day, 1)
        let from = t.early(from: said.from)
        // 옮겨 간 달에 그날이 없으면 끝이 처음에 선다
        let end = max(from, t.late(from: past).adding(.day, -1))
        // 말한 때가 센 단위보다 좁으면(하루에서 달을 셈) 구간은 센 단위를 따른다
        let next = switch t.unit {
        case .day: said.from.adding(.day, 1)
        case .week: said.from.adding(.day, 7)
        case .month: said.from.adding(.month, 1)
        case .year: said.from.adding(.year, 1)
        }
        // 생년 · 기록에서 센 때(학교의 처음과 끝)를 민 것은 그 갈래의 이름을 잇는다
        let rule = said.rule == "lifeEvent" ? said.rule : "relative"
        guard !t.within, past < next else { return S(from: from, to: end, rule: rule, soft: true, phrase: phrase) }
        return S(from: DateMath.whole(from, t.unit).0, to: DateMath.whole(end, t.unit).1, rule: rule, soft: true, phrase: phrase)
    }

    /// 지난 일을 생년에서 센 앞날에서 센 것인가(열여섯 살의 「마흔 살에 결혼하고 2년 뒤에 이사했다」) — 생년과 말이 어긋나므로 묻는다.
    func outruns(_ from: Base, _ rest: Substring, now: Date) -> Bool {
        guard direction == .past, let said = from.said, said.from > d(now) else { return false }
        return (from.stated || !["absolute", "relative"].contains { said.rule.hasPrefix($0) }) && saysPast(after: rest)
    }

    /// 토막의 답 — nil 이면 날을 내지도 묻지도 않는다(키도 말한 때도 없다). `direct` = 구간만(묻기는 nil).
    func answer(_ from: Base, _ t: Total, phrase: String, now: Date, direct: Bool = false) -> Counted.Answer? {
        let today = d(now)
        // 해까지 밝힌 앞일(「내년 5월에」)을 말했으면 센 날이 앞인 것이 맞다. 해를 채운 때(「12월에」)는 지난 일이면 묻는다
        let past = direction == .past && !from.stated && !(from.said.map { !$0.bare && $0.from > today } ?? false)
        let conflict = { (candidates: [S]) in direct ? nil : Counted.Answer.ask(.conflict, from.key, candidates.map(finish)) }
        // 지난 일인지는 넓힌 구간이 아니라 센 날로 가린다(9월 20일의 「한 달 뒤」는 10월 1일이 아니라 10월 20일이다)
        if !from.days.isEmpty {
            let days = past ? from.days.filter { t.early(from: $0) <= today } : from.days
            var spans: [S] = []
            for a in days {
                let s = count(from: a, t, phrase: phrase)
                if !spans.contains(where: { $0.from == s.from && $0.to == s.to }) { spans.append(s) }
            }
            if spans.count > 1 { return conflict(spans) }
            // 다시 겪은 일인데 뒤의 기록이 오늘을 넘어 첫 기록만 남으면 그 날을 모른다
            return from.again && days.count < from.days.count ? conflict([]) : spans.first.map { .span($0) } ?? conflict([])
        }
        if let said = from.said {
            if past && t.early(from: said.from) > today { return conflict([]) }
            // 넓은 때를 벗어나지 않는 거리는 구간을 밀지 않는다 — 「A로부터」로 밝혀 센 것은 센다
            guard !from.stated, t.stays(in: said) else { return .span(shift(said, t, phrase: phrase)) }
            var kept = said
            kept.phrase = phrase
            return .span(kept)
        }
        if direct { return nil }
        return from.key.map { .ask(.needsAnchor, $0, []) }
    }

    /// 센 답을 바로 뒤에 선 때(「3년 뒤 5월」 · 「이듬해 봄」 · 「다음 달 5일 · 초」 · 「다음 주 화요일」)로 좁힌 것과 그 글자 수. 좁힐 것이 없거나 여럿이면 그대로 · 0.
    ///   지난 일인데 좁힌 때가 오늘 뒤면(「재작년에 결혼했고 2년 뒤 12월에」) 묻는다.
    func narrowed(_ found: Counted.Answer, _ t: Total, _ rest: Substring, now: Date) -> (answer: Counted.Answer, length: Int) {
        let after = String(rest.prefix(16))
        guard case .span(let x) = found, let (from, to, said, end) = part(of: x, t.unit, after, now: now) else { return (found, 0) }
        let near = S(from: from, to: to, rule: x.rule, soft: true, phrase: x.phrase + Rx.strip(said)), past = direction == .past && x.from <= d(now) && from > d(now)
        return (past ? .ask(.conflict, nil, []) : .span(near), after.distance(from: after.startIndex, to: end))
    }
    /// 센 구간 `x` 에서 뒤 말이 이르는 토막 — 주는 요일 · 달은 그 달의 날과 초 · 중순 · 말 · 달과 해는 달과 계절(해에서 센 계절은 해를 넘긴 겨울도 온전히).
    private func part(of x: S, _ unit: DistanceUnit, _ after: String, now: Date) -> (from: D, to: D, said: String, end: String.Index)? {
        let year = { (y: Int) in "\(y)" + self.words.yearSuffix + " " }
        if unit == .week {
            guard let m = Rx.first(after, p.stepWeekday), x.to <= x.from.adding(.day, 6) else { return nil }
            let day = x.from.weekStart.adding(.day, words.weekday[m.g[0]].map { ($0 + 5) % 7 } ?? 5)
            return (day, m.g[0].isEmpty ? day.adding(.day, 1) : day, String(after[m.range]), m.range.upperBound)
        }
        if unit == .month, let m = Rx.first(after, p.stepDay) {
            guard x.from.y == x.to.y, x.from.m == x.to.m, let y = absRel(year(x.from.y) + "\(x.from.m)" + words.monthUnit + " " + m.g[0], now: now, since: false), x.from < y.from || y.to < x.to else { return nil }
            return (y.from, y.to, m.g[0], m.range.upperBound)
        }
        guard unit >= .month, x.to.y - x.from.y < 3, let m = Rx.first(after, p.stepNarrow) else { return nil }
        let inside = (x.from.y...x.to.y).compactMap { absRel(year($0) + m.g[0], now: now, since: false) }.filter { $0.from <= x.to && x.from <= $0.to }
        guard inside.count == 1, let y = inside.first else { return nil }
        return unit == .year ? (y.from, y.to, m.g[0], m.range.upperBound) : (max(x.from, y.from), min(x.to, y.to), m.g[0], m.range.upperBound)
    }

    /// 「A부터 B까지」의 B 에 앞 사건에서 센 때가 있는가 — 말 고침 앞의 글에서 본다(센 때를 고쳐 말한 끝도 센 글에서 고친다).
    func endsCounted(_ text: String) -> Bool {
        Rx.groups(Rx.strip(text), p.fromUntil)?.first?.unicodeScalars.contains(where: SpanReader.isMark) ?? false
    }

    /// 읽는 글에 선 자리표의 답.
    func countedRead(_ t: String) -> Life? {
        guard !counted.isEmpty, let i = t.unicodeScalars.firstIndex(where: { (SpanReader.markBase..<SpanReader.markBase + UInt32(counted.count)).contains($0.value) }) else { return nil }
        let x = counted[Int(t.unicodeScalars[i].value - SpanReader.markBase)]
        let r = i..<t.unicodeScalars.index(after: i)
        switch x.answer {
        case .span(let s): return .span(s, r)
        case .ask(let why, let key, _): return .ask(why, key, why == .conflict ? "conflict" : "lifeEvent", r)
        }
    }
    /// 센 토막 `x` 가 글에 따로 선 때 `a` 를 이기는가 — 앞에 말한 때 뒤로 이어 센 때다(「3월에 이사하고 4월에 취직했는데 두 달 뒤에 그만뒀다」는 그만둔 때다).
    ///   센 자리도 센 날도 `a` 보다 앞이면 옛일을 떠올린 것이라(「지난주에 할머니 댁에 갔다. 할머니는 2050년에 결혼해 2년 뒤에 …」) `a` 가 이 글의 때고, `a` 안에 들면 읽는 차례가 좁힌다.
    ///   해 없는 달(「… 두 달 뒤에 취직했다. 8월에 그만뒀다」)은 해를 말한 때에서 센 것에 지고, 지난 일의 글에서 앞날(「내년에 결혼한다」)은 지난 때에 진다.
    func follows(_ x: Life, _ a: S, _ raw: String, _ t: String, now: Date) -> Bool {
        guard let c = t[x.range].unicodeScalars.first, SpanReader.isMark(c), case let i = Int(c.value - SpanReader.markBase), counted.indices.contains(i), let end = a.parts.last?.upperBound else { return false }
        let from = counted[i].from, at = lifeReach(x, raw: raw, t: t)
        var known = [from.days.first, from.said?.from]
        if case .span(let s) = counted[i].answer {
            let coming = { (y: S) in self.direction == .past && y.from > self.d(now) }
            if coming(a), !coming(s), from.said != nil { return true }
            // 넓은 때 뒤로 이어 센 때(「2085년에 이사했다. 12월에 취직했고 두 달 뒤에 …」)는 그 때의 끝에서 자르지 않는다 — 센 달 안의 날(「두 달 뒤에, 정확히 5월 1일에」)은 그 날이다
            let onward = from.said != nil && a.from <= s.from && !(s.from <= a.from && a.to < s.to)
            if SpanReader.meet(a, s) && !onward || coming(s) && !coming(a) { return false }
            known.append(s.from)
        }
        if a.bare, from.said?.bare == false { return true }
        guard end <= at.lowerBound, known.contains(where: { $0.map { a.from <= $0 } ?? false }) else { return false }
        return from.said != nil || aside(raw[raw.index(raw.startIndex, offsetBy: at.upperBound)...]) == nil
    }
    /// 때를 말한 글 `said` 의 출처 — 자리표가 든 것은 센 때다.
    func source(_ said: Substring) -> Mention.Source {
        counted.indices.first { said.contains(SpanReader.mark($0)) }.map { .counted(carried: counted[$0].from.said != nil) } ?? .said
    }
    /// 그 토막이 묻는 후보.
    func countedCandidates(_ said: Substring) -> [SpokenReading.Span] {
        for (i, x) in counted.enumerated() where said.contains(SpanReader.mark(i)) {
            if case .ask(_, _, let candidates) = x.answer { return candidates }
        }
        return []
    }
}
