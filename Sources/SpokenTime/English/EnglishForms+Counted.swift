import Foundation
import SpokenBase

// 센 때 · 요일 · 주말.

extension EnglishParse {
    /// 센 때 · 요일 · 주말.
    mutating func readCounted(_ rule: EnglishWords.Rule, _ range: Range<Int>, _ g: [String]) {
        switch rule.kind {
        case .agoUnits: counted(range, g[0], g[1], back: true)
        case .fromNow: counted(range, g[0], g[1], back: false)
        case .inUnits: ahead(range, g[0], g[1])
        case .weekday: weekday(range, g[0], way: rule.value ?? 0)
        case .weekend: weekend(range, way: rule.value ?? 0)
        default: break
        }
    }

    private mutating func counted(_ range: Range<Int>, _ number: String, _ unitWord: String, back: Bool) {
        guard let n = words.number(number), let unit = words.unit(unitWord), n <= 2000 else { return }
        let k = back ? -n : n, t = dates.today
        let whole = DateMath.whole(moved(t, unit, k), unit == .week ? .day : unit)
        add(span(whole, .relative), range, definite: true, softens: true)
    }

    /// 「in N units」 — 앞일이면 그때 · 지난 일이면 길이다(때가 아니다) · 모르면 문장 첫머리일 때만 앞일.
    private mutating func ahead(_ range: Range<Int>, _ number: String, _ unitWord: String) {
        let past = plain.has(words.tense.past), future = plain.has(words.tense.future)
        if past, !future {
            // 지난 말 곁의 것은 길이다 — 앞일을 품은 말이 함께면 길이인지 때인지 모른다
            return plain.has(words.tense.prospective) ? unclear(range) : text.hide(range)
        }
        guard !past else { return unclear(range) }
        guard direction == .future || future || range.lowerBound == 0 else { return unclear(range) }
        counted(range, number, unitWord, back: false)
    }

    // ── 요일 · 주말 — 두 읽기가 다르면 고르지 않는다

    private mutating func weekday(_ range: Range<Int>, _ name: String, way: Int) {
        guard let number = words.values.weekdays[name] else { return }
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
        case 3, 4, 5:
            // 앞말 없는 요일 — 지난 것 · 오늘 · 앞의 것을 함께 낸다. 문장 안의 요일(4 = 「starts + 요일」 · 5 = 그 밖)은 되풀이 · 끝 없는 때의 요일일 수 있으면 읽지 않고,
            // 앞일로 부르면 4 만 답한다 — 읽지 않은 요일은 남은 때 낱말로 묻는다. 벌어진 일이면 앞의 것은 뺀다
            guard way == 3 || !recurring && !otherHabit && vagues.isEmpty && (way == 4 || !callerFuture) else { return }
            let found = (callerFuture ? [] : [dates.weekdayBefore(target)]) + (t.weekday == target ? [t] : []) + (callerPast ? [] : [dates.weekdayAfter(target)])
            choose(found.map(one), rule, range, definite: true)
            finds[finds.count - 1].isInside = way > 3
        default:
            let here = week.adding(.day, target)
            guard !(direction == .past && here > t), !(direction == .future && here < t) else { return unclear(range) }
            choose([one(here)], rule, range, definite: true)
        }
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
}
