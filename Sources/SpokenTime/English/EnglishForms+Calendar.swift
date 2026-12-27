import Foundation
import SpokenBase

// 달 · 해 · 계절의 셈.

extension EnglishParse {
    /// 달 · 해.
    mutating func readMonthOrYear(_ rule: EnglishWords.Rule, _ range: Range<Int>, _ g: [String]) {
        switch rule.kind {
        case .monthRelYear:
            guard let m = words.month(g[0]) else { return }
            let said = DateMath.month(dates.today.y + (rule.value ?? 0), m)
            guard (rule.value ?? 0) != 0 || !contradicts(said) else { return unclear(range) }
            add(span(said, .relative), range)
        case .monthPart:
            guard let p = words.values.parts[g[0]], let m = words.month(g[1]) else { return }
            if let y = Int(g[2]) {
                add(span(DateMath.monthPart(y, m, p), .absolute, soft: true), range)
            } else {
                choose(nearest { DateMath.monthPart($0, m, p) }, .absolute, soft: true, range)
            }
        case .monthYear:
            guard let m = words.month(g[0]), let y = Int(g[1]) else { return }
            add(span(DateMath.month(y, m), .absolute), range, softens: true)
        case .monthRel:
            guard let m = words.month(g[0]) else { return }
            let t = dates.today, way = rule.value ?? 0
            let y = way < 0 ? (m < t.m ? t.y : t.y - 1) : way > 0 ? (m > t.m ? t.y : t.y + 1) : t.y
            guard way != 0 || !(direction == .past && m > t.m) && !(direction == .future && m < t.m) else { return unclear(range) }
            add(span(DateMath.month(y, m), .relative), range)
        case .monthBare:
            guard let m = words.month(g[0]) else { return }
            if plain.string(range).range(of: words.frame.sinceWord, options: .regularExpression) != nil {
                guard let last = dates.latest({ DateMath.month($0, m) }) else { return }
                add(span(last, .absolute), range)
            } else {
                choose(nearest { DateMath.month($0, m) }, .absolute, range)
            }
        case .year:
            guard let y = Int(g[0]) else { return }
            add(span(DateMath.year(y), .absolute), range, softens: true)
        case .yearPart:
            guard let p = words.values.parts[g[0]], let y = Int(g[1]) else { return }
            add(span(yearPart(y, p), .absolute, soft: true), range)
        default: break
        }
    }

    /// 오늘에서 센 달 · 해의 토막.
    mutating func readFromToday(_ rule: EnglishWords.Rule, _ range: Range<Int>, _ g: [String]) {
        switch rule.kind {
        case .relPart:
            guard let p = words.values.parts[g[0]], let unit = words.unit(g[1]), let v = rule.value else { return }
            let t = dates.today
            if unit == .month {
                let at = t.adding(.month, v)
                add(span(DateMath.monthPart(at.y, at.m, p), .relative, soft: true), range, definite: true)
            } else {
                add(span(yearPart(t.y + v, p), .relative, soft: true), range, definite: true)
            }
        case .calendarUnit:
            guard let unit = words.unit(g[0]), let v = rule.value else { return }
            let t = dates.today
            add(span(DateMath.whole(moved(t, unit, v), unit), .relative), range, definite: true)
        default: break
        }
    }

    /// 계절.
    mutating func readSeason(_ rule: EnglishWords.Rule, _ range: Range<Int>, _ g: [String]) {
        switch rule.kind {
        case .seasonAgo:
            guard let n = words.number(g[0]), let first = words.values.seasons[g[1]] else { return }
            let counted = dates.endedSeasonYear(first) - (n - 1), calendar = dates.today.y - n
            guard counted == calendar else { return unclear(range) }
            add(span(dates.season(first, in: counted), EnglishRuleName.relative.seasonal, soft: true), range)
        case .seasonBeforeLast:
            guard let first = words.values.seasons[g[0]] else { return }
            add(span(dates.season(first, in: dates.endedSeasonYear(first) - 1), EnglishRuleName.relative.seasonal, soft: true), range)
        case .seasonRelYear:
            guard let first = words.values.seasons[g[0]] else { return }
            add(span(dates.season(first, in: dates.today.y + (rule.value ?? 0)), EnglishRuleName.relative.seasonal, soft: true), range)
        case .seasonRel:
            guard let first = words.values.seasons[g[0]] else { return }
            relativeSeason(range, first: first, way: rule.value ?? 0)
        case .seasonYear:
            guard let first = words.values.seasons[g[0]], let y = Int(g[1]) else { return }
            add(span(dates.season(first, in: y), EnglishRuleName.absolute.seasonal, soft: true), range)
        case .seasonBare:
            guard let first = words.values.seasons[g[0]] else { return }
            choose(nearest { dates.season(first, in: $0) }, EnglishRuleName.absolute.seasonal, soft: true, range)
        default: break
        }
    }

    /// 해의 초 · 중순 · 말(1–3월 · 5–8월 · 10–12월).
    private func yearPart(_ y: Int, _ part: Int) -> (CivilDay, CivilDay) {
        part == 0 ? (CivilDay(y, 1, 1), CivilDay(y, 3, 31)) : part == 1 ? (CivilDay(y, 5, 1), CivilDay(y, 8, 31)) : (CivilDay(y, 10, 1), CivilDay(y, 12, 31))
    }

    private mutating func relativeSeason(_ range: Range<Int>, first: Int, way: Int) {
        let t = dates.today
        let found: (CivilDay, CivilDay)
        if way < 0 { found = dates.season(first, in: dates.endedSeasonYear(first)) }
        else if way > 0 { found = dates.season(first, in: dates.comingSeasonYear(first)) }
        else if first == 12, t.m <= 2 { found = dates.season(first, in: t.y - 1) }
        else {
            let this = dates.season(first, in: t.y)
            if this.0 > t, direction != .future { return unclear(range) }
            if this.1 < t, direction == .future { return unclear(range) }
            found = this
        }
        add(span(found, EnglishRuleName.relative.seasonal, soft: true), range)
    }
}
