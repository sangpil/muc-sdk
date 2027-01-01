import Foundation
import SpokenBase

// 날짜와 구간 — 달 · 날(해는 있으면) · 두 자리 해 · 「A … B」.

/// 말한 날의 조각 — 없는 칸은 nil.
private struct Piece {
    var y: Int?, m: Int?, d: Int?
}

extension EnglishParse {
    /// 날 낱말 · 날짜 · 구간.
    mutating func readDate(_ rule: EnglishWords.Rule, _ range: Range<Int>, _ g: [String]) {
        switch rule.kind {
        case .offsetDay: add(day(dates.today.adding(.day, rule.value ?? 0), .relative), range, definite: true)
        case .dayRange: dayRange(range, first: g[0], last: g[1], month: g[2], year: g[3])
        case .monthDayRange: dayRange(range, first: g[1], last: g[2], month: g[0], year: g[3])
        case .range: span(range, from: g[0], to: g[1])
        case .isoDate: full(range, y: Int(g[0]), m: Int(g[1]), d: Int(g[2]))
        case .monthDayYear: full(range, y: Int(g[2]), m: words.month(g[0]), d: leading(g[1]))
        case .dayMonthYear: full(range, y: Int(g[2]), m: words.month(g[1]), d: leading(g[0]))
        case .numericDate: numeric(range, first: g[0], second: g[1], year: g.count > 2 ? g[2] : "")
        default: break
        }
    }

    /// 달 · 날(해는 있으면) — 없는 날(2월 30일)은 묻는다.
    private mutating func full(_ range: Range<Int>, y: Int?, m: Int?, d: Int?) {
        guard let m, let d else { return }
        if let y {
            guard let x = dates.valid(y, m, d) else { return unclear(range) }
            return add(day(x, .absolute), range)
        }
        // 「this May 15」 는 올해를 말한다
        if Rx.has(before(range.lowerBound), words.frame.thisBefore) {
            guard let x = dates.valid(dates.today.y, m, d), !contradicts((x, x)) else { return unclear(range) }
            return add(day(x, .absolute), range)
        }
        choose(days(m, d), .absolute, range)
    }

    /// 두 자리 해가 가리키는 해 — 올해까지면 그 해 · 앞으로 마흔 해 안이면 두 세기 · 그 너머면 앞 세기. 부르는 쪽이 앞일이라고 하면 앞의 것, 벌어진 일이라고 하면 지난 것.
    private func shortYears(_ short: Int) -> [Int] {
        let base = dates.today.y, here = base / 100 * 100 + short
        if callerFuture {
            let ahead = here < base ? here + 100 : here
            return ahead - base <= 40 ? [ahead] : []
        }
        if callerPast { return [here <= base ? here : here - 100] }
        if here <= base { return direction == .future && here < base ? [] : [here] }
        if here - base > 40 { return direction == .future ? [] : [here - 100] }
        return [here - 100, here]
    }

    /// 해 없는 달과 날의 후보(29일이 없는 해는 건너뛴다).
    private func days(_ m: Int, _ d: Int) -> [(CivilDay, CivilDay)] {
        nearest { y in dates.valid(y, m, d).map { ($0, $0) } }
    }

    /// 「3/5」 — 둘 다 12 이하이고 다르면 두 읽기 · 하나가 12 를 넘으면 그것이 날이다.
    private mutating func numeric(_ range: Range<Int>, first: String, second: String, year: String) {
        guard let a = Int(first), let b = Int(second) else { return }
        let readings: [(m: Int, d: Int)]
        if a > 12, b <= 12 { readings = [(b, a)] }
        else if b > 12, a <= 12 { readings = [(a, b)] }
        else if a <= 12, b <= 12 { readings = a == b ? [(a, a)] : [(a, b), (b, a)] }
        else { return }
        var years = [Int(year)].compactMap { $0 }
        if year.count == 2, let short = years.first {
            years = shortYears(short)
            guard !years.isEmpty else { return unclear(range) }
        }
        if years.isEmpty, readings.count == 1 { return full(range, y: nil, m: readings[0].m, d: readings[0].d) }
        let spans = readings.flatMap { r in
            years.isEmpty ? days(r.m, r.d) : years.compactMap { y in dates.valid(y, r.m, r.d).map { ($0, $0) } }
        }
        choose(spans, .absolute, range)
    }

    // ── 구간

    private func piece(_ s: String) -> Piece? {
        var month: Int?, numbers: [Int] = []
        for token in s.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init) {
            if let m = words.month(token) { month = m; continue }
            if let n = leading(token) { numbers.append(n) }
        }
        if month == nil, numbers.count == 3, numbers[0] > 1000 { return Piece(y: numbers[0], m: numbers[1], d: numbers[2]) }
        var p = Piece(m: month)
        for n in numbers {
            if (1900...2099).contains(n) { p.y = n } else if n <= 31 { p.d = n } else { return nil }
        }
        if p.m == nil, p.d != nil || p.y == nil { return nil }
        return p
    }

    /// 조각 하나의 첫 날 · 끝 날 — 날 · 달 · 해.
    private func unit(_ p: Piece) -> (CivilDay, CivilDay)? {
        guard let y = p.y else { return nil }
        if let d = p.d { return p.m.flatMap { dates.valid(y, $0, d) }.map { ($0, $0) } }
        if let m = p.m { return (1...12).contains(m) ? DateMath.month(y, m) : nil }
        return DateMath.year(y)
    }

    private mutating func dayRange(_ range: Range<Int>, first: String, last: String, month: String, year: String) {
        guard let m = words.month(month), let a = leading(first), let b = leading(last) else { return }
        let y = Int(year)
        interval(range, Piece(y: y, m: m, d: a), Piece(y: y, m: m, d: b))
    }

    private mutating func span(_ range: Range<Int>, from: String, to: String) {
        guard let a = piece(from) else { return }
        if let b = piece(to) {
            // 「May-2019」 · 「2018 to May」 — 달만인 쪽과 해만인 쪽은 두 끝으로 보지 않는다
            let bare = { (p: Piece) in p.d == nil && (p.m == nil) != (p.y == nil) }
            if bare(a), bare(b), (a.m == nil) != (b.m == nil) { return }
            return interval(range, a, b)
        }
        guard to.first(where: \.isNumber) == nil else { return }
        // 「지금까지」 — A 부터 오늘까지. 해를 말하지 않은 A 는 오늘을 넘지 않는 가장 가까운 것이다
        let start = a.y == nil ? dates.latest { unit(Piece(y: $0, m: a.m, d: a.d)) } : unit(a)
        guard let start, start.0 <= dates.today else { return unclear(range) }
        add(span((start.0, dates.today), .absolute), range, head: start, open: true)
    }

    /// A 의 처음 … B 의 끝 — 빠진 해는 서로에게서 잇고, 둘 다 없으면 방향 쪽의 B.
    private mutating func interval(_ range: Range<Int>, _ a: Piece, _ b: Piece) {
        var a = a, b = b
        let yearless = b.y == nil ? (month: b.m, day: b.d) : nil
        // 첫 날의 자리 · 끝 날의 자리 — 달만 말한 끝은 그 달의 마지막 날까지다
        let order = { (p: Piece) in (p.m ?? 1) * 100 + (p.d ?? 1) }
        let reach = { (p: Piece) in (p.m ?? 12) * 100 + (p.d ?? 31) }
        // 해만 말한 쪽과 달 · 날만 말한 쪽은 서로의 해를 잇지 않는다(「from 2018 to May 3」)
        let yearOnly = { (p: Piece) in p.y != nil && p.m == nil }, noYear = { (p: Piece) in p.y == nil && p.m != nil }
        if yearOnly(a) && noYear(b) || noYear(a) && yearOnly(b) { return unclear(range) }
        if a.y == nil, let y = b.y { a.y = order(a) > reach(b) ? y - 1 : y }
        else if b.y == nil, let y = a.y { b.y = reach(b) < order(a) ? y + 1 : y }
        else if a.y == nil, b.y == nil {
            guard b.m != nil else { return unclear(range) }
            let (from, to) = (a, b)
            let spans = nearest { y -> (CivilDay, CivilDay)? in
                var a = from, b = to
                b.y = y
                a.y = order(a) > reach(b) ? y - 1 : y
                guard let first = unit(a), let last = unit(b), first.0 <= last.1 else { return nil }
                return (first.0, last.1)
            }
            guard spans.count == 1 else {
                if spans.isEmpty { return unclear(range) }
                return add(.choice(spans, rule: EnglishRuleName.absolute.rawValue), range, yearless: yearless)
            }
            b.y = spans[0].1.y
            a.y = order(a) > reach(b) ? spans[0].1.y - 1 : spans[0].1.y
        }
        guard let first = unit(a), let last = unit(b), first.0 <= last.1 else { return unclear(range) }
        add(span((first.0, last.1), .absolute), range, head: first, tail: last, yearless: yearless)
    }
}
