import Foundation
import SpokenBase

// 날 하나 셈 — 절대 · 상대 날짜 표현 → 앵커 날 + 정밀도(exact · month · year · circa). 구간 읽기(`SpanReader`)가 그 위에 구간을 세운다 ·
//   공개 손 `day` 는 이 셈이 아니라 구간 읽기의 저장 꼴이다(`KoreanTimeReader.day`) — 이 셈은 구간 읽기 안과 끝 날 읽기의 몫.
//   상대 날짜는 말한 단위까지: 날 · 주 = exact · 달 · 반년 = month(그 달 1일) · 해 = year(그 해 1월 1일) · 흐림 표지(때 표현 바로 뒤에 붙은 것 · 따로 선 계절 · 이맘때) = circa.
//   앵커는 늘 그 구간의 첫 날 — 달 초 · 중순 · 말 = 1 · 11 · 21일 · 해 말 = 10월 1일(해 초 = 1월 1일) · 계절 = 그 계절 첫 달 1일 · 이맘때 = 그 해의 이번 달 1일.
//   날 단위 상대 표현(어제 · N일 전 · 지난주 + 요일 …)이 있으면 그것이 때다 — 같은 문장의 다른 달 표현은 대상이다(더 좁은 것이 이긴다).
//   해 없는 달은 달 바로 앞 수식이 정한다(지난 · 저번 = 오늘 앞의 가장 가까운 그 달 · 다음 · 오는 = 뒤 · 이번 · 올 · 수식 없음 = 올해).
//   되풀이 문장은 말한 시작(「A부터」의 A)만 · 흐린 수(「몇 달 전」)는 날을 정하지 않는다(구간 읽기가 「최근」으로 읽는다). 주는 월요일에 시작한다.
//   해와 달 사이의 「도 · 의 · 쉼표」는 그 해의 달 · 해 수 뒤 「인가」는 흐림 표지(「1977년인가 3월」 = 그 해의 달 circa) — 띄어 써도 뒤가 달 · 계절이면 흐림(「77년 인가 3월」) · 그 밖의 띄어 쓴 「인가」는 이름씨라 흐림이 아니다.
//   해가 아닌 긴 수(다섯 자리 이상 · 쉼표 수)는 해 자리를 차지한다 — 그 수와 꼬리(년 · 년도 · 년의 · 년 전 + 뒤의 달 · 날 · 계절 + 그것으로 여는 구간)를
//   덩이째 가린 글을 읽는다(`masked` — 공개 손이 같은 글). 가린 달 · 계절을 기준 해로 채우면 해를 지어낸 것이다 · 덩이 밖 때 표현은 평소대로.
//   날은 기준 시간대의 정오(12:00)다.

struct DayReader: Sendable, ZoneAnchored {
    let words: Words
    let zone: TimeZone
    let cal: Calendar

    init(zone: TimeZone, words: Words) {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = zone
        c.firstWeekday = 2
        self.words = words
        self.zone = zone
        self.cal = c
    }

    var p: Words.Patterns { words.patterns }

    /// 날 하나 — 넘친 값(2월 30일)은 달력이 굴린 날로(정오를 세워 다시 읽는다).
    func make(_ d: Date, _ precision: SpokenReading.Precision) -> SpokenReading.Day {
        let (y, m, dd) = ymd(d)
        return SpokenReading.Day(date: noon(y, m, dd), year: y, month: m, day: dd, precision: precision)
    }

    /// 흐림 표지 — 때 표현 바로 뒤에 붙은 것만(빈칸 있는 원문에서) · 따로 선 「때」 · 이맘때 · 따로 선 계절 낱말.
    func isFuzzy(_ raw: String) -> Bool {
        let s = Rx.oneSpace(raw)
        return Rx.has(s, p.fuzzyAttached) || Rx.has(s, p.fuzzyWhen) || s.contains(words.thisTime) || season(Rx.strip(s)) != nil
    }
    /// 달 안의 앵커 날 — 달 초 = 1 · 중순 = 11 · 말 = 21일(흐림 표지로 붙은 때만).
    func part(_ t: String, _ fuzzy: Bool) -> Int {
        guard fuzzy else { return 1 }
        if Rx.has(t, p.monthMid) { return 11 }
        if Rx.has(t, p.monthLate) { return 21 }
        return 1
    }
    /// 따로 선 계절 낱말(앞이 해 · 상대 표지이거나 뒤가 조사 · 흐림 표지) → 그 계절.
    func season(_ t: String) -> Words.Season? {
        guard let g = Rx.groups(t, p.season) else { return nil }
        let w = g.first { !$0.isEmpty } ?? ""
        return words.seasons.first { $0.word == w }
    }
    /// 「이번 · 올 + 계절」 = 올해의 그 계절(1~2월의 겨울은 오늘이 든 겨울) · 「지난 + 계절」 = 오늘 앞에 끝난 가장 가까운 그 계절 ·
    /// 「다음 + 계절」 = 오늘 뒤에 시작하는 가장 가까운 그 계절. 그 계절 첫 달 1일. 어느 해의 것인지는 `YearRule` 이 고른다(「이번 · 올」).
    func relativeSeason(_ t: String, now: Date, year: YearRule) -> (day: Date, isArranged: Bool)? {
        guard let g = Rx.groups(t, p.relativeSeason), g.count == 2, let s = words.seasons.first(where: { $0.word == g[1] }) else { return nil }
        let (ny, nm, nd) = ymd(now)
        let today = noon(ny, nm, nd)
        let start = { (y: Int) in noon(y, s.first, 1) }
        let end = { (y: Int) in cal.date(byAdding: DateComponents(month: s.months, day: -1), to: start(y))! }
        let shift = words.seasonShift[g[0]] ?? 1
        if shift == 0 {
            let isThis = words.monthShift.current.contains(g[0])
            return (start(year.year(ofCurrent: s, isThis: isThis, civil(now))), isThis && year.own(s.word).isArranged)
        }
        if shift < 0 { var y = ny; while end(y) >= today { y -= 1 }; return (start(y), false) }
        var y = ny; while start(y) <= today { y += 1 }; return (start(y), false)
    }

    /// 날 하나 셈의 답 — 날 + 맞은 자리(빈칸 뺀 글의 글자 자리) + 흐림(「N년 안에」) + 해를 기준 해로 채웠는가(수식 없는 달 · 계절).
    struct Hit {
        var day: SpokenReading.Day
        var parts: [Range<Int>]
        var soft = false
        var bare = false
        /// 달의 해가 바로 앞의 「N년 전 · 뒤 · 후」에서 왔는가.
        var ago = false
        /// 글에 날 단위 상대 표현이 있는가.
        var dayWord = false
        /// 앞에 선 해 낱말과 잇지 않고 읽은 달부터의 글 — 흐림은 이 글에서 본다(「작년 말에 심어서 올 4월에」의 말은 4월의 것이 아니다).
        var tail: String?
        /// 거리에 흐림 낱말(「쯤 · 정도」)이 붙었는가.
        var fuzzy = false
        /// 어림수를 더한 거리의 구간(첫 날 · 끝 날).
        var span: (Date, Date)?
        /// 해 · 달을 말한 때에 맞닿은 날 낱말인가(「작년 오늘」 — `sameDay`).
        var same = false
        /// 잡아 둔 일의 때라 앞날로 고른 것인가(`YearRule.Own`).
        var arranged = false
    }
    /// 해 낱말의 작은 단위(계절 · 이맘때 · 초 · 말)에 맞닿은 달이 그 단위 안에 드는가 — 사이 글 · 수식 붙은 달 · 해 낱말의 해 · 오늘의 해 · 달.
    ///   해를 넘는 계절의 1 · 2월은 이듬해 달이다 — 제 해가 해 낱말의 해보다 뒤면 제 해의 달이고(「작년 겨울 올 1월」), 아니면 잇는다.
    func linked(_ between: Substring, _ said: Substring, year: Int, now: (year: Int, month: Int)) -> Bool {
        guard let g = Rx.groups(String(between), p.yearPart), g.count == 4, let x = Rx.groups(String(said), p.shiftedMonth), x.count == 3, let m = Int(x[1]) else { return false }
        let (first, count) = words.seasons.first { $0.word == g[0] }.map { ($0.first, $0.months) } ?? (!g[1].isEmpty ? (now.month, 1) : !g[2].isEmpty ? (1, 3) : (10, 3))
        if (first..<(first + count)).contains(m) { return true }
        guard (first..<(first + count)).contains(m + 12) else { return false }
        let past = words.monthShift.past.contains(x[0]), next = words.monthShift.future.contains(x[0])
        let own = past && m >= now.month ? now.year - 1 : next && m <= now.month ? now.year + 1 : now.year
        return own <= year
    }
    /// 자리 범위들을 가름 글자로 덮은 글(글자 수는 그대로 — 앞 범위부터 이어 센다).
    static func covered(_ s: String, _ rs: [Range<String.Index>]) -> String {
        var out = "", from = s.startIndex
        for r in rs.sorted(by: { $0.lowerBound < $1.lowerBound }) where r.upperBound > from {
            let lo = max(from, r.lowerBound)
            out += s[from..<lo] + String(repeating: SpanReader.gap, count: s.distance(from: lo, to: r.upperBound))
            from = r.upperBound
        }
        return out + s[from...]
    }
    static func at(_ r: Range<String.Index>, in t: String) -> Range<Int> {
        let lo = t.distance(from: t.startIndex, to: r.lowerBound)
        return lo..<(lo + t.distance(from: r.lowerBound, to: r.upperBound))
    }

    /// 표현 하나(문장 전체)를 기준 시각에서 푼다. 못 풀면 nil. `year` = 수식 없는 달 · 달과 날 · 계절의 해를 고르는 법(수식어가 이긴다) — 앞일이면 오늘 이후로.
    func resolve(_ text: String, now: Date, year: YearRule = YearRule(way: .this)) -> SpokenReading.Day? { hit(text, now: now, year: year)?.day }

    /// `resolve` 의 셈 — 맞은 자리와 함께.
    func hit(_ text: String, now: Date, year: YearRule = YearRule(way: .this)) -> Hit? {
        let t = Rx.strip(text), future = year.way == .coming
        var parts: [Range<Int>] = []
        // 맞은 꼴 · 낱말의 자리를 적으며 읽는다
        // 달력의 수일 때만 맞은 자리다 — 달력 밖의 수(「99월 5일」)는 낸 글에 싣지 않는다
        let dated = { (pattern: String, source: String, valid: ([Int]) -> Bool) -> [Int]? in
            guard let m = Rx.first(source, pattern) else { return nil }
            let v = m.g.compactMap { Int($0) }
            guard valid(v) else { return nil }
            parts.append(DayReader.at(m.range, in: source))
            return v
        }
        let ints = { (pattern: String) -> [Int]? in
            guard let m = Rx.first(t, pattern) else { return nil }
            parts.append(DayReader.at(m.range, in: t))
            return m.g.compactMap { Int($0) }
        }
        let groups = { (pattern: String) -> [String]? in
            guard let m = Rx.first(t, pattern) else { return nil }
            parts.append(DayReader.at(m.range, in: t))
            return m.g
        }
        let word = { (w: String) -> Bool in
            guard let r = t.range(of: w) else { return false }
            parts.append(DayReader.at(r, in: t))
            return true
        }
        let seasonHit = { () -> Words.Season? in
            guard let s = season(t) else { return nil }
            _ = groups(p.season)
            return s
        }
        let done = { (date: Date, precision: SpokenReading.Precision) -> Hit in Hit(day: make(date, precision), parts: parts) }
        if Rx.has(t, p.vagueCount) { return nil }
        // 되풀이 문장 — 말한 시작(「A부터」의 A)만 푼다 · 시작이 달이고 되풀이 날을 말했으면 그 달의 그 날
        if Rx.has(t, p.recurring) {
            guard let r = t.range(of: words.from) else { return nil }
            let head = String(text[..<SpanReader.unstripped(text, r, in: t).lowerBound])
            guard !Rx.has(String(t[..<r.lowerBound]), p.recurring), var s = hit(head, now: now, year: year) else { return nil }
            if s.day.precision == .month, let m = Rx.first(String(t[r.upperBound...]), p.repeatDay), let d = Int(m.g[0]), DayReader.isMonthDay(s.day.month, d) {
                let (y, mm, _) = ymd(s.day.date); s.day = make(noon(y, mm, d), .exact)
            }
            s.dayWord = dayRelative(text, now: now) != nil
            return s
        }
        var fuzzy = isFuzzy(text)
        // 해 말 = 10월 — 「말」 뒤가 낱말 경계일 때만(빈칸 있는 원문에서 · 「말하다」는 아니다)
        let yearEnd = Rx.has(text, p.yearEnd)
        let (ny, nm, _) = ymd(now)
        let add: (Calendar.Component, Int) -> Date? = { cal.date(byAdding: $0, value: $1, to: now) }
        if var d = dayRelative(text, now: now) { d.dayWord = true; return d }

        // 완전한 날짜 · 해 · 달 — 달력 밖의 달 · 날이 선 꼴은 맞은 자리가 아니다(더 넓은 꼴이 읽는다)
        if let v = ints(p.fullDate), v.count == 3, DayReader.isMonthDay(v[1], v[2]) { return done(noon(v[0], v[1], v[2]), .exact) }
        parts = []
        if let v = ints(p.yearMonth), v.count == 2, DayReader.isMonthDay(v[1]) { return done(noon(v[0], v[1], part(t, fuzzy)), fuzzy ? .circa : .month) }
        parts = []
        if let v = ints(p.year), v.count == 1 {
            if let s = seasonHit() { return done(noon(v[0], s.first, 1), .circa) }
            if yearEnd { return done(noon(v[0], 10, 1), .circa) }
            return done(noon(v[0], 1, 1), fuzzy ? .circa : .year)
        }
        // 상대 — 해(달 · 날보다 먼저 — 해는 접두가 정한다)
        //   남의 해를 가진 달은 잇지 않는다 — 「N년 전 3월」의 달과 해 낱말에서 떨어져 선 「지난 · 오는 · 이번 · 올 + 달」(`ownYearMonth`) ·
        //   제 해를 가진 달이 서면 해 낱말의 계절 · 이맘때 · 말보다 먼저다(좁은 것) — 해 낱말의 작은 단위에 맞닿아 그 안에 드는 달은 잇는다(「작년 여름 지난 7월」)
        var months = t, tail: String?
        if let o = words.yearOffset.first(where: { word($0.word) }) {
            let end = t.range(of: o.word)?.upperBound ?? t.startIndex
            let close = t.index(end, offsetBy: 12, limitedBy: t.endIndex) ?? t.endIndex   // 작은 단위는 해 낱말 바로 뒤의 짧은 글이다
            let shifted = Rx.all(t, p.ownYearMonth).filter { $0.lowerBound > end && !($0.lowerBound <= close && linked(t[end..<$0.lowerBound], t[$0], year: ny + o.value, now: (ny, nm))) }
            let linkedMonths = words.reaches(text, "agoMonth", p.agoMonth).filter(\.distance.yearly).map { t.index(t.startIndex, offsetBy: $0.spot.lowerBound)..<t.index(t.startIndex, offsetBy: $0.spot.upperBound) }
            let open = DayReader.covered(t, linkedMonths + shifted)
            if let v = dated(p.monthDay, open, { $0.count == 2 && DayReader.isMonthDay($0[0], $0[1]) }) { return done(noon(ny + o.value, v[0], v[1]), .exact) }
            if let v = dated(p.month, open, { $0.count == 1 && DayReader.isMonthDay($0[0]) }) { return done(noon(ny + o.value, v[0], part(t, fuzzy)), fuzzy ? .circa : .month) }
            guard let own = shifted.first else {
                if word(words.thisTime) { return done(noon(ny + o.value, nm, 1), .circa) }
                if let s = seasonHit() { return done(noon(ny + o.value, s.first, 1), .circa) }
                if yearEnd { return done(noon(ny + o.value, 10, 1), .circa) }
                return done(noon(ny + o.value, 1, 1), fuzzy ? .circa : .year)
            }
            parts = []   // 제 해를 가진 달이 따로 섰다 — 좁은 것(그 달)을 읽는다
            months = DayReader.covered(t, [t.startIndex..<own.lowerBound])
            tail = String(text[SpanReader.unstripped(text, own, in: t).lowerBound...])
        }
        if let tail { fuzzy = isFuzzy(tail) }
        // 해 없는 달 · 날 — 달 바로 앞 수식이 정한다 · 날까지 말하면 같은 셈으로 exact
        if let x = Rx.first(months, p.shiftedMonth), case let g = x.g, g.count == 3, let m = Int(g[1]), (1...12).contains(m) {
            let spot = DayReader.at(x.range, in: months)
            // 달력 밖의 날(「5월 99일」)은 날이 아니다 — 그 달로 읽고 낸 글에도 달까지만 싣는다
            let dayNumber = Int(g[2]).flatMap { DayReader.isMonthDay(m, $0) ? $0 : nil }
            let read = dayNumber == nil && !g[2].isEmpty ? spot.lowerBound..<(spot.upperBound - g[2].count - 1) : spot
            // 바로 앞에 맞닿은 해 센 거리(「N년 전 · 뒤 · 후」 · 「1년 2개월 전」)의 달은 그 거리가 닿는 해의 달
            if g[0].isEmpty, let a = words.reach(text, "agoMonth", p.agoMonth, where: { $0.month == spot.lowerBound && $0.distance.yearly }) {
                let back = a.way == words.before
                let x = moved(a.distance.lo, back: back, from: now).y, z = moved(a.distance.hi, back: back, from: now).y
                let y = min(x, z), last = max(x, z)
                let blurred = a.soft || a.distance.approximate
                parts = [a.spot.lowerBound..<read.upperBound]
                var h = dayNumber.map { done(noon(y, m, $0), .exact) } ?? done(noon(y, m, part(t, fuzzy)), fuzzy || blurred ? .circa : .month)
                // 어림수 거리가 두 해에 닿으면(「두세 해 전 3월」) 이른 해의 첫 날 … 늦은 해의 끝 날 · 초 · 중순 · 말은 해마다 같은 몫
                if y != last {
                    let near = tail ?? t
                    let early = dayNumber.map { SpanReader.D(y, m, $0) } ?? SpanReader.monthPart(y, m, in: near, p).0
                    let late = dayNumber.map { SpanReader.D(last, m, $0) } ?? SpanReader.monthPart(last, m, in: near, p).1
                    h.day = make(noon(early.y, early.m, early.d), .circa)
                    h.span = (noon(early.y, early.m, early.d), noon(late.y, late.m, late.d))
                }
                h.ago = true
                h.fuzzy = blurred
                return h
            }
            parts.append(read)
            let past = words.monthShift.past.contains(g[0]), next = words.monthShift.future.contains(g[0])
            let twoBack = g[0] == words.monthShift.twoBack
            // 앞일 + 수식 없음 = 오늘 이후(오늘 · 이번 달 포함) 가장 가까운 그 날 · 그 달
            let own = g[0].isEmpty || (year.isTold && words.monthShift.current.contains(g[0])) ? year.own(m, dayNumber) : nil
            let ahead = own?.way == .coming
            let today = noon(ny, nm, ymd(now).2)
            var y = ny
            var h: Hit
            if let d = dayNumber {
                if past, noon(y, m, d) >= today { y -= 1 }
                if next, noon(y, m, d) <= today { y += 1 }
                if ahead, noon(y, m, d) < today { y += 1 }
                if let own, let chosen = year.year(own, civil(now), first: { CivilDay.said($0, m, d) }) { y = chosen }
                // 평년에 없는 2월 29일은 그 날이 있는 다음 해다 — 갈래를 받은 글만이다
                if year.isTold, own != nil { while CivilDay.said(y, m, d) == nil { y += 1 } }
                if twoBack { y -= 1 }
                h = done(noon(y, m, d), .exact)
            } else {
                if past, m >= nm { y -= 1 }
                if next, m <= nm { y += 1 }
                if ahead, m < nm { y += 1 }
                if twoBack { y -= 1 }
                let from = part(tail.map(Rx.strip) ?? t, fuzzy)
                if let own, let chosen = year.year(own, civil(now), first: { CivilDay($0, m, from) }) { y = chosen }
                h = done(noon(y, m, from), fuzzy ? .circa : .month)
            }
            h.bare = g[0].isEmpty
            h.arranged = own?.isArranged ?? false
            h.tail = tail
            return h
        }
        parts = []   // 열두 달 밖의 수(「13월」)는 맞은 자리가 아니다
        // 상대 — 달(그 달의 날을 말하면 그 날 · exact)
        for o in words.monthOffset where word(o.word) {
            guard let at = add(.month, o.value) else { return nil }
            let (y, m, _) = ymd(at)
            if let v = dated(o.word + p.dayAfterWord, t, { $0.count == 1 && DayReader.isMonthDay(m, $0[0]) }) { return done(noon(y, m, v[0]), .exact) }
            return done(noon(y, m, part(t, fuzzy)), fuzzy && Rx.has(t, o.word + p.partAfterWord) ? .circa : .month)
        }
        if let s = relativeSeason(t, now: now, year: year) {
            _ = groups(p.relativeSeason)
            var h = done(s.day, .circa)
            h.arranged = s.isArranged
            return h
        }
        // 앞일 + 수식 없는 계절 = 아직 끝나지 않은 가장 가까운 그 계절(오늘이 든 계절 포함 · 첫 달 1일)
        //   거리에 맞닿은 계절(「4년 뒤 봄」)은 그 거리가 닿는 때의 것이다
        if future, Rx.has(t, p.seasonWord), case let chars = Array(t), let far = words.reach(text, "fromNow", p.fromNow, where: { Rx.has(String(chars[min($0.spot.upperBound, chars.count)...].prefix(SpanReader.near)), p.reachSeason) }) { return counted(far, now: now) }
        if future || year.readsSeason, let s = seasonHit() {
            var h = done(noon(year.year(of: s, civil(now)), s.first, 1), .circa)
            h.bare = true
            h.arranged = year.own(s.word).isArranged
            return h
        }
        // 상대 — 달 · 해까지 센 거리(날 · 주까지의 거리는 위 `dayRelative` 가 읽었다)
        if let r = words.reach(text, "fromNow", p.fromNow) { return counted(r, now: now) }
        return future ? within(text, now: now) : nil
    }

    /// 「N년 안에 · 이내에」(앞일만) — 「N년 뒤」와 같은 자리 · 흐림(상한을 점으로 놓는다). 달 · 주 · 일도 같은 셈. 지난 일의 「안에」는 햇수다(때가 아니다).
    func within(_ text: String, now: Date) -> Hit? {
        guard let r = words.reach(text, "withinNow", p.withinNow, within: true) else { return nil }
        let at = bounds(moved(r.distance.hi, back: false, from: now), r.distance.unit)
        return Hit(day: make(at.first, at.precision), parts: [r.spot], soft: true)
    }

    /// 날 단위 상대 표현 — 있으면 이것이 때다(같은 문장의 다른 달 표현은 대상).
    func dayRelative(_ text: String, now: Date) -> Hit? {
        let t = Rx.strip(text)
        let add: (Calendar.Component, Int) -> Date? = { cal.date(byAdding: $0, value: $1, to: now) }
        guard let mon = cal.date(from: cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: now)) else { return nil }   // 이번 주 월요일
        var part = 0..<0
        let groups = { (pattern: String) -> [String]? in
            guard let m = Rx.first(t, pattern) else { return nil }
            part = DayReader.at(m.range, in: t)
            return m.g
        }
        let exact = { (d: Date) -> Hit in Hit(day: make(d, .exact), parts: [part]) }
        if let g = groups(p.weekDay), g.count == 2, let o = words.weekOffset[g[0]] {
            let idx: Int
            if g[1] == words.weekend { idx = 5 }                                                   // 주말 = 토
            else if let wd = words.weekday[String(g[1].prefix(1))] { idx = (wd + 5) % 7 }        // 월 0 … 일 6
            else { return nil }
            return cal.date(byAdding: .day, value: o * 7 + idx, to: mon).map(exact)
        }
        if let g = groups(p.thisWeekday), g.count == 1, let wd = words.weekday[g[0]] {
            return cal.date(byAdding: .day, value: (wd + 5) % 7, to: mon).map(exact)
        }
        if let g = groups(p.lastWeekday), g.count == 1, let wd = words.weekday[g[0]] {
            let cur = cal.component(.weekday, from: now)
            var back = (cur - wd + 7) % 7; if back == 0 { back = 7 }
            return add(.day, -back).map(exact)
        }
        if words.countsDays(text), let r = words.reach(text, "fromNow", p.fromNow, where: { $0.distance.unit < .month }) { return counted(r, now: now) }
        return dayWord(text, now: now)
    }

    /// 날 낱말(「어제 · 오늘 · 글피」) — 원문에서 찾는다(빈칸을 뺀 글에서는 이웃한 두 낱말에 걸친 「그 제품 · 내 일」도 날 낱말이 된다) ·
    /// 해 · 달에 맞닿은 날(`sameDay`)은 홀로 선 날 낱말이 없을 때만 글의 날이다(「작년 오늘 찍은 사진을 오늘 봤다」 = 오늘).
    private func dayWord(_ text: String, now: Date) -> Hit? {
        let t = Rx.strip(text)
        var dated: Hit?, taken: [Range<String.Index>] = []
        for o in words.dayOffset where Rx.holds(text, o.word) {
            guard let day = cal.date(byAdding: .day, value: o.value, to: now) else { return nil }
            for r in Rx.all(text, o.word) where !taken.contains(where: { $0.overlaps(r) }) {
                let part = DayReader.at(SpanReader.stripped(text, r, in: t), in: t)
                // 「10년 전 어제 일처럼」의 어제는 견준 날이다
                let own = Rx.has(String(text[r.upperBound...].prefix(8)), p.likeDay)
                guard !own, let h = sameDay(day, part, after: String(text[..<r.lowerBound]), now: now) else { return Hit(day: make(day, .exact), parts: [part]) }
                taken.append(r)
                dated = dated ?? h
                if taken.count == SpanReader.most { return dated }   // 길이에 비례하는 만큼만 일한다
            }
        }
        return dated
    }

    /// 해 · 달을 말한 때에 맞닿은(사이에 빈칸 · 「의 · 바로 · 딱」만) 날 낱말 = 그 해 · 그 달의 같은 날(「3년 전 오늘 · 작년 오늘 · 지난달의 어제」) — 그 달에 없는 날이면 그 달까지 · 어림한 때(「두세 해 전」)면 그 때까지.
    ///   수식 없는 달(「12월 오늘」)과 다른 말에 이어진 「N년 뒤」(「입사하고 3년 뒤 오늘」) · 일의 이름에 이어진 「N달 전」(「시험 한 달 전 오늘」)에는 잇지 않는다.
    private func sameDay(_ day: Date, _ at: Range<Int>, after head: String, now: Date) -> Hit? {
        guard let gap = Rx.first(head, p.dayHead)?.range else { return nil }
        let said = head[..<gap.lowerBound].split(separator: " "), end = at.lowerBound - Rx.strip(String(head[gap])).count
        for k in stride(from: min(DayReader.headWords, said.count), through: 1, by: -1) {
            let near = said.suffix(k).joined(separator: " "), count = Rx.strip(near).count
            guard var h = hit(near, now: now), !h.bare, SpanReader.joined(h.parts) == [0..<count] else { continue }
            if let r = words.reach(near, "fromNow", p.fromNow), k < said.count {
                let lead = said.dropLast(k)
                guard r.way == words.before ? !Rx.has(String(lead.last!), "^" + p.planNoun + "$") : Rx.has(lead.joined(separator: " ") + " ", p.freeLead) else { return nil }
            }
            h.parts = [(end - count)..<at.upperBound]
            h.same = true
            guard h.day.precision == .year || h.day.precision == .month, !h.fuzzy else { return h.day.precision == .exact ? nil : h }
            // 날 낱말이 달 · 해를 넘으면(1월 1일의 「작년 어제」) 말한 해 · 달도 그만큼 옮긴다
            let (ny, nm, _) = ymd(now), (dy, dm, dd) = ymd(day)
            let months = h.day.year * 12 + (h.day.precision == .year ? nm : h.day.month) - 1 + (dy - ny) * 12 + dm - nm
            let date = noon(months / 12, months % 12 + 1, dd), stands = ymd(date).2 == dd
            h.day = stands ? make(date, .exact) : make(noon(months / 12, months % 12 + 1, 1), .month)
            return h
        }
        return nil
    }
    /// 날 낱말에 맞닿은 때로 보는 낱말 수 — 「1 년 2 개월 전」까지.
    private static let headWords = 5
}
