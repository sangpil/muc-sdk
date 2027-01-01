import Foundation
import SpokenBase

// 때마다의 해 고르기 — 갈래를 받은 글(`Telling`)에서 벌어진 일로 불렀어도 앞날의 일을 잡아 둔 말의 때(「5월에 이사하기로 했다 · 12월 25일 공연을 예약했다」)는 다가오는 것이다.
//   낱말은 자원의 표 `arranged` 에만 더한다. 읽기 앞에 글의 때마다 한 번 정해 `YearRule.own` 에 든다 — 날 하나 셈(`DayReader.hit`)은 토막 난 글을 받아 풀이말을 보지 못한다.
//   마디마다 본다. 지난 풀이말로 이은 곳(「…했고 · …했는데」)과 문장 끝에서 가르고, 꼴이 그 때에 걸릴 때만이다 — 「12월에 이사해서 5월에 여행 가기로 했다」의 12월은 벌어진 일이다.
//   모르는 글에서는 지금 하고 있는 일의 시작(「9월부터 배우고 있다 · 10월부터 지금까지」)이 벌어진 일이다.

extension SpanReader {
    /// `hint` = 부르는 쪽이 글에 대해 넘긴 것 — 읽는 방향과 해 고르기를 함께 정한다.
    init(zone: TimeZone, words: Words, hint: TimeHint) {
        self.init(zone: zone, words: words, direction: hint.direction)
        year = hint.years
    }

    /// 글의 해 없는 때마다 해를 고르는 법을 정해 이 손에 든다 — 지난 일 · 모름의 글만이다(앞일은 늘 다가오는 것). 같은 달을 두 갈래로 말했으면 글의 갈래를 따른다.
    mutating func settleYears(_ said: String, now: Date) {
        guard year.isTold, direction == .past else { return }
        // 고쳐 말한 때(「12월 25일에 봤어. 아니 12월 25일 공연을 예약했어」의 앞의 것)는 이 글의 때가 아니다
        let raw = seasonsApart(settled(SpanReader.plainSpaces(DayReader.masked(said, words: words)), now: now))
        guard Rx.has(raw, p.anyMonth) || Rx.has(raw, p.seasonWord) else { return }
        var reader = self
        reader.year.readsSeason = true
        let times = reader.separated(reader.mentions(raw, now: now, context: .empty), raw, now: now, context: .empty), chars = Array(raw)
        for own in sentences(raw) {
            let here = times.filter { own.contains($0.lo) }
            guard here.contains(where: { !yearKeys($0).isEmpty }) else { continue }
            let clause = Clause(chars, own, times: here), around = Around(clause, here, link: p.pastLinkTail)
            for x in reader.stands(here, in: clause) {
                let one = yearOwn(x, in: around)
                for key in yearKeys(x.time) { year.own[key] = year.own[key].map { $0 == one ? one : YearRule.Own(way: year.way) } ?? one }
            }
        }
    }
    /// 때 하나의 둘레 — 문장 · 그 문장의 때들 · 지난 풀이말로 이은 곳(「…했고 · …했는데」)의 자리. 때가 많은 긴 글도 길이만큼만 걸리게 문장마다 한 번 짓는다.
    private struct Around {
        let c: Clause, times: [Mention], links: [Range<Int>]
        init(_ c: Clause, _ times: [Mention], link: String) {
            let text = c.text(c.own)
            (self.c, self.times) = (c, times)
            links = SpanReader.offsets(text, all: Rx.all(text, link)).map { ($0.lowerBound + c.own.lowerBound)..<($0.upperBound + c.own.lowerBound) }
        }
    }
    /// 맞은 자리 모두의 글자 번호 — 앞에서부터 한 번만 걷는다.
    private static func offsets(_ s: String, all found: [Range<String.Index>]) -> [Range<Int>] {
        var (at, count) = (s.startIndex, 0)
        return found.map { r in
            let lo = count + s.distance(from: at, to: r.lowerBound)
            (at, count) = (r.upperBound, lo + s.distance(from: r.lowerBound, to: r.upperBound))
            return lo..<count
        }
    }
    /// 해를 말하지 않은 때(「이번」이 붙은 것도)의 열쇠 — 달과 날을 말했으면 그 날과 그 달 둘 · 해를 말했으면 없다(「올겨울」은 두 해에 걸쳐 있어 든다).
    private func yearKeys(_ m: Mention) -> [String] {
        guard !m.life, let phrase = m.s.map({ Rx.strip($0.phrase) }) else { return [] }
        let current = words.monthShift.current
        if let g = Rx.groups(phrase, "^" + p.shiftedMonth), g.count == 3, g[0].isEmpty || current.contains(g[0]), let month = Int(g[1]) {
            return (Int(g[2]).map { [YearRule.key(month, $0)] } ?? []) + [YearRule.key(month)]
        }
        return Rx.groups(phrase, "^(?:" + (current + words.monthShift.present).joined(separator: "|") + ")?" + p.seasonWord) ?? []
    }

    /// 읽기 앞에 해의 낱말로 바꿀 때(「연말 · 이번 추석」)의 해 고르기 — 앞뒤의 가까운 글에 그 때를 세워 본다.
    func yearOwn(of said: String, before: Substring, after: Substring, now: Date) -> YearRule.Own {
        let head = String(before.suffix(SpanReader.originReach)), raw = head + said + String(after.prefix(SpanReader.tailReach + 1))
        let spot = head.count..<(head.count + said.count), today = d(now)
        let m = Mention(s: S(from: today, to: today, rule: "relative", soft: true, phrase: said, parts: [spot], bare: true), parts: [spot], mask: [spot], life: false)
        guard let own = sentences(raw).first(where: { $0.contains(spot.lowerBound) }), case let clause = Clause(Array(raw), own, times: [m]), let x = stands([m], in: clause).first else { return YearRule.Own(way: year.way) }
        return yearOwn(x, in: Around(clause, [m], link: p.pastLinkTail))
    }

    /// 구간의 시작과 끝 — `first` = 시작의 글(`said`)을 읽은 것 · `until` = 그 시작에서 끝의 글(`ending`)을 읽은 것.
    ///   갈래를 받은 지난 일 · 모름의 글에서 끝이 시작에 매이지 않고 제 때를 말했으면(「10월부터 2087년 2월까지 · 가을부터 올봄까지 · 10월부터 지난달까지」) 해 없는 시작은 그 끝 앞의 마지막 그때다.
    ///   읽은 시작이 오늘과 끝 사이면 그대로 두고(「3월부터 내년 말까지」), 끝이 앞날이면 올해의 것을 먼저 본다. 벌어진 일의 시작은 오늘이 든 끝에서도 오늘을 넘지 않는다.
    ///   끝과 같은 날 시작하는 것은 끝 앞이 아니다(「10월부터 2087년 10월까지」) — 끝이 한 해 전체면 그 해의 첫날도 된다.
    ///   음력 명절은 날을 몰라 그 해 전체로 읽는다 — 시작은 그 명절이 올 수 있는 마지막 날 앞이다(「12월부터 올해 설까지」).
    func start(_ first: SpokenReading.Span, of said: String, to ending: String, now: Date, context: SpokenReading.Context, until: (SpokenReading.Span) -> SpokenReading) -> (from: SpokenReading.Span, end: SpokenReading) {
        let end = until(first)
        guard year.isTold, direction == .past, case .span(let b) = end, case let (from, to, today) = (d(b.from), d(b.to), d(now)), to < from.adding(.year, 1) else { return (first, end) }
        let isYear = (from, to) == DateMath.year(from.y), lunar = isYear ? words.lunarDays.first { Rx.has(ending + " " + b.phrase, $0.word) } : nil
        let last = lunar.map { D(from.y, $0.last[0], $0.last[1]) } ?? to
        let leads = { (a: SpokenReading.Span) in self.d(a.from) <= last && (isYear || a.from != b.from) }
        if last > today, d(first.from) > today, leads(first) { return (first, end) }
        var tries: [(YearFill, D)] = [(.begun, from <= today && year.way == .begun ? min(last, today) : last), (.begun, from.adding(.day, -1))]
        if from > today { tries.insert((.this, today), at: 0) }
        for (way, day) in tries {
            var reader = self
            (reader.year.way, reader.year.own, reader.year.end) = (way, [:], day)
            let said = reader.refilled(said, now: now)
            guard case .span(let back) = reader.readOne(said, now: now, context: context), leads(back) else { continue }
            return back == first || until(back) == end ? (back, end) : (first, end)
        }
        return (first, end)
    }

    /// 때 하나의 해를 고르는 법.
    private func yearOwn(_ x: Stand, in around: Around) -> YearRule.Own {
        let (c, times) = (around.c, around.times), m = x.time
        let usual = YearRule.Own(way: year.way), begun = YearRule.Own(way: .begun), coming = YearRule.Own(way: x.isSince ? .since : .coming, isArranged: true)
        let verb = x.verb >= 0 ? c.spots[x.verb].upperBound : m.hi
        // 그때 한 일인지 그때의 일을 잡은 것인지 말만으로는 모르는 때 — 모르는 글이면 둘을 묻는 길(`usual`)이 맡는다. 그 일에서 센 지난 일이 이어지면 그때 한 일이다
        let near = year.way == .begun && !leadsOn(c.chars[max(m.hi, verb)...]) ? YearRule.Own(way: .near, isArranged: true) : usual
        // 날짜와 함께 말한 요일 · 주(「3월 5일 월요일에 예약했다」)는 잡아 둔 일의 이름씨가 아니다
        let isNoun = x.isNoun && !(x.verb >= 0 && Rx.has(c.text(m.hi..<max(m.hi, c.spots[x.verb].lowerBound)), p.sameDay))
        if x.isDone { return Rx.has(c.text(m.hi..<max(m.hi, verb)), p.plannedModifier) ? near : begun }
        // 「12월에 본 바다가 그립다」의 「바다가」는 이어 한 일(「…다가」)의 꼴이라 때가 거기 걸린다 — 바로 뒤의 꾸밈말이 끝난 일이면 그때 한 일이다
        if x.beside, let next = c.spots.firstIndex(where: { $0.lowerBound >= m.hi }), next < x.verb, Rx.has(c.word(next), p.doneWord) { return begun }
        guard let (booking, isLinked) = arranged(x, upTo: verb, isNoun: isNoun, in: around) else { return usual }
        if booking == .done { return begun }
        if booking == .ahead {
            // 계획 뒤의 일을 이어 말했으면(「12월에 만나기로 했는데 못 만났다」) 그때가 이미 지났을 수 있다
            let next = times.filter { $0.lo >= m.hi }.map(\.lo).min() ?? c.own.upperBound
            return Rx.has(c.text(m.hi..<max(m.hi, next)), p.arrangedTurn) ? near : coming
        }
        if isNoun {
            // 이름씨에 딸린 때는 그 일을 잡아 둔 말에 걸렸으면 그 일의 때고(「12월 25일 공연을 예약했다」), 앞날의 일을 꾸민 말(「12월에 갈 여행」)에 딸렸으면 이 글의 때가 아니다
            if booking == .near { return isLinked ? near : coming }
            if x.isComing, x.clear == 3 { return YearRule.Own(way: .coming) }
            // 지금 꼴의 꾸밈말(「5월에 결혼하는 친구를 만났다 · 12월에 열리는 축제에 다녀왔다」)은 어느 쪽인지 말하지 않는다
            return if case .noun(.going) = x.duty { near } else { usual }
        }
        // 때가 걸린 말이 하려던 일이면(「12월에 이사하려고 집을 알아봤다 · 이사할까 고민했다」) 그 일이 있었는지 모른다. 연장의 「기로」(「전화기로 얘기했다」)는 하려던 일이 아니다
        let lead = c.text(m.hi..<max(m.hi, verb)), deed = Rx.has(lead, p.byTool) ? LinkedTail.past : linkedTail(lead[...])
        if x.tense == .ahead, deed == .ahead { return coming }
        if deed == .planned || x.isTold && deed == .ahead { return near }
        if year.way == .begun { return booking == .near && !isLinked ? near : usual }
        return x.isSince && isOngoing(after: m, in: c) ? begun : usual
    }
    /// 잡아 둔 말의 갈래 — 앞날의 일로 정해졌다(「…하기로 했다」) · 그때 한 일인지 모른다(「예약했다」) · 그때의 일은 벌어졌고 잡아 둔 것은 뒤의 일이다(「12월에 다쳐서 쉬기로 했다」).
    private enum Booking { case ahead, near, done }
    /// 잡아 둔 말의 꼴이 이 때에 걸리는가 — 걸린 꼴이 없으면 `booking` 이 nil · `isLinked` = 마디가 지난 풀이말로 뒤에 이어지는가. 마디가 너무 길면 nil.
    ///   옮긴 말의 꼴(「온다고 했다」)은 때가 옮긴 말에 걸렸을 때만이다 — 느낌과 모습을 옮긴 말(「아프다고 했다」)은 그 말을 한 때라 여기 들지 않는다.
    private func arranged(_ x: Stand, upTo verb: Int, isNoun: Bool, in around: Around) -> (booking: Booking?, isLinked: Bool)? {
        let (c, times, links) = (around.c, around.times, around.links), m = x.time
        let lo = links.last { $0.upperBound <= m.lo }?.upperBound ?? c.own.lowerBound, link = links.first { $0.lowerBound >= m.hi }
        // 마디의 글 — 지난 풀이말까지(이음말과 끝의 부호는 걷는다)
        var hi = link.map { $0.lowerBound + 1 } ?? c.own.upperBound
        while hi > m.hi, !c.chars[hi - 1].isLetter, !c.chars[hi - 1].isNumber { hi -= 1 }
        guard hi - m.hi <= SpanReader.tailReach else { return nil }
        let text = c.text(lo..<hi)
        // 꼴이 걸린 말까지 닿으면 true. 걸린 말 뒤에 선 꼴(「만나서 여행 가기로 했다 · 열리는 콘서트를 예매했다」)은 사이에 다른 때가 없을 때만(`far`)이고 false 다
        let holds = { (rows: [String], far: Bool) -> Bool? in
            var found: Bool?
            for at in rows.flatMap({ Rx.all(text, $0) }).map({ lo + SpanReader.offsets(text, $0).lowerBound }) {
                if at < m.hi || verb > at { return true }
                if far || x.verb < 0, !times.contains(where: { m.hi <= $0.lo && $0.lo <= at }) { found = false }
            }
            return found
        }
        let rows = words.arranged, quotes = x.isTold || x.isPredicate
        if let isOwn = holds(rows.ahead, true) ?? (quotes ? holds(rows.toldAhead, true) : nil) { return (isOwn ? .ahead : after(x, text, in: c), link != nil) }
        let isNear = holds(rows.near, isNoun) ?? (quotes ? holds(rows.toldNear, isNoun) : isNoun && x.clear == 3 ? holds(rows.nounNear, true) : nil)
        return (isNear.map { _ in .near }, link != nil)
    }
    /// 걸린 말 뒤에 선 계획 · 바람(「12월에 A 해서 B 하기로 했다」)이 이 때에도 걸리는가 — 저절로 벌어진 일(「다쳐서 · 헤어져서」)과 그리움의 까닭(「이사해서 친구들이 보고 싶다」)은 이미 벌어졌고,
    ///   까닭일 수도 계획의 한 몫일 수도 있으면(「이사해서 여기서 살기로 했다」) 모르는 것이다. 함께 정한 일(「만나서 여행 가기로 했다」)은 앞날이다.
    ///   그리움과 글자가 같은 바람(「섬에 가서 고래가 보고 싶다」)은 까닭이 서지 않아 모르는 것이다.
    private func after(_ x: Stand, _ text: String, in c: Clause) -> Booking {
        let deed = c.word(x.verb - 1) + " " + c.word(x.verb)
        let isCause = Rx.has(deed, p.causeLink), misses = Rx.has(text, p.missing)
        if Rx.has(deed, p.befell) || isCause && misses { return .done }
        return isCause || misses ? .near : .ahead
    }
    /// 「부터」 뒤의 글이 지금까지이거나 지금 하고 있는 일인가 — 마디가 너무 길면 아니다.
    private func isOngoing(after m: Mention, in c: Clause) -> Bool {
        guard c.own.upperBound - m.hi <= SpanReader.tailReach else { return false }
        let after = c.after(m)
        if let end = Rx.groups(Rx.strip(after), p.fromUntil)?.first { return words.nowWords.contains(end) }
        return Rx.has(after.trimmingCharacters(in: .punctuationCharacters.union(.whitespaces)), p.ongoing)
    }
    /// 일 뒤의 글이 그 일에서 센 지난 일로 이어지는가(「1월 1일에 예약했다. 그리고 두 달 뒤에 취직했다」).
    private func leadsOn(_ after: ArraySlice<Character>) -> Bool {
        let text = String(after.prefix(SpanReader.tailReach))
        guard words.may("stepAfter", text), let step = Rx.first(text, p.stepAfter) else { return false }
        return linkedTail(text[step.range.upperBound...]) == .past
    }

    /// 다른 때 없이 계절만 말한 글(「봄에 이사했다」)의 읽음 — 갈래를 받은 지난 일 · 모름의 글에서만 본다(앞일은 `hit` 이 처음부터 읽는다). 계절이 이름씨에 딸렸거나(「여름에 산 차를 팔았다」)
    ///   어느 해의 것인지를 일로만 말한 문장(「닻을 내린 겨울 · 그물을 깁던 봄 · 중학교 여름 뱃놀이」)의 것이면 nil — 다른 문장의 계절은 읽는다.
    func loneSeason(_ raw: String, now: Date, context: SpokenReading.Context) -> SpokenReading? {
        guard year.isTold, !year.readsSeason, direction == .past, case let found = Rx.all(raw, p.loneSeason), !found.isEmpty else { return nil }
        let own = sentences(raw), place = { (r: Range<Int>) in own.end(while: { $0.upperBound <= r.lowerBound }) }
        let isStoried = { (r: Range<String.Index>) -> Bool in
            guard let lead = raw[..<r.lowerBound].suffix(SpanReader.originReach).split(separator: " ").last.map(String.init) else { return false }
            return Rx.has(lead, p.doneWord) || Rx.has(lead, p.storiedLead)
        }
        let spots = zip(found, SpanReader.offsets(raw, all: found)), storied = Set(spots.filter { isStoried($0.0) }.map { place($0.1) })
        let seasons = spots.map(\.1).filter { !storied.contains(place($0)) }
        guard !seasons.isEmpty else { return nil }
        var reader = self
        reader.year.readsSeason = true
        // 계절이 아닌 글자(「영화 봄 · 손주 돌봄」)와 일로만 말한 계절은 가리고 읽는다
        let other = SpanReader.offsets(raw, all: Rx.all(raw, p.seasonWord)).filter { r in !seasons.contains { $0.overlaps(r) } }
        var text = other.isEmpty ? raw : SpanReader.gapped(raw, other), said = reader.readOne(text, now: now, context: context)
        let isUnread = { (x: SpokenReading) -> Bool in if case .ask(let a) = x { a.reason == .noExpression } else { false } }
        // 길이로 말한 계절은 다른 때가 없을 때만 이 글의 때다 — 「겨울 내내 집에 있다가 봄에 이사했다」는 봄이다
        if isUnread(said), Rx.has(text, p.seasonLong) {
            text = atSeason(text)
            said = reader.readOne(text, now: now, context: context)
        }
        if isUnread(said) { return nil }
        // 이어 말한 계절(「봄과 가을에」)의 앞 것은 뒤의 것이 이 글의 때일 때만 함께 읽는다 — 「봄과 가을에 타던 배를 여름에 팔았다」는 여름이다
        guard case .span(let s) = said, let last = Rx.groups(text, p.seasonsJoined)?.last, s.phrase.contains(last) else { return said }
        return reader.readOne(seasonsApart(text), now: now, context: context)
    }
    /// 계절의 길이로 말한 때(「겨울 내내 · 여름 동안」)를 그 계절에 한 일(「겨울에」)로 적은 글.
    private func atSeason(_ s: String) -> String { Rx.replacing(s, p.seasonLong, with: "$1" + words.at) }
    /// 거기에 이어 말한 계절(「봄과 가을에」)도 하나씩 적은 글(「봄에, 가을에」).
    private func seasonsApart(_ s: String) -> String { Rx.replacing(atSeason(s), p.seasonsJoined, with: "$1" + words.at + ", ") }
    /// 해마다 되풀이한 때(「12월마다 · 여름마다」)를 가린 글 — 갈래를 받은 지난 일 · 모름의 글만이다. 해를 말한 것(「2085년 여름마다」)은 그 해의 때다.
    func withoutEvery(_ raw: String) -> String {
        guard year.isTold, direction == .past, words.may("everyTime", raw) else { return raw }
        let found = Rx.all(raw, p.everyTime).filter { !Rx.has(String(raw[..<$0.lowerBound].suffix(SpanReader.originReach)), p.yearBefore) }
        return SpanReader.gapped(raw, SpanReader.offsets(raw, all: found))
    }
    /// 다른 문장의 해에 이어 읽은 달 · 계절이 아직 오지 않은 것이면 그 해의 자리(「올해는 힘들었다. 12월에 이사했다」 · 「봄에 이사했다. 올해도 건강하자」의 「올해」) — 벌어진 일이면 그 해의 것이 아니다.
    func strayYear(_ a: S, _ raw: String, now: Date) -> [Range<Int>]? {
        guard year.way == .begun, !a.bare, a.parts.count > 1, a.from > d(now) else { return nil }
        let chars = Array(raw), dated = a.parts.last { Rx.has(String(chars[$0]), p.anyMonth + "|" + p.seasonWord) } ?? a.parts[a.parts.count - 1]
        guard let own = sentences(raw).first(where: { $0.contains(dated.lowerBound) }) else { return nil }
        let out = a.parts.filter { !own.contains($0.lowerBound) }
        return out.isEmpty ? nil : out
    }
}
