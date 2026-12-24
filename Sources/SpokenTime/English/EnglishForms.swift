import Foundation
import SpokenBase

// 꼴마다의 셈 — 맞은 토막의 묶음을 날의 구간으로. 정할 수 없으면 묻는 토막을 남기고, 꼴이 아니면 가리지 않는다(남은 글자가 `leftovers` 에 걸린다).

/// 규칙의 이름(`Span.rule` · `Ask.rule` 과 같은 낱말) — 열린 낱말이라 이 열거 밖의 이름은 자원에서 온다.
enum EnglishRuleName: String {
    case absolute, relative, season, age, ageBand, lifeEvent, era, none, vague, conflict
    /// 계절로 좁힌 이름.
    var seasonal: String { "\(rawValue)+\(EnglishRuleName.season.rawValue)" }
}

/// 말한 날의 조각 — 없는 칸은 nil.
private struct Piece {
    var y: Int?, m: Int?, d: Int?
}

extension EnglishParse {
    mutating func read(_ rule: EnglishWords.Rule, _ range: Range<Int>, _ g: [String]) {
        guard !range.isEmpty, range.allSatisfy({ text.work[$0] != EnglishText.blank }) else { return }
        switch rule.kind {
        case .poison: blocked = true; text.hide(range)
        case .comparison:
            let compared = range.lowerBound..<max(range.upperBound, clauseEnd(after: range.upperBound))
            if text.has(words.comparedDate, in: compared) { blocked = true }
            text.hide(compared)
        case .recurring: recurring = true; text.hide(range)
        case .recurringOther: otherHabit = true; text.hide(range)
        case .vague: vagues.append(rule.direction); text.hide(range)
        case .skip: text.hide(range)
        case .event: event(rule, range, g)
        case .offsetDay: add(day(dates.today.adding(.day, rule.value ?? 0), .relative), range, definite: true)
        case .dayRange: dayRange(range, first: g[0], last: g[1], month: g[2], year: g[3])
        case .monthDayRange: dayRange(range, first: g[1], last: g[2], month: g[0], year: g[3])
        case .range: span(range, from: g[0], to: g[1])
        case .isoDate: full(range, y: Int(g[0]), m: Int(g[1]), d: Int(g[2]))
        case .monthDayYear: full(range, y: Int(g[2]), m: words.month(g[0]), d: leading(g[1]))
        case .dayMonthYear: full(range, y: Int(g[2]), m: words.month(g[1]), d: leading(g[0]))
        case .numericDate: numeric(range, first: g[0], second: g[1], year: g.count > 2 ? g[2] : "")
        case .monthRelYear:
            guard let m = words.month(g[0]) else { return }
            add(span(DateMath.month(dates.today.y + (rule.value ?? 0), m), .relative), range)
        case .monthPart:
            guard let p = words.parts[g[0]], let m = words.month(g[1]) else { return }
            if let y = Int(g[2]) {
                add(span(DateMath.monthPart(y, m, p), .absolute, soft: true), range)
            } else {
                choose(either(side(range)) { nearPart(m, p, $0) }, .absolute, soft: true, range)
            }
        case .relPart:
            guard let p = words.parts[g[0]], let unit = words.unit(g[1]), let v = rule.value else { return }
            let t = dates.today
            if unit == .month {
                let at = t.adding(.month, v)
                add(span(DateMath.monthPart(at.y, at.m, p), .relative, soft: true), range, definite: true)
            } else {
                add(span(yearPart(t.y + v, p), .relative, soft: true), range, definite: true)
            }
        case .monthYear:
            guard let m = words.month(g[0]), let y = Int(g[1]) else { return }
            add(span(DateMath.month(y, m), .absolute), range, softens: true)
        case .seasonAgo:
            guard let n = words.number(g[0]), let first = words.seasons[g[1]] else { return }
            let counted = dates.endedSeasonYear(first) - (n - 1), calendar = dates.today.y - n
            guard counted == calendar else { return unclear(range) }
            add(span(dates.season(first, in: counted), EnglishRuleName.relative.seasonal, soft: true), range)
        case .seasonBeforeLast:
            guard let first = words.seasons[g[0]] else { return }
            add(span(dates.season(first, in: dates.endedSeasonYear(first) - 1), EnglishRuleName.relative.seasonal, soft: true), range)
        case .seasonRelYear:
            guard let first = words.seasons[g[0]] else { return }
            add(span(dates.season(first, in: dates.today.y + (rule.value ?? 0)), EnglishRuleName.relative.seasonal, soft: true), range)
        case .seasonRel:
            guard let first = words.seasons[g[0]] else { return }
            relativeSeason(range, first: first, way: rule.value ?? 0)
        case .seasonYear:
            guard let first = words.seasons[g[0]], let y = Int(g[1]) else { return }
            add(span(dates.season(first, in: y), EnglishRuleName.absolute.seasonal, soft: true), range)
        case .seasonBare:
            guard let first = words.seasons[g[0]] else { return }
            choose(either(side(range)) { dates.nearSeason(first, $0) }, EnglishRuleName.absolute.seasonal, soft: true, range)
        case .yearPart:
            guard let p = words.parts[g[0]], let y = Int(g[1]) else { return }
            add(span(yearPart(y, p), .absolute, soft: true), range)
        case .decade: decade(range, part: g[0], start: Int(g[1]))
        case .decadeShort:
            guard let n = Int(g[1]) else { return }
            let y = dates.today.y
            if side(range) == .future { (y - 9...y + 40).contains(2000 + n) ? decade(range, part: g[0], start: 2000 + n) : unclear(range) }
            else if 2000 + n + 9 < y { decade(range, part: g[0], start: 2000 + n) }
            else if 2000 + n > y { decade(range, part: g[0], start: 1900 + n) }
            else { unclear(range) }
        case .ageBand: ageBand(range, part: g[0], band: g[1])
        case .ageWas: age(range, g[0])
        case .ageAt:
            guard !plain.has(words.otherPerson), plain.has(words.firstPerson) || plain.has(words.subjectless) else { return }
            age(range, g[0])
        case .ageBare:
            guard plain.has(words.firstPerson), !plain.has(words.otherPerson), !plain.has(words.notAge, in: 0..<range.lowerBound), let n = Int(g[0]), (13...99).contains(n) else { return }
            age(range, g[0])
        case .school:
            let name = rule.rule ?? EnglishRuleName.vague.rawValue
            add(.ask(context.birth == nil ? .needsBirth : .unbounded, key: nil, rule: context.birth == nil ? name : EnglishRuleName.vague.rawValue), range)
        case .childhood:
            add(.ask(context.birth == nil ? .needsBirth : .unbounded, key: nil, rule: (context.birth == nil ? EnglishRuleName.era : EnglishRuleName.vague).rawValue), range)
        case .agoUnits: counted(range, g[0], g[1], back: true)
        case .fromNow: counted(range, g[0], g[1], back: false)
        case .inUnits: ahead(range, g[0], g[1])
        case .weekday: weekday(range, g[0], way: rule.value ?? 0)
        case .weekend: weekend(range, way: rule.value ?? 0)
        case .calendarUnit:
            guard let unit = words.unit(g[0]), let v = rule.value else { return }
            let t = dates.today
            let anchor = unit == .week ? t.adding(.day, 7 * v) : unit == .month ? t.adding(.month, v) : t.adding(.year, v)
            add(span(DateMath.whole(anchor, unit), .relative), range, definite: true)
        case .monthRel:
            guard let m = words.month(g[0]) else { return }
            let t = dates.today, way = rule.value ?? 0
            let y = way < 0 ? (m < t.m ? t.y : t.y - 1) : way > 0 ? (m > t.m ? t.y : t.y + 1) : t.y
            guard way != 0 || !(direction == .past && m > t.m) && !(direction == .future && m < t.m) else { return unclear(range) }
            add(span(DateMath.month(y, m), .relative), range)
        case .monthBare:
            guard let m = words.month(g[0]) else { return }
            if plain.string(range).range(of: words.sinceWord, options: .regularExpression) != nil {
                add(span(dates.monthSpan(m, .past), .absolute), range)
            } else {
                choose(either(side(range)) { dates.monthSpan(m, $0) }, .absolute, range)
            }
        case .year:
            guard let y = Int(g[0]) else { return }
            add(span(DateMath.year(y), .absolute), range, softens: true)
        }
    }

    // ── 셈의 조각

    private func day(_ d: CivilDay, _ rule: EnglishRuleName) -> EnglishFind.Value { .span(d, d, rule: rule.rawValue, soft: false) }
    private func span(_ s: (CivilDay, CivilDay), _ rule: EnglishRuleName, soft: Bool = false) -> EnglishFind.Value { .span(s.0, s.1, rule: rule.rawValue, soft: soft) }
    private func span(_ s: (CivilDay, CivilDay), _ rule: String, soft: Bool = false) -> EnglishFind.Value { .span(s.0, s.1, rule: rule, soft: soft) }

    private mutating func unclear(_ range: Range<Int>) { add(.ask(.conflict, key: nil, rule: EnglishRuleName.conflict.rawValue), range) }

    /// 쪽이 서면 그 쪽 하나 · 모르면 두 쪽(같으면 하나).
    private func either(_ side: SpokenReading.Direction?, _ make: (SpokenReading.Direction) -> (CivilDay, CivilDay)) -> [(CivilDay, CivilDay)] {
        if let side { return [make(side)] }
        let past = make(.past), ahead = make(.future)
        return past == ahead ? [past] : [past, ahead]
    }

    private mutating func choose(_ spans: [(CivilDay, CivilDay)], _ rule: EnglishRuleName, soft: Bool = false, _ range: Range<Int>) {
        choose(spans, rule.rawValue, soft: soft, range)
    }
    private mutating func choose(_ spans: [(CivilDay, CivilDay)], _ rule: String, soft: Bool = false, _ range: Range<Int>, definite: Bool = false) {
        if spans.count == 1 { add(span(spans[0], rule, soft: soft), range, definite: definite) }
        else if spans.isEmpty { unclear(range) }
        else { add(.choice(spans, rule: rule), range, definite: definite) }
    }

    private func leading(_ s: String) -> Int? { Int(s.prefix { $0.isNumber }) }

    /// 해의 초 · 중순 · 말(1–3월 · 5–8월 · 10–12월).
    private func yearPart(_ y: Int, _ part: Int) -> (CivilDay, CivilDay) {
        part == 0 ? (CivilDay(y, 1, 1), CivilDay(y, 3, 31)) : part == 1 ? (CivilDay(y, 5, 1), CivilDay(y, 8, 31)) : (CivilDay(y, 10, 1), CivilDay(y, 12, 31))
    }

    // ── 날 · 달 · 날짜

    /// 달 · 날(해는 있으면) — 없는 날(2월 30일)은 묻는다.
    private mutating func full(_ range: Range<Int>, y: Int?, m: Int?, d: Int?) {
        guard let m, let d else { return }
        if let y {
            guard let x = dates.valid(y, m, d) else { return unclear(range) }
            return add(day(x, .absolute), range)
        }
        let found = days(m, d, side(range))
        // 「this May 15」 는 올해를 말한다 — 올해가 아닌 쪽만 서면 모른다
        if plain.has(words.thisBefore, in: 0..<range.lowerBound), found.contains(where: { $0.0.y != dates.today.y }) { return unclear(range) }
        choose(found, .absolute, range)
    }

    /// 방향 쪽의 가장 가까운 그 달의 토막 — 지난 일이면 이미 시작했고 앞일이면 아직 끝나지 않았다.
    private func nearPart(_ m: Int, _ part: Int, _ direction: SpokenReading.Direction) -> (CivilDay, CivilDay) {
        let t = dates.today, spans = (-1...1).map { DateMath.monthPart(t.y + $0, m, part) }
        return direction == .past ? spans.last { $0.0 <= t }! : spans.first { $0.1 >= t }!
    }

    /// 두 자리 해 — 지난 일이면 올해를 넘지 않는 가장 가까운 해 · 앞일이면 올해부터 가장 가까운 해(마흔 해 너머면 nil) · 모르는데 올해를 넘으면 nil.
    private func fullYear(_ short: Int, _ side: SpokenReading.Direction?) -> Int? {
        let base = dates.today.y, here = base / 100 * 100 + short
        switch side {
        case .past: return here > base ? here - 100 : here
        case .future:
            let ahead = here < base ? here + 100 : here
            return ahead - base <= 40 ? ahead : nil
        case nil: return here > base ? nil : here
        }
    }

    /// 해 없는 달과 날 — 방향 쪽의 날 · 방향을 모르면 두 쪽.
    private func days(_ m: Int, _ d: Int, _ side: SpokenReading.Direction?) -> [(CivilDay, CivilDay)] {
        var out: [(CivilDay, CivilDay)] = []
        for way in side.map({ [$0] }) ?? [.past, .future] {
            if let x = dates.monthDay(m, d, way), !out.contains(where: { $0.0 == x }) { out.append((x, x)) }
        }
        return out
    }

    /// 「3/5」 — 둘 다 12 이하이고 다르면 두 읽기 · 하나가 12 를 넘으면 그것이 날이다.
    private mutating func numeric(_ range: Range<Int>, first: String, second: String, year: String) {
        guard let a = Int(first), let b = Int(second) else { return }
        var y = Int(year)
        if let short = y, year.count == 2 {
            guard let whole = fullYear(short, side(range)) else { return unclear(range) }
            y = whole
        }
        if a > 12, b <= 12 { return full(range, y: y, m: b, d: a) }
        if b > 12, a <= 12 { return full(range, y: y, m: a, d: b) }
        guard a <= 12, b <= 12 else { return }
        if a == b { return full(range, y: y, m: a, d: a) }
        var spans: [(CivilDay, CivilDay)] = []
        for (m, d) in [(a, b), (b, a)] {
            if let y { if let x = dates.valid(y, m, d) { spans.append((x, x)) } }
            else { spans += days(m, d, side(range)) }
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
        guard var a = piece(from) else { return }
        if let b = piece(to) {
            // 「May-2019」 · 「2018 to May」 — 달만인 쪽과 해만인 쪽은 두 끝으로 보지 않는다
            let bare = { (p: Piece) in p.d == nil && (p.m == nil) != (p.y == nil) }
            if bare(a), bare(b), (a.m == nil) != (b.m == nil) { return }
            return interval(range, a, b)
        }
        guard to.first(where: \.isNumber) == nil else { return }
        // 「지금까지」 — A 부터 오늘까지
        if a.y == nil {
            guard let m = a.m else { return }
            a.y = dates.monthSpan(m, .past).0.y
        }
        guard let start = unit(a), start.0 <= dates.today else { return unclear(range) }
        add(span((start.0, dates.today), .absolute), range, head: start, open: true)
    }

    /// A 의 처음 … B 의 끝 — 빠진 해는 서로에게서 잇고, 둘 다 없으면 방향 쪽의 B.
    private mutating func interval(_ range: Range<Int>, _ a: Piece, _ b: Piece) {
        var a = a, b = b
        let yearless = b.y == nil ? (month: b.m, day: b.d) : nil
        // 첫 날의 자리 · 끝 날의 자리 — 달만 말한 끝은 그 달의 마지막 날까지다
        let order = { (p: Piece) in (p.m ?? 1) * 100 + (p.d ?? 1) }
        let reach = { (p: Piece) in (p.m ?? 12) * 100 + (p.d ?? 31) }
        if a.y == nil, let y = b.y { a.y = order(a) > reach(b) ? y - 1 : y }
        else if b.y == nil, let y = a.y { b.y = reach(b) < order(a) ? y + 1 : y }
        else if a.y == nil, b.y == nil {
            guard let m = b.m, let way = side(range) else { return unclear(range) }
            let y = b.d.flatMap { dates.monthDay(m, $0, way)?.y } ?? dates.monthSpan(m, way).0.y
            b.y = y
            a.y = order(a) > order(b) ? y - 1 : y
        }
        guard let first = unit(a), let last = unit(b), first.0 <= last.1 else { return unclear(range) }
        add(span((first.0, last.1), .absolute), range, head: first, tail: last, yearless: yearless)
    }

    // ── 센 때

    private mutating func counted(_ range: Range<Int>, _ number: String, _ unitWord: String, back: Bool) {
        guard let n = words.number(number), let unit = words.unit(unitWord), n <= 2000 else { return }
        let k = back ? -n : n, t = dates.today
        let at = unit == .day ? t.adding(.day, k) : unit == .week ? t.adding(.day, 7 * k) : unit == .month ? t.adding(.month, k) : t.adding(.year, k)
        let whole = DateMath.whole(at, unit == .week ? .day : unit)
        add(span(whole, .relative), range, definite: true, softens: true)
    }

    /// 「in N units」 — 앞일이면 그때 · 지난 일이면 길이다(때가 아니다) · 모르면 문장 첫머리일 때만 앞일.
    private mutating func ahead(_ range: Range<Int>, _ number: String, _ unitWord: String) {
        let past = plain.has(words.past), future = plain.has(words.future)
        if past, !future, direction != .future {
            // 앞일을 품은 말이 곁에 있으면 길이인지 때인지 모른다
            return plain.has(words.prospective) ? unclear(range) : text.hide(range)
        }
        guard !past || direction == .future else { return unclear(range) }
        guard direction == .future || future || range.lowerBound == 0 else { return unclear(range) }
        counted(range, number, unitWord, back: false)
    }

    // ── 요일 · 주말 — 두 읽기가 다르면 고르지 않는다

    private mutating func weekday(_ range: Range<Int>, _ name: String, way: Int) {
        guard let number = words.weekdays[name] else { return }
        let target = (number + 5) % 7, t = dates.today, week = t.weekStart
        let one = { (d: CivilDay) in (d, d) }
        let rule = EnglishRuleName.relative.rawValue
        switch way {
        case -1:
            let near = dates.weekdayBefore(target), lastWeek = week.adding(.day, target - 7)
            choose(near == lastWeek ? [one(near)] : [one(near), one(lastWeek)], rule, range, definite: true)
        case -2: choose([one(dates.weekdayBefore(target))], rule, range, definite: true)
        case 2: choose([one(dates.weekdayAfter(target))], rule, range, definite: true)
        case 1:
            let near = dates.weekdayAfter(target), nextWeek = week.adding(.day, 7 + target)
            choose(near == nextWeek ? [one(near)] : [one(near), one(nextWeek)], rule, range, definite: true)
        case 3: bareWeekday(range, target: target)
        default:
            let here = week.adding(.day, target)
            guard !(direction == .past && here > t), !(direction == .future && here < t) else { return unclear(range) }
            choose([one(here)], rule, range, definite: true)
        }
    }

    /// 앞말 없는 요일 — 그 마디의 시제가 분명할 때만 가장 가까운 그 쪽의 요일 · 오늘이 그 요일이거나 다른 날을 끼우는 말이 있으면 묻는다.
    private mutating func bareWeekday(_ range: Range<Int>, target: Int) {
        guard dates.today.weekday != target, !plain.has(words.weekdayGuard) else { return unclear(range) }
        let around = clause(around: range, breaks: words.weekdayBreak)
        let past = told.has(words.past, in: around), future = told.has(words.future, in: around)
        let way: SpokenReading.Direction? = past != future ? (past ? .past : .future) : !past && callerFuture && !told.has(words.past) ? .future : nil
        guard let way else { return unclear(range) }
        let day = way == .past ? dates.weekdayBefore(target) : dates.weekdayAfter(target)
        add(span((day, day), EnglishRuleName.relative.rawValue), range, definite: true)
    }

    private mutating func weekend(_ range: Range<Int>, way: Int) {
        let t = dates.today, saturday = t.weekStart.adding(.day, 5)
        let days = { (k: Int) -> (CivilDay, CivilDay) in (saturday.adding(.day, 7 * k), saturday.adding(.day, 7 * k + 1)) }
        let rule = EnglishRuleName.relative.rawValue
        switch way {
        case -1: choose([days(-1)], rule, range, definite: true)
        case 0:
            guard !(direction == .past && t < saturday) else { return unclear(range) }
            choose([days(0)], rule, range, definite: true)
        default: choose(t >= saturday ? [days(1)] : [days(0), days(1)], rule, range, definite: true)
        }
    }

    private mutating func relativeSeason(_ range: Range<Int>, first: Int, way: Int) {
        let t = dates.today
        let found: (CivilDay, CivilDay)
        if way < 0 { found = dates.season(first, in: dates.endedSeasonYear(first)) }
        else if way > 0 { found = dates.season(first, in: dates.comingSeasonYear(first)) }
        else if first == 12, t.m <= 2 { found = dates.season(first, in: t.y - 1) }
        else {
            var year = t.y
            let this = dates.season(first, in: year)
            if this.0 > t, direction != .future {
                guard first == 12, direction == .past else { return unclear(range) }
                year -= 1
            } else if this.1 < t, direction == .future { return unclear(range) }
            found = dates.season(first, in: year)
        }
        add(span(found, EnglishRuleName.relative.seasonal, soft: true), range)
    }

    // ── 연대 · 나이

    private mutating func decade(_ range: Range<Int>, part: String, start: Int?) {
        guard let start, !plain.has(words.notDecade) else { return }
        let p = words.parts[part]
        let from = CivilDay(start + (p == 1 ? 4 : p == 2 ? 7 : 0), 1, 1)
        let to = CivilDay(start + (p == 0 ? 3 : p == 1 ? 6 : 9), 12, 31)
        add(span((from, to), .absolute, soft: true), range)
    }

    private mutating func ageBand(_ range: Range<Int>, part: String, band: String) {
        guard let base = words.bands[band.replacingOccurrences(of: "'", with: "")] else { return }
        let teens = base == 13
        let p = words.parts[part]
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

    private mutating func event(_ rule: EnglishWords.Rule, _ range: Range<Int>, _ g: [String]) {
        guard let relation = rule.relation, let said = g.last, !said.isEmpty else { return }
        guard let found = words.events.first(where: { said.range(of: $0.shape, options: .regularExpression) != nil }) else { return }
        // 「the wedding」 · 「the move」 는 남의 것일 수 있다 — 남의 것을 말한 글이면 읽지 않는다
        if said.range(of: words.firstPerson, options: .regularExpression) == nil, plain.has(words.othersEvent) { blocked = true; return text.hide(range) }
        var anchors = context.anchors.filter { $0.key == found.key }.sorted { $0.start < $1.start }
        let needsFirst = anchors.count > 1
        if needsFirst, said.range(of: words.firstChild, options: .regularExpression) != nil { anchors = [anchors[0]] }
        guard let anchor = anchors.first else { return add(.ask(.needsAnchor, key: found.key, rule: EnglishRuleName.lifeEvent.rawValue), range) }
        guard anchors.count == 1 else { return add(.ask(.conflict, key: found.key, rule: EnglishRuleName.conflict.rawValue), range) }
        let e = dates.civil(anchor.start)
        var out: (CivilDay, CivilDay)
        switch relation {
        case .unitsAfter, .unitsBefore:
            guard g.count == 3, let n = words.number(g[0]), let unit = words.unit(g[1]), n <= 2000 else { return }
            let k = relation == .unitsAfter ? n : -n
            let at = unit == .day ? e.adding(.day, k) : unit == .week ? e.adding(.day, 7 * k) : unit == .month ? e.adding(.month, k) : e.adding(.year, k)
            out = DateMath.whole(at, unit == .week ? .day : unit)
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
