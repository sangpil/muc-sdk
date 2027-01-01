import Foundation
import SpokenBase

// 다르게 적은 때 — 읽기 앞에 한 번, 읽개가 아는 꼴로 바꾼 글을 낸다. 낱말과 꼴은 자원의 표 `rewordings` 에만 더한다(앞 줄이 바꾼 글을 뒤 줄이 이어 본다).
//   글자만 다른 말     : 「이달 · 내일모레 · 어젯밤 · 올 초 · 담주 · 토욜」 = 「이번 달 · 모레 · 어제 · 올해 초 · 다음 주 · 토요일」
//   수를 글로 적은 말   : 「이천팔십년 삼월 오일 · 2080/3/5」 = 「2080년 3월 5일」 · 「백 일 뒤」 = 「100일 뒤」. 띄어 받아쓴 것(「이천팔십 년 삼 월 오 일」)도 같다 —
//                         한 글자 날은 달도 띄어 적었을 때만이다(「구월 이 일에 매달렸다」는 일이다).
//   정한 날            : 「작년 어린이날 · 한글날에」 = 그 달과 날. 양력으로 정해진 날만이고(표 `fixedDays`), 음력 명절은 해마다 날이 달라 「지난 추석」을 그 해까지만 안다(표 `lunarDays`).
//   오늘을 알아야 하는 말 : 「연초 · 월말 · 두 시간 전 · 아까」 = 「올해 초 · 지난달 말 · 오늘」. 앞에 다른 때를 말했으면 그 때의 것이라 그대로 두고, 시각의 거리는 셀 일이 앞에 섰으면(「공연 30분 전」) 그대로 둔다.
//   앞일의 「다음 해」    : 앞에 셀 때도 셀 일(「결혼한 다음 해」)도 말하지 않았으면 「내년」이다. 「사흘 있다가 · 한 달만 있으면」도 그때만 「사흘 뒤에 · 한 달 뒤에」고,
//                         어디에 머문 길이면(「제주에 사흘 있다가」) 언제부터인지 모른다.
//   때가 아닌 말        : 「내일모레면 마흔 · 내일은 없다 · 20대 3 완승」은 가름 글자로.
//   바꾼 낱말과 말한 낱말은 `renamed` 에 들어 `phrase` 에는 말한 글자를 낸다.

extension SpanReader {
    /// 바꾼 글 — `now` 가 없으면 오늘을 알아야 하는 말은 그대로다.
    mutating func reworded(_ text: String, now: Date?) -> String {
        var s = Rx.oneSpace(text)
        let words = words
        // 인용 · 제목 속의 같은 낱말(「‘이번 달’이라고 적었고 이달에」)은 세지 않는다
        lazy var whole = Rx.strip(text)
        lazy var open = Rx.strip(DayReader.hidden(text, words: words))
        for row in words.rewordings where row.holds.contains(where: { Rx.holds(s, $0) }) {
            var out = "", end = s.startIndex, at = s.startIndex, pairs: [(read: String, said: String)] = []
            while let m = Rx.next(s, row.pattern, from: at), m.range.upperBound > at {
                at = m.range.upperBound
                guard let read = reading(row, m.g.map { $0.map { String(s[$0]) } ?? "" }, said: s[m.range], before: s[..<m.range.lowerBound], after: s[at...], now: now) else { continue }
                out += s[end..<m.range.lowerBound] + read
                end = at
                let pair = (read: Rx.strip(read), said: spelled(Rx.strip(String(s[m.range]))))
                if pairs.count < SpanReader.mostSteps, !pairs.contains(where: { $0 == pair }) { pairs.append(pair) }
            }
            guard end > s.startIndex else { continue }
            s = out + s[end...]
            // 말한 글에 바꾼 낱말이 따로 있거나 두 말을 같은 낱말로 바꿨으면 어느 것의 글자인지 모른다
            let stands = { (s: String, x: (read: String, said: String)) in Rx.holds(s.replacingOccurrences(of: x.said, with: SpanReader.gap), x.read) }
            let sure = pairs.filter { x in !x.read.contains(SpanReader.gap) && !(stands(whole, x) && stands(open, x)) && pairs.allSatisfy { $0.read != x.read || $0.said == x.said } }
            renamed = sure.sorted { $0.read.count > $1.read.count } + renamed
        }
        return s
    }

    /// 표의 줄 하나에 맞은 토막(묶음 `g`)을 바꿀 글 — 그대로 둘 것이면 nil.
    private mutating func reading(_ row: Words.Rewording, _ g: [String], said: Substring, before: Substring, after: Substring, now: Date?) -> String? {
        switch row.by {
        case nil: return row.read.flatMap { filled($0, g) }.flatMap { standsInMonth(String(before.suffix(SpanReader.near)) + $0) ? $0 : nil }
        case .fixedDay: return fixedDay(g, before: before, after: after, now: now)
        case .lunarDay:
            guard let now, let x = words.lunarDays.first(where: { Rx.has(g[1], "^(?:" + $0.word + ")") }) else { return nil }
            let told = words.monthShift.current.contains(g[0]) ? toldYear(said, before: before, after: after, now: now, first: { D($1, x.first[0], x.first[1]) }, last: { D($0, x.last[0], x.last[1]) }) : nil
            return told ?? lunarYear(g, x, before: before, now: now)
        case .lastDay: return lastDay(g, late: row.read ?? "", now: now)
        case .part: return now.flatMap { yearOrMonthPart(g, said: said, before: before, after: after, now: $0) }
        case .hours: return now.flatMap { hours(g, most: row.most, before: before, after: after, now: $0) }
        case .nextYear: return now.flatMap { isFromNow(before, after, now: $0) ? row.read : nil }
        case .later: return now.flatMap { isFromNow(before, after, now: $0) && Rx.has(String(before.suffix(SpanReader.near)), p.freeLead) ? row.read.flatMap { filled($0, g) } : nil }
        case .thisYear: return year.isTold ? row.read : nil
        }
    }
    /// 해마다 오는 때(「연말 · 이번 추석」)를 갈래로 고른 해의 낱말(뒤에 `part` 를 붙인다) — `first` · `last` = 그 해의 그 때가 시작하는 날과 끝나는 날. 갈래를 받지 않았거나 앞일이면 nil.
    private mutating func toldYear(_ said: Substring, part: String = "", before: Substring, after: Substring, now: Date, first: (YearFill, Int) -> D, last: (Int) -> D) -> String? {
        guard year.isTold, direction == .past else { return nil }
        let own = yearOwn(of: String(said), before: before, after: after, now: now), today = d(now)
        let y = year.year(own, today) { first(own.way, $0) } ?? (own.way == .coming && last(today.y) < today ? today.y + 1 : today.y)
        // 말한 끝에서 거꾸로 센 시작은 이름 붙은 해를 넘어갈 수 있다(「연말부터 2080년 2월까지」)
        guard let read = named(words.yearOffset, y - today.y) ?? (year.end == nil ? nil : "\(y)" + words.yearSuffix) else { return nil }
        // 말한 해가 아니라 채운 해다 — 모르는 글에서 지난 풀이말에 걸려도(「연말에 여행 갔다」) 어긋난 때로 보지 않는다
        if own.isArranged || year.way != .begun { year.arranged.insert(read + part) }
        return fill(part.isEmpty ? read : read + " " + part, said, after: after)
    }
    /// 해를 말하지 않은 때를 해의 낱말로 바꾼 것 — 구간의 시작(「연말부터 2월까지」)이면 적어 둔다.
    private mutating func fill(_ read: String, _ said: Substring, after: Substring) -> String {
        if year.isTold, let tail = Rx.groups(String(after.prefix(SpanReader.near)), p.beforeFrom)?.first, year.filled[read + tail] == nil { year.filled[read + tail] = said + tail }
        return read
    }
    /// 해의 낱말로 바꿔 둔 구간의 시작(「작년 말」)을 말한 글(「연말」)로 되돌려, 이 손이 지금 든 해 고르기로 다시 바꾼 것 — 바꿔 둔 것이 없으면 그대로.
    mutating func refilled(_ start: String, now: Date) -> String {
        guard let x = year.filled.filter({ start.hasSuffix($0.key) }).max(by: { $0.key.count < $1.key.count }) else { return start }
        return String(reworded(start.dropLast(x.key.count) + x.value + words.from, now: now).dropLast(words.from.count))
    }

    /// 「$1년 #2월」 — `$n` 은 묶음의 글 · `#n` 은 묶음의 수. 수가 아니면 nil.
    private func filled(_ read: String, _ g: [String]) -> String? {
        var out = "", sign: Character?
        for c in read {
            guard let kind = sign else {
                if c == "$" || c == "#" { sign = c } else { out.append(c) }
                continue
            }
            sign = nil
            guard let i = c.wholeNumberValue, g.indices.contains(i - 1) else { return nil }
            let said = Rx.strip(g[i - 1])
            guard kind == "#", !said.isEmpty else { out += said; continue }
            guard let n = words.number(said) else { return nil }
            out += "\(n)"
        }
        return out
    }

    /// 글 끝의 날이 그 달에 있는가 — 「2월 30일」이 될 글(「이월 삼십일 · 2085/2/30」)은 날로 바꾸지 않는다. 해를 말하지 않은 2월은 29일까지다.
    private func standsInMonth(_ text: String) -> Bool {
        guard let g = Rx.groups(text, p.writtenDay), let m = Int(g[1]), let day = Int(g[2]) else { return true }
        return DayReader.isMonthDay(m, day) && day <= D.last(Int(g[0]) ?? 2096, m).d
    }

    // ── 정한 날
    /// 양력으로 정해진 날 → 「M월 D일」. 함께 말한 달이 다르거나 날까지 말했거나(「5월 5일 어린이날」) 그 날의 앞뒤만 말했으면(「어린이날 전에」) 그대로 둔다.
    ///   지난 일인데 해를 말하지 않았고 올해의 그 날이 아직 오지 않았으면 어느 해인지 모른다 — 함께 말한 달(「5월 어린이날」)도 가린다. 갈래를 받은 글이면 그 달과 날로 바꿔 갈래가 해를 정한다.
    private func fixedDay(_ g: [String], before: Substring, after: Substring, now: Date?) -> String? {
        guard let x = words.fixedDays.first(where: { Rx.has(g[1], "^(?:" + $0.word + ")$") }), g[0].isEmpty || Int(g[0]) == x.month else { return nil }
        let near = String(before.suffix(SpanReader.near))
        guard !Rx.has(near, p.saidDay), !Rx.has(String(after.prefix(8)), p.saidDayNext) else { return nil }
        if let now, direction == .past, !year.isTold, case let today = d(now), D(today.y, x.month, x.day) > today, !Rx.has(near, p.saidYear), !saysOwnTime(before, now: now) { return g[0].isEmpty ? nil : SpanReader.hole }
        return "\(x.month)" + words.monthUnit + " \(x.day)" + words.dayUnit
    }
    /// 「지난 추석 · 이번 설」 → 그 해 — 올해의 그 날이 지났는지 모를 때(9월의 「지난 추석」)와 오지 않은 날을 지난 일로 말했을 때는 nil.
    ///   「이번 추석에는 쉬고 다음 추석에」의 다음은 앞에 말한 추석의 이듬해다.
    private func lunarYear(_ g: [String], _ x: Words.LunarDay, before: Substring, now: Date) -> String? {
        let today = d(now), early = D(today.y, x.first[0], x.first[1]), late = D(today.y, x.last[0], x.last[1])
        let past = words.monthShift.past.contains(g[0]), next = words.monthShift.future.contains(g[0])
        if past || next, early <= today, today <= late { return nil }
        if !past, !next, direction == .past, today < early { return nil }
        // 「올 추석」은 지났어도 올해의 것이다
        let this = words.monthShift.present.contains(g[0])
        guard !past else { return named(words.yearOffset, today < early ? -1 : 0) }
        let second = g[0] == words.monthShift.future.last && Rx.has(String(before.suffix(SpanReader.originReach)), p.thisLunar + "(?:" + x.word + ")")
        return named(words.yearOffset, (late < today && (next || !this && direction == .future) ? 1 : 0) + (second ? 1 : 0))
    }
    /// 「5월 말일」 → 그 달의 끝 날. 해를 모르는 2월과 오늘을 모르는 「이번 달 말일」은 `late`(말)다 — 지난 일로 말했는데 아직 오지 않았으면 그 달까지만 읽는다.
    private func lastDay(_ g: [String], late: String, now: Date?) -> String? {
        if let m = Int(g[1]) {
            guard DayReader.isMonthDay(m) else { return nil }
            let year = g[0].isEmpty ? "" : g[0] + words.yearSuffix + " "
            return year + "\(m)" + words.monthUnit + " " + (m == 2 && year.isEmpty ? late : "\(D.last(Int(g[0]) ?? 2001, m).d)" + words.dayUnit)
        }
        let said = Rx.strip(g[2])
        guard let now, let n = words.monthOffset.first(where: { $0.word == said })?.value else { return g[2] + " " + late }
        let at = D(d(now).y, d(now).m, 1).adding(.month, n), last = D.last(at.y, at.m)
        return direction == .past && last > d(now) ? g[2] + SpanReader.hole : g[2] + " \(last.d)" + words.dayUnit
    }

    // ── 오늘을 알아야 하는 말
    /// 「연초 · 연말 · 월초 · 월말」 → 「올해 초 · 작년 말 · 이번 달 초 · 지난달 말」 — 지난 일이면 지나갔거나 지금인 것, 앞일이면 다가올 것. 갈리면 nil.
    private mutating func yearOrMonthPart(_ g: [String], said: Substring, before: Substring, after: Substring, now: Date) -> String? {
        let near = String(before.suffix(SpanReader.near))
        guard !Rx.has(near + g[1], p.oftenLead), !Rx.has(near, p.unknownYear), !saysOwnTime(before, now: now), let first = words.parts[g[2]]?.first,
              lastEvent(String(before.suffix(SpanReader.originReach)), after: 0, touching: true) == nil else { return nil }
        let today = d(now), yearly = g[1] != words.monthUnit, early = first == 0
        let past = words.monthShift.past.contains(g[0]), next = words.monthShift.future.last == g[0]
        // 갈래를 받은 글의 연말 — 벌어진 일은 12월이 되어야 올해의 것이고, 그 밖은 연말이 시작하는 10월로 견준다. 「오는 연말」은 말한 그대로다
        //   말한 끝에서 거꾸로 셀 때는 연초도 그 끝이 정한다
        if yearly, !early || year.end != nil, !past, !words.monthShift.future.contains(g[0]), let told = toldYear(said, part: g[2], before: before, after: after, now: now, first: { D($1, early ? 1 : $0 == .begun ? 12 : 10, 1) }, last: { D($0, 12, 31) }) { return told }
        // 이 해 · 이 달의 처음이 지나갔는가 · 끝이 아직 먼가
        let gone = yearly ? today.m > 3 : today.d > 10, far = yearly ? today.m < 10 : today.d <= 20
        // 그 토막에 들었지만 어느 해 · 어느 달의 것인지 갈리는가(3월의 「연초에 갈 거야」 · 22일의 「월말에 갔어」)
        let torn = early ? (yearly ? today.m == 3 : today.d > 5) : (yearly ? today.m < 12 : today.d <= 25)
        let shift: Int? = if early {
            direction == .past ? (next ? 1 : past && !gone ? nil : 0) : past ? 0 : gone || next ? 1 : torn ? nil : 0
        } else {
            past ? -1 : next ? nil : direction == .future || !g[0].isEmpty ? 0 : far ? -1 : torn ? nil : 0
        }
        guard let read = shift.flatMap({ named(yearly ? words.yearOffset : words.monthOffset, $0) }).map({ $0 + " " + g[2] }) else { return nil }
        return yearly && g[0].isEmpty ? fill(read, said, after: after) : read
    }
    /// 시각으로 센 거리(「두 시간 전 · 30분 뒤 · 아까」) → 그 거리가 닿는 날의 낱말. 지난 일을 읽을 때 「전」, 앞일을 읽을 때 「뒤」만이다.
    ///   수를 어림해 날이 갈리면(새벽 한 시의 「몇 시간 전」) nil.
    private func hours(_ g: [String], most: Int?, before: Substring, after: Substring, now: Date) -> String? {
        let way = g.last ?? "", back = way.isEmpty ? (most ?? 0) > 0 : way == words.before
        // 「아까 · 방금」은 앞에 무슨 때를 말했든 오늘이고, 이름씨를 꾸미면(「방금 구운 빵을」) 이 글의 일의 때가 아니다
        guard back == (direction == .past), way.isEmpty && back || !saysOwnTime(before, now: now) else { return nil }
        if way.isEmpty {
            if back, let m = modifier(String(after.prefix(SpanReader.tailReach))), !isPlace(m) { return nil }
        } else {
            let near = String(before.suffix(SpanReader.near))
            guard Rx.has(near, p.freeLead), !Rx.has(near, p.hourBase) else { return nil }
        }
        guard let (lo, hi) = most.map({ (0, abs($0)) }) ?? minutes(g) else { return nil }
        let at = { (n: Int) in self.day.cal.date(byAdding: .minute, value: back ? -n : n, to: now).map(self.d) }
        guard let there = at(lo), there == at(hi) else { return nil }
        let days = there.days(since: d(now))
        return abs(days) < 2 ? named(words.dayOffset, days) : "\(abs(days))" + words.dayUnit + " " + way
    }
    /// 「두 시간 · 한 시간 반 · 1시간 30분 · 몇 분」의 가장 적은 분과 가장 많은 분 — 어림한 말(「30분쯤」)은 앞뒤로 넷의 하나씩 넓게 보고, 「몇」은 열에 못 미치는 수다. 읽지 못하는 수면 nil.
    private func minutes(_ g: [String]) -> (Int, Int)? {
        let count = { (w: String) -> [Int]? in
            w.isEmpty ? [0, 0] : self.words.approxCounts[w] ?? self.words.number(Rx.strip(w)).map { [$0, $0] } ?? (Rx.has(w, self.p.countedFew) ? [2, 9] : nil)
        }
        guard let hour = count(g[0]), let rest = count(g[2]), let only = count(g[3]) else { return nil }
        let half = g[1].isEmpty && g[4].isEmpty ? 0 : 30
        let lo = hour[0] * 60 + rest[0] + only[0] + half, hi = hour[1] * 60 + rest[1] + only[1] + half
        return g[5].isEmpty ? (lo, hi) : (lo - lo / 4, hi + hi / 4)
    }

    /// 거리의 말(「다음 해」)이 지금에서 센 앞일인가 — 앞에 때나 이름씨를 꾸미는 지난 일, 이어 말한 앞의 일(「결혼하고 다음 해에」)이 섰으면 거기서 센다.
    private func isFromNow(_ before: Substring, _ after: Substring, now: Date) -> Bool {
        guard direction == .future, !saysPast(after: after) else { return false }
        let near = String(before.suffix(SpanReader.originReach)), last = near.split(separator: " ").last.map(String.init) ?? ""
        return ![p.doneWord, p.timedWord, p.stepLead].contains { Rx.has(last, $0) } && saidTimes(near, now: now).isEmpty
    }
    /// 표에서 그 값의 낱말.
    private func named(_ list: [Words.Valued], _ n: Int) -> String? { list.first { $0.value == n }?.word }
    /// 앞의 글이 이름씨를 꾸미지 않는 때를 말했는가.
    private func saysOwnTime(_ before: Substring, now: Date) -> Bool {
        let near = String(before.suffix(SpanReader.originReach))
        guard near.contains(where: { $0 != " " }) else { return false }
        return saidTimes(near, now: now).contains { x in
            guard let end = x.parts.last?.upperBound else { return false }
            let after = String(near.dropFirst(end).prefix(SpanReader.tailReach))
            return describesNoun(after) == nil && !belongsToNoun(after)
        }
    }
}
