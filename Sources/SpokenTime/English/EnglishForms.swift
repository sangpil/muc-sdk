import Foundation
import SpokenBase

// 꼴마다의 셈 — 맞은 토막의 묶음을 날의 구간으로. 정할 수 없으면 묻는 토막을 남기고, 꼴이 아니면 가리지 않는다(남은 글자가 `leftovers` 에 걸린다).
//   갈래의 셈은 `EnglishForms+…` — 날짜와 구간 · 달 · 해 · 계절 · 센 때와 요일 · 생애.

/// 규칙의 이름(`Span.rule` · `Ask.rule` 과 같은 낱말) — 열린 낱말이라 이 열거 밖의 이름은 자원에서 온다.
enum EnglishRuleName: String {
    case absolute, relative, season, age, ageBand, lifeEvent, era, none, vague, conflict
    /// 계절로 좁힌 이름.
    var seasonal: String { "\(rawValue)+\(EnglishRuleName.season.rawValue)" }
}

extension EnglishParse {
    mutating func read(_ rule: EnglishWords.Rule, _ range: Range<Int>, _ g: [String]) {
        guard !range.isEmpty, range.allSatisfy({ text.work[$0] != EnglishText.blank }) else { return }
        switch rule.kind {
        case .poison, .comparison, .recurring, .recurringOther, .vague, .skip: mark(rule, range)
        case .offsetDay, .dayRange, .monthDayRange, .range, .isoDate, .monthDayYear, .dayMonthYear, .numericDate: readDate(rule, range, g)
        case .monthRelYear, .monthPart, .monthYear, .monthRel, .monthBare, .year, .yearPart: readMonthOrYear(rule, range, g)
        case .relPart, .calendarUnit: readFromToday(rule, range, g)
        case .seasonAgo, .seasonBeforeLast, .seasonRelYear, .seasonRel, .seasonYear, .seasonBare: readSeason(rule, range, g)
        case .agoUnits, .fromNow, .inUnits, .weekday, .weekend: readCounted(rule, range, g)
        case .decade, .decadeShort, .ageBand, .ageWas, .ageAt, .ageBare, .school, .childhood: readLife(rule, range, g)
        case .event: event(rule, range, g)
        }
    }

    /// 때가 아닌 것 · 읽지 않는 것 — 표시를 남기고 가린다.
    private mutating func mark(_ rule: EnglishWords.Rule, _ range: Range<Int>) {
        var hidden = range
        switch rule.kind {
        case .poison: blocked = true
        case .comparison:
            hidden = range.lowerBound..<max(range.upperBound, clauseEnd(after: range.upperBound))
            compared.append(hidden)
            if !plain.matches(words.frame.comparedDate, in: hidden).isEmpty { blocked = true }
        case .recurring: recurring = true
        case .recurringOther: otherHabit = true
        case .vague: vagues.append(rule.direction)
        default: break
        }
        text.hide(hidden)
    }

    // ── 셈의 조각

    func day(_ d: CivilDay, _ rule: EnglishRuleName) -> EnglishFind.Value { .span(d, d, rule: rule.rawValue, soft: false) }
    func span(_ s: (CivilDay, CivilDay), _ rule: EnglishRuleName, soft: Bool = false) -> EnglishFind.Value { .span(s.0, s.1, rule: rule.rawValue, soft: soft) }
    func span(_ s: (CivilDay, CivilDay), _ rule: String, soft: Bool = false) -> EnglishFind.Value { .span(s.0, s.1, rule: rule, soft: soft) }

    /// 그 날에서 단위만큼 옮긴 날.
    func moved(_ d: CivilDay, _ unit: DistanceUnit, _ n: Int) -> CivilDay {
        unit == .day ? d.adding(.day, n) : unit == .week ? d.adding(.day, 7 * n) : unit == .month ? d.adding(.month, n) : d.adding(.year, n)
    }

    mutating func unclear(_ range: Range<Int>) { add(.ask(.conflict, key: nil, rule: EnglishRuleName.conflict.rawValue), range) }

    /// 해 없는 때의 후보 — 오늘 앞에 끝난 가장 가까운 것 · 오늘을 품은 것 · 오늘 뒤에 시작하는 가장 가까운 것(이 차례).
    /// 부르는 쪽이 앞일이라고 하면 앞의 것(과 오늘을 품은 것)만, 벌어진 일이라고 하면 이미 시작한 마지막 것 하나만 남는다.
    func nearest(_ make: (Int) -> (CivilDay, CivilDay)?) -> [(CivilDay, CivilDay)] {
        let t = dates.today, all = (t.y - 9...t.y + 9).compactMap(make)
        let before = all.last { $0.1 < t }, here = all.first { $0.0 <= t && $0.1 >= t }, after = all.first { $0.0 > t }
        return (callerPast ? [here ?? before] : callerFuture ? [here, after] : [before, here, after]).compactMap { $0 }
    }

    /// 말이 해를 정한 때(「this May」)가 문장의 시제와 어긋난다 — 시제는 답을 물음으로 바꾸기만 한다.
    func contradicts(_ s: (CivilDay, CivilDay)) -> Bool {
        direction == .past && s.0 > dates.today || direction == .future && s.1 < dates.today
    }

    mutating func choose(_ spans: [(CivilDay, CivilDay)], _ rule: EnglishRuleName, soft: Bool = false, _ range: Range<Int>) {
        choose(spans, rule.rawValue, soft: soft, range)
    }
    mutating func choose(_ spans: [(CivilDay, CivilDay)], _ rule: String, soft: Bool = false, _ range: Range<Int>, definite: Bool = false) {
        if spans.count == 1 { add(span(spans[0], rule, soft: soft), range, definite: definite) }
        else if spans.isEmpty { unclear(range) }
        else { add(.choice(spans, rule: rule), range, definite: definite) }
    }

    func leading(_ s: String) -> Int? { Int(s.prefix { $0.isNumber }) }
}
