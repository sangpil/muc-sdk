import Foundation

// 영어 읽기의 날 셈 — 오늘에서 센 계절 · 달 · 요일 · 태어난 날 · 사건의 날. 언어를 모르는 셈은 `DateMath` 의 것이다.

/// 기준 시각의 날(오늘)을 든 손.
struct EnglishDates: ZoneAnchored, Sendable {
    let zone: TimeZone
    let cal: Calendar
    let today: CivilDay

    init(zone: TimeZone, now: Date) {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = zone
        c.firstWeekday = 2
        self.zone = zone
        cal = c
        let k = c.dateComponents([.year, .month, .day], from: now)
        today = CivilDay(k.year!, k.month!, k.day!)
    }

    /// 달력에 있고 이 시간대에도 있는 날(건너뛴 날은 nil).
    func valid(_ y: Int, _ m: Int, _ d: Int) -> CivilDay? {
        guard (1...12).contains(m), (1...9999).contains(y), d >= 1, d <= CivilDay.last(y, m).d else { return nil }
        let x = CivilDay(y, m, d)
        return civil(noon(x)) == x ? x : nil
    }

    // ── 해 없는 때

    /// 해를 말하지 않은 달 — 지난 일이면 이번 달을 넣어 가장 가까운 지난 것 · 앞일이면 이번 달을 넣어 가장 가까운 앞 것.
    func monthSpan(_ m: Int, _ direction: SpokenReading.Direction) -> (CivilDay, CivilDay) {
        switch direction {
        case .past: DateMath.month(m <= today.m ? today.y : today.y - 1, m)
        case .future: DateMath.month(m >= today.m ? today.y : today.y + 1, m)
        }
    }

    /// 해를 말하지 않은 달과 날 — 오늘을 넣어 가장 가까운 것(29일 · 30일 · 31일이 없는 해는 건너뛴다).
    func monthDay(_ m: Int, _ d: Int, _ direction: SpokenReading.Direction) -> CivilDay? {
        for k in 0...8 {
            let y = direction == .past ? today.y - k : today.y + k
            guard let x = valid(y, m, d) else { continue }
            if direction == .past ? x <= today : x >= today { return x }
        }
        return nil
    }

    // ── 계절 — `first` = 첫 달(3 · 6 · 9 · 12) · 겨울은 이듬해 2월까지

    func season(_ first: Int, in y: Int) -> (CivilDay, CivilDay) {
        let from = CivilDay(y, first, 1)
        return (from, from.adding(.month, 3).adding(.day, -1))
    }
    /// 오늘 앞에 끝난 가장 가까운 그 계절의 해.
    func endedSeasonYear(_ first: Int) -> Int {
        var y = today.y
        while season(first, in: y).1 >= today { y -= 1 }
        return y
    }
    /// 오늘 뒤에 시작하는 가장 가까운 그 계절의 해.
    func comingSeasonYear(_ first: Int) -> Int {
        var y = today.y - 1
        while season(first, in: y).0 <= today { y += 1 }
        return y
    }
    /// 방향 쪽의 가장 가까운 그 계절(지금의 계절 포함).
    func nearSeason(_ first: Int, _ direction: SpokenReading.Direction) -> (CivilDay, CivilDay) {
        var y = today.y - 2
        if direction == .past {
            while season(first, in: y + 1).0 <= today { y += 1 }
        } else {
            while season(first, in: y).1 < today { y += 1 }
        }
        return season(first, in: y)
    }

    // ── 요일 — 0 = 월요일

    /// 오늘 앞 가장 가까운 그 요일(오늘 제외) · 오늘 뒤 가장 가까운 그 요일.
    func weekdayBefore(_ target: Int) -> CivilDay {
        let back = (today.weekday - target + 7) % 7
        return today.adding(.day, -(back == 0 ? 7 : back))
    }
    func weekdayAfter(_ target: Int) -> CivilDay {
        let ahead = (target - today.weekday + 7) % 7
        return today.adding(.day, ahead == 0 ? 7 : ahead)
    }

    // ── 생년

    /// 태어난 날의 `n` 번째 생일(윤일 생은 평년에 2월 28일).
    func birthday(_ birth: CivilDay, _ n: Int) -> CivilDay { birth.adding(.year, n) }
}
