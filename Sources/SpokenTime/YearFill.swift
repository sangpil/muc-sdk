import Foundation

// 해를 말하지 않은 때(「12월에 · 5월 3일 · 봄에 · 어린이날에」)의 해 — 방향만 받은 부름(`Direction`)은 기준 해로 채우고 앞일일 때만 다음 것으로 넘긴다.
//   갈래를 받은 부름(`Telling`)은 그 갈래가 해를 정한다: 벌어진 일이면 이미 시작한 마지막 것 · 앞일이면 다가오는 것 · 모르면 기준 해의 것인데, 그것이 아직 오지 않았고 지난해의 것이 더 가까우면 둘을 묻는다.

/// 부르는 쪽이 글에 대해 넘긴 것 — 읽는 방향이거나 글의 갈래다.
enum TimeHint: Sendable {
    case direction(SpokenReading.Direction)
    case telling(SpokenReading.Telling)

    /// 두 자리 해와 때가 둘인 글을 읽는 방향.
    var direction: SpokenReading.Direction {
        switch self {
        case .direction(let way): way
        case .telling(let told): told == .ahead ? .future : .past
        }
    }
    var hasHappened: Bool { if case .telling(let told) = self { told == .happened } else { false } }
    /// 글의 갈래를 모른다고 했는가 — 이 SDK 가 모르는 갈래도 모르는 것이다.
    var isUnknown: Bool { if case .telling(let told) = self { told != .happened && told != .ahead } else { false } }

    var years: YearRule {
        switch self {
        case .direction(let way): YearRule(way: way == .future ? .coming : .this)
        case .telling(let told): YearRule(way: told == .happened ? .begun : told == .ahead ? .coming : .this, isTold: true)
        }
    }
}

/// 해 없이 말한 때의 해를 고르는 법.
enum YearFill: Sendable {
    /// 기준 해의 것.
    case this
    /// 다가오는 것 — 지금이 든 달 · 계절은 지금 것이다.
    case coming
    /// 이미 시작한 마지막 것.
    case begun
    /// 이미 시작한 마지막 것과 그 다음 것 가운데 첫 날이 오늘에 가까운 쪽 — 날의 수가 같으면 다음 것이다.
    case near
    /// 앞일로 말한 기간의 시작(「11월 1일부터 열흘 동안 운동할까」) — 이미 시작했을 수 있어, 올해의 것이 왔으면 가까운 쪽이고 아니면 올해의 것이다.
    case since

    /// 해마다 오는 때의 첫 날로 고른 해 — 그 날이 없는 해(평년의 2월 29일)는 건너뛴다. 오늘에 견줄 것이 없는 법이면 nil. `current` = 올해의 것이 시작한 해(1 · 2월의 겨울은 지난해다).
    func year(_ today: CivilDay, current: Int? = nil, first: (Int) -> CivilDay?) -> Int? {
        guard self != .this, self != .coming else { return nil }
        if self == .since, case let own = current ?? today.y, let from = first(own), from > today { return own }
        let begun = (today.y - 8...today.y).last { first($0).map { $0 <= today } ?? false }
        guard self != .begun, let past = begun, let from = first(past), let next = (past + 1...past + 8).first(where: { first($0) != nil }), let to = first(next) else { return begun }
        return to.days(since: today) <= today.days(since: from) ? next : past
    }
}

/// 글 하나의 해 고르기 — 부름이 정한 법과, 글의 때마다 따로 정한 것.
struct YearRule: Sendable {
    /// 때 하나의 해 고르기 — `isArranged` = 잡아 둔 일의 때라 지난 풀이말에 걸려도 앞날일 수 있다.
    struct Own: Sendable, Equatable {
        var way: YearFill
        var isArranged = false
    }
    var way: YearFill
    /// 글의 갈래를 받았는가 — 「이번 5월 · 이번 봄」도 해를 말하지 않은 때로 읽는다.
    var isTold = false
    /// 홀로 선 계절(「봄에 이사했다」)을 때로 읽는가 — 글에 다른 때가 없을 때만 켠다.
    var readsSeason = false
    /// 글의 때마다 정한 것 — 열쇠는 달과 날 · 달 · 계절의 낱말이다(`key`).
    var own: [String: Own] = [:]
    /// 해의 낱말로 바꿔 읽은 잡아 둔 일의 때(「연말 여행을 예약했어」의 연말 = 「올해 말」) — 빈칸을 뺀 글.
    var arranged: Set<String> = []
    /// 해의 낱말로 바꿔 읽은, 해를 말하지 않은 구간의 시작 — 「부터」 앞까지 읽은 글(「작년 말쯤」) → 말한 글(「연말쯤」).
    var filled: [String: String] = [:]
    /// 해를 고를 때 오늘 대신 설 날 — 구간의 시작을 말한 끝에서 거꾸로 셀 때만 둔다(`SpanReader.start`).
    var end: CivilDay?

    /// 해마다 오는 때의 첫 날로 고른 해 — 오늘에 견줄 것이 없는 법이면 nil.
    func year(_ own: Own, _ today: CivilDay, current: Int? = nil, first: (Int) -> CivilDay?) -> Int? { own.way.year(end ?? today, current: current, first: first) }

    /// 수식 없는 계절이 시작한 해 — 다가오는 것은 아직 끝나지 않은 가장 가까운 것이다(오늘이 든 계절 포함).
    func year(of s: Words.Season, _ today: CivilDay) -> Int {
        let own = own(s.word)
        if let chosen = year(own, today, current: YearRule.running(s, today), first: { CivilDay($0, s.first, 1) }) { return chosen }
        guard own.way == .coming else { return YearRule.running(s, today) }
        var y = today.y - 1
        while CivilDay(y, s.first, 1).adding(.month, s.months).adding(.day, -1) < today { y += 1 }
        return y
    }
    /// 「이번 · 올」이 붙은 계절이 시작한 해 — 올해의 것이다. 갈래를 받은 글의 「이번 봄」(`isThis`)은 해 없이 말한 봄이고, 벌어진 일의 「올겨울」은 올해에 걸친 두 겨울 가운데 이미 시작한 것이다.
    func year(ofCurrent s: Words.Season, isThis: Bool, _ today: CivilDay) -> Int {
        if isTold, isThis { return year(of: s, today) }
        let y = YearRule.running(s, today), crossesYear = s.first + s.months > 13
        return crossesYear && own(s.word).way == .begun && CivilDay(y, s.first, 1) > today ? y - 1 : y
    }
    /// 올해의 그 계절이 시작한 해 — 1 · 2월의 겨울은 오늘이 든 겨울이라 지난해다.
    private static func running(_ s: Words.Season, _ today: CivilDay) -> Int { s.first == 12 && today.m <= 2 ? today.y - 1 : today.y }

    static func key(_ month: Int, _ day: Int? = nil) -> String { day.map { "\(month)-\($0)" } ?? "\(month)" }
    func own(_ month: Int, _ day: Int?) -> Own { own[YearRule.key(month, day)] ?? own[YearRule.key(month)] ?? Own(way: way) }
    func own(_ season: String) -> Own { own[season] ?? Own(way: way) }
}
