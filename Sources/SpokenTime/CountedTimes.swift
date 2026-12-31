import Foundation
import SpokenBase

// 셀 자리가 되는 말한 때들 — 해 · 달 · 날과, 해 없이 말한 작은 때(「5월에 · 여름에 · 20일에 · 금요일에」).
//   해 없는 때는 바로 앞에 말한 때 뒤로 처음 오는 그때다 — 「2085년 3월에 이사했고 여름에 취직했다」의 여름은 2085년 여름이다.
//   앞의 때가 이름씨를 꾸미면(「2080년에 산 차를 5월에 팔았다」) 그 해를 잇지 않는다.
//   앞의 때에 이어 붙은 요일 · 계절 · 연말(「3월 5일 월요일 · 3년 전 여름」)은 그 때를 좁힌다. 되풀이에 붙은 때(「매년 3월에 · 토요일마다」)는 셀 자리가 아니다.

extension SpanReader {
    /// 글에 말한 때들(나온 차례) — 상한(「N년 안에」)과 낱말에 걸친 것은 때가 아니다. `known` = 이 글 앞에서 안 때.
    ///   앞의 때를 모르는 작은 때는 내지 않고, 해 없는 달은 기준 시각의 해로 둔다.
    func saidTimes(_ text: String, now: Date, after known: S? = nil) -> [S] {
        let chars = Array(text), end = { (x: S) in x.parts.last!.upperBound }
        let owned = { (x: S) in self.describesNoun(String(chars[end(x)...].prefix(SpanReader.tailReach))) != nil }
        var out: [S] = []
        for x in mentions(text, now: now).sorted(by: { end($0.time) < end($1.time) }) {
            var y = x.time
            let start = y.parts.first?.lowerBound ?? 0, between = out.last.flatMap { end($0) <= start ? String(chars[end($0)..<start]) : nil }
            if x.small, let turn = x.turn, let a = out.last, let between, let whole = narrowed(a, y, turn, between: between, owned: owned(a), today: d(now)) {
                out[out.count - 1] = whole
                continue
            }
            if let turn = x.turn {
                let before = out.last { (x.small || !$0.bare) && !owned($0) } ?? known
                if let placed = before.flatMap({ SpanReader.next(y, turn, after: $0) }) { y = placed } else if x.small { continue }
            }
            if let a = out.last, let between, isChoice(between, after: a.phrase), let both = SpanReader.joint(a, y) { out[out.count - 1] = both } else { out.append(y) }
        }
        return out
    }
    /// 문장의 남은 글 `rest` 에 지난 일의 때를 따로 말했는가 — 날을 낼 수 없는 앞 거리(「며칠 전에」)도 때다.
    func saysPastTime(after rest: Substring, now: Date) -> Bool {
        let near = tail(rest).text, unread = SpanReader.ends(near, Rx.all(near, p.agoUnread))
        return (saidTimes(near, now: now).filter { $0.from <= d(now) }.compactMap { $0.parts.last?.upperBound } + unread).contains { end in
            let after = String(near.dropFirst(end))
            return !belongsToNoun(after) && saysPast(after: after[...])
        }
    }
    /// 글에서 읽은 때들(차례 없이) — 되풀이에 붙은 때(「매년 3월에 · 토요일마다」)는 아니다. 두 때의 말이 하나로 묶였는데 사이에 일이 서면(「작년 가을에 이사했고 1월에 취직했다」) 그 일의 뒤에서 나눠 읽는다.
    private func mentions(_ text: String, now: Date) -> [Said] {
        var body = SpanReader.blanked(SpanReader.blanked(SpanReader.splitSino(text, p), p.habitTime), p.vagueUnit), found: [Said] = []
        for _ in 0..<SpanReader.most {
            guard let x = absRel(body, now: now, since: false), !x.parts.isEmpty else { break }
            if let cut = deedEnd(inside: x, text) {
                return mentions(String(text.prefix(cut)), now: now) + mentions(String(text.dropFirst(cut)), now: now).map { $0.moved(by: cut) }
            }
            body = SpanReader.gapped(body, x.parts)
            guard !x.bound, solid(Mention(s: x, parts: x.parts, mask: x.parts, life: false), text) || compound(x, text) else { continue }
            found.append(Said(time: x, turn: x.bare ? yearly(x) : nil, small: false))
        }
        return found + smallTimes(body, now: now)
    }
    /// 때 `x` 의 토막들 사이에 선 마지막 일의 끝 자리.
    private func deedEnd(inside x: S, _ text: String) -> Int? {
        guard x.parts.count > 1 else { return nil }
        let chars = Array(text)
        for (a, b) in zip(x.parts, x.parts.dropFirst()).reversed() where a.upperBound < b.lowerBound {
            let between = String(chars[a.upperBound..<b.lowerBound])
            if let done = between.split(separator: " ").last(where: { closes($0) }) { return a.upperBound + between.distance(from: between.startIndex, to: done.endIndex) }
        }
        return nil
    }
    /// 다른 낱말이 붙어도 때인 말인가 — 「여름휴가 때 · 5월달에 · 그저께저녁에」.
    private func compound(_ x: S, _ text: String) -> Bool {
        guard let first = x.parts.first?.lowerBound, let last = x.parts.last?.upperBound else { return false }
        let chars = Array(text)
        return (first == 0 || !chars[first - 1].isLetter) && Rx.has(String(chars[last...].prefix(SpanReader.tailReach)), p.timeCompound)
    }
    /// 앞의 때 `a` 와 한 마디에 이어 선 작은 때 `x`(「3년 전 여름 · 작년 어느 봄날 · 3월 5일 월요일」) — 그 때 안이면 그만큼 좁힌 한 때다. 따로 선 때면 nil.
    ///   붙어 섰는데(「3월 5일인 월요일」도 같다) 어긋나면(「3월 5일 일요일 · 7일 전 금요일」) 앞의 때가 또렷하다. 「2주 전 금요일」의 「2주 전」은 오늘과 같은 요일로 읽힌 날이라 그 주의 금요일이다.
    private func narrowed(_ a: S, _ x: S, _ turn: Turn, between: String, owned: Bool, today: D) -> S? {
        let bare = between.trimmingCharacters(in: CharacterSet(charactersIn: " ,(")), tight = bare.isEmpty || Rx.has(bare, p.thatIs)
        guard tight || !owned && between.hasPrefix(" ") && !bare.split(separator: " ").contains(where: { closes($0) || Rx.has(String($0), p.sentenceEnd) }) else { return nil }
        var y = SpanReader.next(x, turn, after: a)
        if tight, case .week(let k, let days) = turn, a.from == a.to, a.from != today, a.rule == "relative", a.from.weekday == today.weekday, words.weekUnits.contains(where: { Rx.holds(a.phrase, $0) }) {
            y = x
            y?.from = a.from.weekStart.adding(.day, k)
            y?.to = a.from.weekStart.adding(.day, k + days - 1)
        } else if let z = y, a.from > z.from || z.from > a.to || a.from == z.from && z.to > a.to {
            y = nil
        }
        guard y != nil || tight && !isChoice(between, after: a.phrase) else { return nil }
        var whole = y ?? a
        (whole.soft, whole.bare, whole.phrase, whole.parts) = (a.soft || whole.soft, a.bare, a.phrase + x.phrase, a.parts + x.parts)
        return whole
    }
    /// 고름으로 이은 두 때(「3월이나 4월에」)를 합친 구간(흐림) — 떨어졌으면 nil.
    static func joint(_ a: S, _ b: S) -> S? {
        guard touch(a, b) else { return nil }
        return S(from: min(a.from, b.from), to: max(a.to, b.to), rule: named(a.rule, b.rule), soft: true, phrase: a.phrase + b.phrase, parts: a.parts + b.parts, bare: a.bare && b.bare)
    }
    /// 두 때 사이가 고름 말뿐인가(「사흘 뒤인가 열흘 뒤」) — 앞의 때 `said` 의 글이 고름 말까지 든 것도 같다(「2085년인가」는 통째로 흐린 해다).
    func isChoice(_ between: String, after said: String = "") -> Bool {
        (Rx.strip(between).isEmpty ? [between, said.suffix(2) + between] : [between]).contains { Rx.groups($0, p.choiceBetween)?.contains { !$0.isEmpty } ?? false }
    }

    /// 말한 때 하나 — 해 없이 말한 것은 되돌아오는 차례(`turn`)와 함께 든다. `small` = 앞의 때를 알아야 때가 되는 말이다.
    private struct Said {
        var time: S
        let turn: Turn?, small: Bool

        func moved(by n: Int) -> Said {
            var x = self
            x.time.parts = time.parts.map { $0.lowerBound + n..<$0.upperBound + n }
            return x
        }
    }
    /// 되돌아오는 차례 — 해마다 오는 구간 · 달마다 오는 날 · 주마다 오는 요일(월요일이 0)과 그 날 수.
    enum Turn { case year(D, D), month(Int), week(Int, days: Int) }

    /// 요일이 되돌아오는 차례 — `weekday` 는 낱말 표의 요일 번호이고 없으면 주말이다.
    static func weekly(_ weekday: Int?) -> Turn { weekday.map { .week(($0 + 5) % 7, days: 1) } ?? .week(5, days: 2) }

    /// 해 없이 말한 때가 되돌아오는 차례 — 기준 해에 없어 굴러간 「2월 29일」은 말한 날로 되돌린다.
    func yearly(_ s: S) -> Turn {
        guard s.from == s.to, let said = Rx.ints(Rx.strip(s.phrase), p.monthDay), said.count == 2, (said[0], said[1]) != (s.from.m, s.from.d), DayReader.isMonthDay(said[0], said[1]) else { return .year(s.from, s.to) }
        let there = D(s.from.y, said[0], said[1])
        return .year(there, there)
    }

    /// 읽개가 읽고 남은 글 `body` 의 작은 때 — 계절 · 날 · 요일 · 주말 · 연말.
    private func smallTimes(_ body: String, now: Date) -> [Said] {
        let n = d(now)
        var out: [Said] = [], at = body.startIndex
        while out.count < SpanReader.most, let m = Rx.next(body, p.smallTime, from: at) {
            at = m.range.upperBound
            let said = String(body[m.range]), word = { (i: Int) in m.g[i].map { String(body[$0]) } }
            let turn: Turn
            if let w = word(0) ?? word(4) {
                let (from, to) = season(w, in: n.y)
                turn = .year(from, to)
            } else if let said = word(1) {
                guard let day = Int(said) else { continue }
                turn = .month(day)
            } else if let k = word(2).flatMap({ words.weekday[$0] }) {
                turn = SpanReader.weekly(k)
            } else if word(3) != nil {
                turn = SpanReader.weekly(nil)
            } else {
                turn = .year(D(n.y, 10, 1), D(n.y, 12, 31))
            }
            let time = S(from: n, to: n, rule: "relative", soft: (word(0) ?? word(4)) != nil, phrase: said, parts: [SpanReader.offsets(body, m.range)], bare: true)
            out.append(Said(time: time, turn: turn, small: true))
        }
        return out
    }

    /// 읽개가 읽고 남은 글의 「9일에 · 연말에」 — 되풀이에 붙은 것은 아니다.
    func smallDates(_ body: String, now: Date) -> [(time: S, turn: Turn, at: Int)] {
        guard Rx.has(body, p.smallTime) else { return [] }
        return smallTimes(SpanReader.blanked(body, p.habitTime), now: now).compactMap { x in
            guard let turn = x.turn, let at = x.time.parts.first?.lowerBound else { return nil }
            var time = x.time
            switch turn {
            case .month: break
            case .year(let from, let to) where from.m == 10 && to.m == 12: time.soft = true
            case .year, .week: return nil
            }
            return (time, turn, at)
        }
    }

    /// 해 없이 말한 때 `x` 가 `known` 뒤로 처음 오는 자리 — 날은 앞의 때가 한 달 안일 때, 요일은 한 주 안일 때만 안다.
    static func next(_ x: S, _ turn: Turn, after known: S) -> S? {
        var y = x
        y.bare = known.bare
        switch turn {
        case .year(let from, let to):
            // 구간의 끝인 달의 끝 날은 옮겨 간 해에서도 그 달의 끝 날이다(하루로 말한 「2월 28일」은 그 날이다)
            let moved = { (a: D, n: Int) in from < to && a == D.last(a.y, a.m) ? D.last(a.y + n, a.m) : a.adding(.year, n) }
            let years = known.from.y - from.y, near = moved(to, years) < known.from ? years + 1 : years
            // 그 해에 없는 날(2월 29일)은 그 날이 있는 해까지 간다
            let n = from == to ? (near...near + 8).first { D.last(from.y + $0, from.m).d >= from.d } ?? near : near
            (y.from, y.to) = from == to ? (D(from.y + n, from.m, from.d), D(from.y + n, from.m, from.d)) : (from.adding(.year, n), moved(to, n))
        case .month(let day):
            let first = D(known.from.y, known.from.m, 1), month = day < known.from.d ? first.adding(.month, 1) : first
            guard known.to < known.from.adding(.month, 1), (1...D.last(month.y, month.m).d).contains(day) else { return nil }
            (y.from, y.to) = (D(month.y, month.m, day), D(month.y, month.m, day))
        case .week(let k, let days):
            guard known.to < known.from.adding(.day, 7) else { return nil }
            let here = known.from.weekStart.adding(.day, k), gone = here.adding(.day, days - 1) < known.from || known.from == known.to && here == known.from
            y.from = gone ? here.adding(.day, 7) : here
            y.to = y.from.adding(.day, days - 1)
        }
        return y
    }
}
