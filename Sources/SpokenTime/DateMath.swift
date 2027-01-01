import Foundation

// 날짜 셈 — 어느 언어의 읽기든 함께 쓴다(낱말을 모른다): 날(연 · 월 · 일) · 단위의 구간 · 구간의 저장 꼴 · 기준 시간대의 정오 · 지금에서 간 날. 주는 월요일에 시작한다.

/// 날(연 · 월 · 일) — 셈은 시간대 없는 그레고리력 날로 한다(정오 앵커라 시간대가 날을 바꾸지 않는다).
struct CivilDay: Comparable, Hashable, Sendable {
    var y: Int, m: Int, d: Int
    init(_ y: Int, _ m: Int, _ d: Int) { self.y = y; self.m = m; self.d = d }
    static let utc: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(secondsFromGMT: 0)!; return c }()
    private var utcNoon: Date { CivilDay.utc.date(from: DateComponents(year: y, month: m, day: d, hour: 12))! }
    private init(utc date: Date) { let c = CivilDay.utc.dateComponents([.year, .month, .day], from: date); self.init(c.year!, c.month!, c.day!) }
    static func < (a: CivilDay, b: CivilDay) -> Bool { (a.y, a.m, a.d) < (b.y, b.m, b.d) }
    func adding(_ c: Calendar.Component, _ n: Int) -> CivilDay { CivilDay(utc: CivilDay.utc.date(byAdding: c, value: n, to: utcNoon)!) }
    /// 요일(월요일이 0) · 그 주의 월요일.
    var weekday: Int { (CivilDay.utc.component(.weekday, from: utcNoon) + 5) % 7 }
    var weekStart: CivilDay { adding(.day, -weekday) }
    func days(since a: CivilDay) -> Int { CivilDay.utc.dateComponents([.day], from: a.utcNoon, to: utcNoon).day! }
    static func last(_ y: Int, _ m: Int) -> CivilDay { CivilDay(y, m, utc.range(of: .day, in: .month, for: CivilDay(y, m, 1).utcNoon)!.count) }
    /// 그 해의 그 달 그 날 — 평년의 2월 29일은 없다(nil) · 어느 해에도 없는 날(「4월 31일」)은 달력이 굴린 날이다.
    static func said(_ y: Int, _ m: Int, _ d: Int) -> CivilDay? { m == 2 && d == 29 && last(y, 2).d == 28 ? nil : CivilDay(y, m, d).adding(.day, 0) }
}

/// 거리의 단위 — 가는 것이 정밀도를 정한다.
enum DistanceUnit: Int, Comparable, Sendable {
    case day, week, month, year
    static func < (a: DistanceUnit, b: DistanceUnit) -> Bool { a.rawValue < b.rawValue }

    /// 이 단위 하나에 드는 가는 단위의 수 — 합의 나머지는 이에 못 미친다.
    func holds(_ finer: DistanceUnit) -> Int {
        switch (self, finer) {
        case (.year, .month): 12
        case (.year, .week): 53
        case (.year, .day): 365
        case (.month, .week): 5
        case (.month, .day): 31
        case (.week, .day): 7
        default: 0
        }
    }
}

enum DateMath {
    /// `x` 가 든 단위 하나의 첫 날 · 끝 날(날 · 월요일부터의 주 · 달 · 해).
    static func whole(_ x: CivilDay, _ unit: DistanceUnit) -> (CivilDay, CivilDay) {
        switch unit {
        case .day: (x, x)
        case .week: (x.weekStart, x.weekStart.adding(.day, 6))
        case .month: month(x.y, x.m)
        case .year: year(x.y)
        }
    }
    static func year(_ y: Int) -> (CivilDay, CivilDay) { (CivilDay(y, 1, 1), CivilDay(y, 12, 31)) }
    static func month(_ y: Int, _ m: Int) -> (CivilDay, CivilDay) { (CivilDay(y, m, 1), CivilDay.last(y, m)) }
    /// 달의 초 · 중순 · 말(`part` 0 · 1 · 2) — 1–10 · 11–20 · 21–말일.
    static func monthPart(_ y: Int, _ m: Int, _ part: Int) -> (CivilDay, CivilDay) {
        let (first, last) = month(y, m)
        return part == 0 ? (first, CivilDay(y, m, 10)) : part == 1 ? (CivilDay(y, m, 11), CivilDay(y, m, 20)) : (CivilDay(y, m, 21), last)
    }
    /// `first` 에서 그 길이가 지난 마지막 날 — 달이 있으면 시작의 날에서 하루를 뺀 날을 그 달에 놓고(1일 시작이면 앞 달의 마지막 날 · 없는 날은 그 달의 마지막 날) · 날만이면 시작을 넣어 센다.
    static func lastDay(from first: CivilDay, months: Int, days: Int) -> CivilDay {
        guard months > 0 else { return first.adding(.day, days - 1) }
        let after = first.adding(.month, months)
        return first.d == 1 ? after.adding(.day, -1) : CivilDay(after.y, after.m, min(first.d - 1, CivilDay.last(after.y, after.m).d))
    }
    /// 구간 → 저장 값 — 앵커 = 구간 첫 날 · 정밀도 = 폭(하루 exact · 끝 < 첫 날 + 1달 month · 끝 < 첫 날 + 1해 year · 흐리면 둘 다 circa · 그 밖 period).
    static func store(_ f: CivilDay, _ t: CivilDay, soft: Bool) -> (CivilDay, SpokenReading.Precision) {
        if f == t { return (f, .exact) }
        if t < f.adding(.month, 1) { return (f, soft ? .circa : .month) }
        if t < f.adding(.year, 1) { return (f, soft ? .circa : .year) }
        return (f, .period)
    }
}

/// 기준 시간대의 정오를 그 날로 쓰는 읽기.
protocol ZoneAnchored {
    var zone: TimeZone { get }
    var cal: Calendar { get }
}

extension ZoneAnchored {
    func noon(_ y: Int, _ m: Int, _ d: Int) -> Date {
        cal.date(from: DateComponents(timeZone: zone, year: y, month: m, day: d, hour: 12))!
    }
    func noon(_ x: CivilDay) -> Date { noon(x.y, x.m, x.d) }
    func ymd(_ d: Date) -> (Int, Int, Int) {
        let c = cal.dateComponents([.year, .month, .day], from: d); return (c.year!, c.month!, c.day!)
    }
    func civil(_ date: Date) -> CivilDay { let c = ymd(date); return CivilDay(c.0, c.1, c.2) }

    /// 지금에서 `n`(달 · 날)만큼 간 날 — `back` 이면 거꾸로.
    func moved(_ n: (months: Int, days: Int), back: Bool, from now: Date) -> CivilDay {
        let k = back ? -1 : 1, (y, m, d) = ymd(now)
        return CivilDay(y, m, d).adding(.month, k * n.months).adding(.day, k * n.days)
    }

    /// 지금에서 센 날 `x` 의 때 — 첫 날 · 끝 날 · 정밀도. 해를 세었으면 그 해 · 달이면 그 달 · 날 · 주까지 세었으면 그 날.
    func bounds(_ x: CivilDay, _ unit: DistanceUnit) -> (first: Date, last: Date, precision: SpokenReading.Precision) {
        let (a, b) = DateMath.whole(x, unit == .week ? .day : unit)
        let precision: SpokenReading.Precision = switch unit {
        case .year: .year
        case .month: .month
        case .week, .day: .exact
        }
        return (noon(a), noon(b), precision)
    }

    /// 날 구간 → 읽은 구간 — 저장 값(`DateMath.store`)의 첫 날이 앵커 · 날은 기준 시간대의 정오.
    func span(_ from: CivilDay, _ to: CivilDay, rule: String, soft: Bool, phrase: String) -> SpokenReading.Span {
        let (a, precision) = DateMath.store(from, to, soft: soft)
        return SpokenReading.Span(from: noon(from), to: noon(to), anchor: noon(a), precision: precision, rule: rule, soft: soft, phrase: phrase)
    }
}
