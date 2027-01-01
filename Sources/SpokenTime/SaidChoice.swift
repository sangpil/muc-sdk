import Foundation
import SpokenBase

// 때가 둘 이상일 때 하나를 고른다 — 문장마다 맡은 일(`SaidRoles.swift`)을 정한 뒤다.
//   1. 풀이말의 때가 먼저다. 이름씨에 딸린 때 · 견준 때 · 옮긴 말의 때 · 말에 오른 날은 물러난다.
//   2. 토씨 없이 이름씨 앞에 선 때(「작년 사진을」)는 같은 풀이말에 다른 때가 걸렸거나 함께 일어난 일(「어제 밥 먹을 때」)의 때가 앞에 섰으면 이름씨의 때다. 날 낱말(「어제」)은 앞에 다른 날이 섰을 때만 물러난다.
//   3. 이어진 일이 여럿이면 뒤의 일이다. 해 없이 말한 달 · 계절은 앞의 일 뒤로 처음 오는 것이다(「2085년 3월에 심어서 8월에」 = 2085년 8월 · 「2085년 봄에 계약했고 다음 봄에」 = 2086년 봄).
//   4. 한 풀이말에 겹치지 않는 두 때가 걸리면 고르지 않고 둘을 후보로 묻는다.
//   5. 지난 일을 읽으면 앞날의 때와 일어나지 않은 일(「가고 싶다 · 모인다 · 못 갔다」)의 때가, 앞일을 읽으면 지난 때와 지난 일의 때가 뒤로 물러난다. 지난 일이 하나도 없는 문장(「오늘은 바쁘고 3일 뒤에 만나자」)은 말한 그대로 뒤의 일이다.
//   6. 뒤의 일이 앞의 일보다 옛날이거나 꾸미는 때가 풀이말의 때보다 뒤면(「작년에 동무가 그저께 산 옷을 입었다」) 어느 것이 이 글의 일인지 몰라 묻는다.
//   다른 문장의 두 때는 문장마다 하나씩 고른 뒤 읽는 차례(`pick`)가 하나를 읽는다.

extension SpanReader {
    /// 문장 하나에서 고른 것 — 남길 때들 · 물을 때들 · 다시 읽지 않고 쓸 구간.
    enum Choice { case keep([Stand]), ask([Mention]), set(S) }

    /// 때가 둘 이상인 문장마다 하나를 고른 답 — 가린 것이 없으면 nil(읽는 차례가 읽는다). `order` = 읽는 차례로 뽑은 때들 · `unknown` = 기준 사건을 몰라 고르는 데 들지 않은 말의 자리.
    func chooseByRole(_ all: [Mention], order: [Mention], unknown: [Range<Int>], _ raw: String, now: Date, context: SpokenReading.Context) -> SpokenReading? {
        let chars = Array(raw), today = d(now)
        var gone: [Range<Int>] = [], open: [(times: [Mention], choice: Choice)] = [], left: [[Stand]] = []
        for own in sentences(raw) {
            let times = all.filter { own.contains($0.mask.last!.lowerBound) }
            guard !times.isEmpty else { continue }
            let rivals = rivals(times, raw)
            // 때답지 않은 때(「어제오늘내일 바쁘다」)뿐이면 고르지 않는다 — 읽는 차례의 것이다
            let choice = rivals.isEmpty ? .keep(times.map { Stand(time: $0, duty: .aside) }) : narrowed(choose(stands(rivals, in: Clause(chars, own, times: rivals)).map { faint($0, raw) }, today: today))
            guard case .keep(let kept) = choice else { open.append((times, choice)); continue }
            left.append(kept)
            // 표지 없는 나잇대는 다른 나잇대에 지지 않는다 — 읽는 차례의 것이다
            let bands = kept.contains { $0.time.s?.rule == "ageBand" }
            gone += times.filter { m in !kept.contains { $0.time.lo == m.lo || $0.inner?.lo == m.lo } && !(bands && !marked(m, raw)) }.flatMap(\.mask)
        }
        // 일의 때를 또렷이 말한 문장이 따로 있으면 그렇지 않은 문장은 물러난다
        let ranks = left.map { $0.map { rank($0, today: today) }.min() ?? 3 }, least = open.isEmpty ? ranks.min() ?? 0 : 0
        for (kept, rank) in zip(left, ranks) where rank == 3 && least < 3 || rank == 2 && least == 0 { gone += kept.flatMap(\.mask) }
        // 고른 때가 모두 말끝과 어긋나면(「내일 산에 갔고 모레 바다에 갔다」) 그 문장에는 이 글의 때가 없다
        for kept in left where kept.allSatisfy({ isAstray($0, today: today) }) { gone += kept.flatMap(\.mask) }
        // 읽는 차례가 먼저 볼 때가 든 문장의 답이 이 글의 답이다
        let head = front(all.filter { m in !gone.contains { $0.overlaps(m.mask[0]) } }, order: order)
        if let head, let x = open.first(where: { $0.times.contains { $0.lo == head.lo } }) {
            switch x.choice {
            case .ask(let ms): return conflict(ms, all, raw, now: now)
            case .set(let s): return .span(finish(s))
            case .keep: break
            }
        }
        // 앞의 때를 이어 놓은 날은 그 때를 가리고 다시 읽을 수 없다
        if let head, head.merged, head.turn != nil, let s = head.s { return .span(finish(s)) }
        if !gone.isEmpty { return readOne(SpanReader.gapped(raw, gone + unknown), now: now, context: context, chosen: true) }
        return head.flatMap { m in m.merged ? m.s.map { .span(finish($0)) } : nil }
    }
    /// 다른 낱말에 붙은 때(「6월분 관리비」)는 풀이말의 때로 또렷하지 않다.
    private func faint(_ x: Stand, _ raw: String) -> Stand {
        var x = x
        if x.isDeed, !solid(x.time, raw) { x.clear = 0 }
        return x
    }
    /// 읽는 차례(`order` — 뽑은 차례)가 먼저 볼 때.
    func front(_ times: [Mention], order: [Mention]) -> Mention? {
        let turn = { (m: Mention) in (m.life ? SpanReader.most : 0) + (order.firstIndex { $0.lo <= m.lo && m.lo < $0.hi } ?? SpanReader.most) }
        return times.min { turn($0) < turn($1) }
    }
    /// 뺀 때인가(「어제 말고 · 3월은 아니고」) — 「대신」은 바로 뒤(`next`)에 다른 때가 섰을 때만이다(「어제 대신 오늘」).
    func isExcepted(_ m: Mention, before next: Int?, _ raw: String) -> Bool {
        Rx.has(SpanReader.slice(raw, m.hi..<(next ?? raw.count)) + (next == nil ? "" : SpanReader.gap), p.exceptTime)
    }
    /// 견줄 때들 — 다툴 만하지 않은 때(「두 살 어린 사촌 · 20대는」)와 뺀 때(「어제 말고 · 3월은 아니고」)는 다른 때가 없거나 그것과 겹칠 때만 본다.
    private func rivals(_ times: [Mention], _ raw: String) -> [Mention] {
        let out = times.filter { m in isExcepted(m, before: times.first { $0.lo >= m.hi }?.lo, raw) }, left = times.filter { m in !out.contains { $0.lo == m.lo } }
        let solid = left.filter { self.solid($0, raw) }
        // 앞의 때 뒤에서만 때가 되는 말(지난 일을 읽을 때의 「가을에」 · 「9일에」)만으로는 때가 아니다 — 뺀 때의 달을 이은 날(「8월 14일 말고 21일에」)은 때다
        guard solid.contains(where: { m in m.turn == nil || m.isWeekday || out.contains { $0.hi <= m.lo } }) else { return [] }
        // 날을 모르는 요일만으로는 다른 때(「어제저녁 · 두 살 어린 사촌」)를 가리지 않는다 — 맡은 일로 가른다
        if solid.allSatisfy(\.isWeekday) { return left }
        return times.filter { m in solid.contains { $0.lo == m.lo || marked(m, raw) && !(apart($0, m) ?? true) } }
    }

    /// 고른 때에 딸린 작은 때까지 본 것 — 그 안에 하나뿐이면 그때고(「5년 전에, 3월에」), 어느 해인지 모르면(「중학교 때, 6월에」) 큰 때만 남긴다. 거리에 딸린 계절은 함께 읽어 큰 때를 흐리게만 한다.
    private func narrowed(_ choice: Choice) -> Choice {
        guard case .keep(var kept) = choice else { return choice }
        for i in kept.indices {
            guard let small = kept[i].inner, let b = small.s else { continue }
            let big = kept[i].time, all = big.s.map { big.merged ? [$0] : placements(b, in: $0) } ?? []
            if !big.life, b.rule.hasSuffix("season") || all.contains(where: { $0.from == b.from }) { continue }
            if kept.count == 1, var a = big.s, a.rule == "grade", b.from.m == 1, big.mask.last!.upperBound == big.hi {
                // 「때」 없이 이은 1월(「고3 1월」)은 그 학년도의 앞 1월인지 뒤 1월인지 몰라 둘을 묻는다
                a.from = D(a.from.y, 1, 1)
                return .ask(placements(b, in: a).map { Mention(s: $0, parts: small.parts, mask: small.mask, life: true) })
            }
            if kept.count == 1, all.count == 1 { return .set(all[0]) }
            kept[i].inner = nil
        }
        return .keep(kept)
    }

    /// 문장 하나의 때들에서 이 글의 일의 때를 고른다.
    func choose(_ given: [Stand], today: D) -> Choice {
        let off = { (x: Stand) in self.isOff(x, today: today) }
        // 홀로 선 요일은 그 일의 자리에 또렷이 섰을 때만 본다 — 「주말 농장 · 토요일에 산 책 · 월요일 아침이라」의 요일은 다른 때를 가리지 않고, 앞에 시작한 일의 요일(「작년부터 주말에 봉사한다」)은 되풀이다
        let stands = given.filter { x in !x.time.isWeekday || x.isDeed && !x.isPredicate && x.clear > 1 && !given.contains { $0.isSince && $0.verb == x.verb && $0.time.lo != x.time.lo } }
        // 날을 모르는 센 토막은 뒤의 일의 때가 아니면 이름씨의 때만 이긴다
        let known = stands.filter { !$0.time.isLost }, end = known.lazy.filter(\.isDeed).map(\.verb).max() ?? -1
        let trails = direction == .past && stands.contains { $0.time.source == .lost && $0.isDeed && $0.verb > end }
        let weighed = enclosed(weighed(!trails && known.contains { !$0.isNoun && !off($0) } ? known : stands, today: today), today: today)
        // 앞의 일 뒤에 놓을 수 있는 달은 채운 해를 쓰지 않는다
        let sure = weighed.filter { x in !isLoose(x, today: today) || x.isDeed && isOpen(x) && placed(x, after: weighed, today: today) != nil }, all = sure.isEmpty ? weighed : sure
        // 채운 해가 틀린 달이나 앞의 일에서 놓지 못한 작은 때가 그 일의 때면(앞일을 읽을 때 「작년 사진을 3월에 찾았다」 · 「작년 봄에 산 옷을 가을에 버렸다」) 이름씨의 때를 대신 내지 않는다
        if all.allSatisfy({ $0.isNoun && $0.time.s != nil }), let deed = weighed.first(where: { $0.isDeed && $0.clear == 3 && (direction == .future || $0.time.turn != nil) }) { return .ask(all.map(\.time) + [deed.time]) }
        // 뒤의 일의 작은 때를 놓을 자리를 모르면(「3년 전에 이사했고 가을에 취직했다」) 앞의 일의 때도 대신 내지 않는다
        if let deed = weighed.last(where: { $0.isDeed && $0.clear == 3 }), deed.time.turn != nil, !all.contains(where: { $0.time.lo == deed.time.lo }), let known = all.last(where: { !$0.isNoun && isBefore($0, deed) }) { return .ask([known.time, deed.time]) }
        let happened = { (x: Stand) in switch x.tense { case .past, .open: true; default: false } }
        let said = { (x: Stand) in !x.isDeed && !x.isNoun }
        let tiers: [(Stand) -> Bool] = direction == .past
            ? [{ $0.isDeed && !off($0) && happened($0) }, { $0.isDeed && !off($0) }, { $0.isDeed && $0.tense != .past }, { $0.isNoun && !$0.isComing && !off($0) }, { said($0) && !off($0) }]
            : [{ $0.isDeed && !off($0) && $0.tense != .past }, { said($0) && !off($0) }, { $0.isComing && !off($0) }, { $0.isDeed }, { $0.isNoun && !off($0) }, { $0.isDone }]
        for (i, tier) in ((isAhead(all.filter(\.isDeed), today: today) ? [\.isDeed] : []) + tiers).enumerated() {
            // 한 일과 하지 못한 일(「내일은 가고 모레는 못 간다」)이 나란하면 한 일이 먼저다 — 한 일의 때가 홀로 선 요일뿐이면(「토요일이 시험인데 어제 공부를 못 했다」) 뒤의 일이다
            let fits = all.filter(tier), acted = fits.filter { !$0.isUndone }, found = acted.allSatisfy(\.time.isWeekday) ? fits : acted
            guard let last = found.max(by: { ($0.verb, $0.time.lo) < ($1.verb, $1.time.lo) }) else { continue }
            guard last.isDeed else { return single(found) }
            return pickDeed(last, found, all, after: weighed, today: today, first: i == 0)
        }
        return .keep(all)
    }
    /// 지난 일을 읽는데 풀이말의 때들이 모두 앞일(「오늘은 바쁘고 3일 뒤에 만나자」)인가 — 지난 일도, 해를 말한 지난 때도 없고 풀이말이 둘 이상이다.
    ///   지금이 든 주를 함께 말했으면(「이번 주 내내 야근해서 주말엔 잘 거야」) 홀로 선 요일은 그 주의 것이라 뒤의 일이 따로 없다.
    private func isAhead(_ deeds: [Stand], today: D) -> Bool {
        let week = DateMath.whole(today, .week), thisWeek = deeds.contains { $0.time.s.map { ($0.from, $0.to) == week } ?? false }
        return direction == .past && Set(deeds.map(\.verb)).count > 1 && deeds.allSatisfy { x in
            switch x.tense { case .past, .open: false; default: x.time.s.map { $0.bare || $0.to >= today } ?? (x.time.isWeekday && !thisWeek) }
        }
    }
    /// 다른 문장의 때와 견줄 때의 차례 — 0 방향과 말끝이 맞는 일의 때 · 1 방향만 맞는 일의 때 · 2 방향에 어긋난 일의 때 · 3 들은 일 · 옮긴 말 · 이름씨의 때.
    private func rank(_ x: Stand, today: D) -> Int {
        guard x.isDeed, !x.heard, x.clear > 0 else { return 3 }
        guard !isOff(x, today: today) else { return 2 }
        return x.clear > 1 && (direction == .past ? x.tense == .past : x.tense != .past) ? 0 : 1
    }
    /// 값이 그 일의 때가 아닌가 — 지난 일의 상한(「일주일 안에 돌아왔다」)은 지금에서 세지 않고, 해 없는 달은 방향에 어긋난 일에 걸리면(앞일을 읽을 때 「3월에 찍은 필름」 · 지난 일을 읽을 때 「12월 여행을 예약했다」) 채운 해가 틀린다. 지난 일에 걸린 앞날의 연대(앞일을 읽을 때 「30년대에 찍은 사진」)도 채운 세기가 틀린다. 지난 일을 읽을 때 해 없는 계절은 채울 해가 없다.
    ///   벌어진 일의 해 없는 달은 이미 시작한 것이라 앞날의 일을 꾸미는 말(「12월에 갈 여행」)에 딸렸을 때만 틀리고, 잡아 둔 일의 때는 틀리지 않는다.
    private func isLoose(_ x: Stand, today: D) -> Bool {
        guard let s = x.time.s else { return false }
        if s.bound && x.tense == .past || x.time.turn != nil { return true }
        guard direction == .future else {
            guard !s.arranged else { return false }
            return s.bare && x.isComing && (year.way != .begun || x.clear == 3) || isSeason(s) && !(year.readsSeason && !x.isNoun)
        }
        return (s.bare || s.decade && s.from > today) && (x.isDone || x.isDeed && x.tense == .past)
    }
    /// 방향에 어긋난 때인가 — 날을 낼 수 없는 거리(「며칠 전」)도 지난 때다. 홀로 선 요일의 앞뒤는 말끝이 정한다.
    private func isOff(_ x: Stand, today: D) -> Bool {
        if x.time.isWeekday {
            return switch x.tense { case .past: direction == .future; case .open: false; default: direction == .past }
        }
        guard let s = x.time.s else { return direction == .future && !x.time.needsBirth }
        return misses(s, today: today) && !isSpelled(x) && !x.paired
    }
    /// 지난 일을 읽는데 앞날이거나 앞일을 읽는데 지난 때인가 — 해를 채운 달은 어긋나지 않는다.
    private func misses(_ s: S, today: D) -> Bool { !s.bare && !s.arranged && (direction == .past ? s.from > today : s.from < today && s.to <= today) }
    /// 지난 일의 해를 밝혀 말했는가(「2085년에 옮겼다」) — 앞날이어도 말한 그대로다.
    private func isSpelled(_ x: Stand) -> Bool {
        guard direction == .past, x.isDeed, x.clear == 3, let s = x.time.s, !s.bare, s.rule.hasPrefix("absolute") else { return false }
        return !words.monthShift.future.contains { s.phrase.hasPrefix($0) }
    }
    /// 말끝과 어긋난 때인가 — 지난 풀이말에 앞날이, 앞일에 지난 때가 걸렸다. 연대는 방향이 세기를 정하니 어긋나지 않는다.
    private func strays(_ x: Stand, today: D) -> Bool {
        guard let s = x.time.s, !s.bare, !s.arranged, !s.decade else { return false }
        return switch x.tense {
        case .past: s.from > today && !isSpelled(x)
        case .ahead, .present: s.to < today
        case .planned, .open: false
        }
    }

    /// 풀이말의 때가 없을 때 — 하나면 그것 · 겹치지 않는 둘이면 묻는다.
    private func single(_ found: [Stand]) -> Choice {
        let times = found.map(\.time), torn = times.filter { a in times.contains { apart(a, $0) ?? false } }
        return torn.isEmpty ? .keep(found) : .ask(torn)
    }

    /// 풀이말의 때들 `found` 가운데 뒤의 일 `last` — `before` = 해 없는 때를 놓을 앞의 일이 든 것들 · `first` = 방향과 말끝이 모두 맞는 때들.
    private func pickDeed(_ last: Stand, _ found: [Stand], _ all: [Stand], after before: [Stand], today: D, first: Bool) -> Choice {
        // 고른 때와 겹치는 때는 방향에 어긋나도 함께 둔다(「올해 말에 오는 12월에 심는다」)
        let same = all.filter { x in x.isDeed && x.verb == last.verb && (found.contains { $0.time.lo == x.time.lo } || !(apart(x.time, last.time) ?? true)) }
        if let rival = same.first(where: { disputes($0.time, last.time) })?.time { return .ask([rival] + same.map(\.time).filter { $0.lo != rival.lo && disputes($0, rival) }) }
        // 상한(「2년 안에 5월에」)은 함께 말한 때를 가리지 않는다
        if let free = same.first(where: { $0.time.s.map { !$0.bound } ?? false }), same.contains(where: { $0.time.s?.bound ?? false }) { return .keep(same.filter { !($0.time.s?.bound ?? false) || $0.time.lo == free.time.lo }) }
        guard let s = last.time.s else { return .keep(same) }
        // 이름씨 앞에 선 때가 더 또렷한 때의 일을 지나 걸렸으면(「작년 친구를 3년 전에 헤어진 뒤 만났다」) 그 이름씨의 때일 수 있다
        let nearer = { (x: Stand) in x.verb < last.verb && x.time.lo > last.time.lo && x.clear > last.clear && self.disputes(x.time, last.time) }
        if first, last.clear < 2, let x = found.last(where: nearer) { return .ask([last.time, x.time]) }
        let earlier = found.filter { isBefore($0, last) }, later = { (x: Stand) in x.time.s.map { $0.from > s.to } ?? false }
        let newer = { (x: Stand) in later(x) && !(x.time.s?.bare ?? false) }, isShort = { (x: Stand) in x.time.s.map { $0.to < $0.from.adding(.day, 7) } ?? false }
        // 토씨 없이 이름씨 앞에 선 때(「작년 사진을」)는 함께 일어난 일의 때가 앞에 섰으면(「어제 청소하다가 · 어제 밥 먹을 때」) 이름씨의 때다 — 때가 적힌 것이면 한 주일 안에 이은 앞의 일(「어제 퇴근하고」)에도 진다
        if first, direction == .past, last.clear < 2, let x = earlier.last(where: { ($0.beside || last.clear == 0 && isShort($0)) && (s.bare ? last.time.turn == nil || $0.beside : newer($0)) }) {
            return pickDeed(x, earlier.filter { $0.verb <= x.verb }, all, after: before, today: today, first: first)
        }
        if isOpen(last), let x = placed(last, after: before, today: today) { return x }
        guard first, direction == .past, !s.bare else { return .keep(same) }
        // 뒤의 일이 앞의 일보다 옛날이면 어느 것이 이 글의 일인지 모른다 — 때가 적힌 것 앞이면 해를 채운 달(「5월에 이사하고 작년 달력을 버렸다」)과도 다툰다
        if last.time.source != .counted(carried: true), let x = earlier.last(where: { newer($0) || last.clear == 0 && later($0) }) { return .ask([x.time, last.time]) }
        // 그 일보다 뒤의 때가 꾸민 이름씨(「작년에 [그저께 산] 옷을 입었다」)는 그 일에 있을 수 없다 — 그 이름씨가 글의 화제거나(「어제 본 영화는 작년에 개봉했다」) 들은 일이면 꾸미는 때의 일이 이 글의 일일 수 있다.
        // 토씨 없이 이름씨 앞에 선 때는 그 앞의 꾸미는 때와 함께 이름씨의 때일 수 있다
        let owned = { (x: Stand) in
            let ahead = x.time.lo < last.time.lo
            // 사건 뒤의 달(「결혼하고 5월에 작년 배를 팔았다」)은 말한 해가 아니라 다른 때에 진다
            return newer(x) && x.isNoun && last.time.isEvent || x.isDone && (newer(x) && (!ahead || last.clear < 2 || x.isTopic || last.heard) || last.clear == 0 && ahead && self.apart(x.time, last.time) ?? false)
        }
        guard !last.time.isCounted, let x = all.first(where: owned) else { return .keep(same) }
        return .ask([x.time, last.time].sorted { $0.lo < $1.lo })
    }
    /// 날 낱말이 그날이 아닌 요일과 함께 섰는가(「어제」와 「토요일」) — 날 낱말과 요일의 짝이 아니면 nil.
    func isOther(_ a: Mention, _ b: Mention) -> Bool? {
        guard let week = [a, b].first(where: \.isWeekday), let day = [a, b].first(where: isDayWord), case .week(let k, let days)? = week.turn else { return nil }
        return !(k..<k + days).contains(day.s!.from.weekday)
    }
    /// 다투는 두 때인가 — 겹치지 않는다. 해를 채운 달 · 계절은 해가 선 때와, 연대와 상한(「N년 안에」)은 무엇과도 다투지 않는다. 앞에 말한 때에서 센 때는 그 앞의 때와 이어진 일이다.
    ///   날 낱말은 그날이 아닌 요일(「어제 사진을 토요일에 봤다」)과 다툰다.
    private func disputes(_ a: Mention, _ b: Mention) -> Bool {
        if let other = isOther(a, b) { return other }
        guard let x = a.s, let y = b.s, a.lo != b.lo, (a.lo < b.lo ? b : a).source != .counted(carried: true) else { return false }
        return x.bare == y.bare && !x.decade && !y.decade && !x.bound && !y.bound && !SpanReader.meet(x, y)
    }
    /// 해 없이 말해 앞의 일 뒤에서 자리를 찾는 때인가.
    private func isOpen(_ x: Stand) -> Bool { x.time.turn != nil || x.time.s?.bare ?? false }
    /// 해 없이 말한 계절인가.
    private func isSeason(_ s: S?) -> Bool { s.map { $0.bare && $0.rule.hasSuffix("season") } ?? false }
    /// `x` 가 `last` 보다 앞에 말한 앞의 일인가.
    private func isBefore(_ x: Stand, _ last: Stand) -> Bool { x.verb < last.verb && x.time.lo < last.time.lo && x.clear > 0 }
    /// 해 없이 말한 때를 앞의 일의 때 뒤로 처음 오는 자리에 놓은 것 — 놓을 수 없으면 nil. 지난 일인데 그 자리가 아직 오지 않았으면 묻는다.
    private func placed(_ x: Stand, after all: [Stand], today: D) -> Choice? {
        guard let s = x.time.s else { return nil }
        // 앞일을 읽는데 앞에 말한 때가 모두 지났으면(「어제 산 빵을 30일에 먹을 거다」) 오늘 뒤로 처음 오는 그때다
        if direction == .future, x.time.merged, x.time.turn != nil, all.allSatisfy({ y in y.time.lo >= x.time.lo || y.time.s.map { $0.to < today } ?? false }) { return .set(s) }
        guard let last = all.last(where: { !$0.isNoun && !$0.isAside && isBefore($0, x) && ($0.time.s.map { !$0.bound } ?? $0.time.needsBirth) }) else { return nil }
        var known = last.time
        // 앞의 때도 해 없이 말했으면(「2085년 봄에 심고, 여름에 가꾸고, 가을에 거뒀다」) 그것부터 놓는다
        if known.s?.bare ?? false, let first = placed(last, after: all, today: today) {
            guard case .set(let s) = first else { return first }
            (known.s, known.merged) = (s, true)
        }
        guard let a = known.s else { return .keep([last]) }
        // 잡아 둔 일의 때는 지금에서 고른 것이라 지나간 앞의 일(「작년에 계약했고 5월에 이사하기로 했다」)에서 세지 않는다
        if s.arranged, a.to <= today { return nil }
        // 「9일에」는 앞에 말한 날의 달에서 찾는다 — 날까지 말하지 않았으면(「지난달에 냈는데 9일에 돌려받았다」) 어느 달인지 모른다. 아직 오지 않은 날이면 앞의 일보다 앞선 날을 후보로 내지 않는다
        if case .month? = x.time.turn {
            guard a.from == a.to, let next = next(x.time, after: known) else { return nil }
            return direction == .past && next.from > today ? .ask([known]) : .set(next)
        }
        // 해를 채운 때 뒤에는 앞일이거나(「3월에 심고 12월에 거둔다」) 계절 · 연말일 때만 놓는다 — 지난 달은 저마다 기준 해의 것이다
        guard !a.bare || direction == .future || x.time.turn != nil && a.from <= today else { return nil }
        // 여러 해에 걸친 때(「서른 살에 결혼하고 5월에 이사했다」) 뒤면 어느 해의 그달인지 모른다
        if a.to >= a.from.adding(.month, 13) { return .ask(Rx.has(s.phrase, p.nextNamed) ? [known] : [known, x.time]) }
        // 해만 밝힌 때 뒤의 「다음 5월」(「2033년에 배를 팔고 다음 5월에」)은 그 해의 것인지 이듬해의 것인지 모른다 — 지난 일인데 이듬해의 것이 아직 오지 않았으면 그 해의 것이다
        var start = known
        start.s?.to = a.from
        if isTold(known), a.to >= a.from.adding(.month, 6), Rx.has(s.phrase, p.nextNamed), let near = next(x.time, after: start), let far = next(x.time, after: known), near.from <= today || direction == .future {
            if direction == .past, far.from > today { return .set(near) }
            return .ask([near, far].map { Mention(s: $0, parts: x.time.parts, mask: x.time.mask, life: false, merged: true) })
        }
        guard let next = next(x.time, after: known) else { return nil }
        // 앞일(「작년엔 못 갔으니까 5월엔 갈래」)은 지난 일 뒤에 놓지 않는다
        if direction == .future, x.tense != .past, next.to < today { return nil }
        return direction == .past && a.from <= today && next.from > today ? .ask([known, x.time]) : .set(next)
    }
    /// 해 없이 말한 때 `x` 를 `known` 뒤로 처음 오는 자리에 놓은 것 — 해를 세기만 한 때(「4년 전에 팠고 5월에 또 팠다」) 뒤는 기준 해의 그달이라 nil.
    private func next(_ x: Mention, after known: Mention) -> S? {
        guard var a = known.s, let s = x.s else { return nil }
        // 해만 밝힌 때(「2033년에 심었고 5월에 거뒀다」)와 학년 · 사건은 그 처음에서 찾는다
        let wide = a.to >= a.from.adding(.month, 6), named = Rx.has(s.phrase, p.nextNamed)
        if wide, !known.life, !isTold(known) { return nil }
        if known.isEvent || wide && !named { a.to = a.from }
        // 「다음 봄」은 앞의 일이 든 때가 끝난 뒤의 봄이다
        if named { a.from = a.to.adding(.day, 1) }
        var out = SpanReader.next(s, x.turn ?? yearly(s), after: a)
        out?.rule = String(a.rule.prefix { $0 != "+" } + s.rule.drop { $0 != "+" })
        return out
    }

    /// 같은 풀이말에 걸린 때들을 가른 것 — 말끝과 어긋난 때와 덜 또렷한 때는 이름씨의 때가 된다.
    private func weighed(_ stands: [Stand], today: D) -> [Stand] {
        var out = stands
        for verb in Set(stands.lazy.filter(\.isDeed).map(\.verb)) {
            let g = stands.indices.filter { stands[$0].isDeed && stands[$0].verb == verb }
            guard g.count > 1 else { continue }
            let fit = g.filter { stands[$0].paired || !strays(stands[$0], today: today) }
            if !fit.isEmpty { for i in g where !fit.contains(i) { out[i].duty = .noun(stands[i].tense == .past ? .coming : .done) } }
            // 날 낱말은 앞에 다른 날이 섰을 때만 이름씨의 때로 본다
            let isDay = { (m: Mention) in m.s.map { $0.from == $0.to } ?? m.isWeekday }
            for i in fit where stands[i].clear == 2 && !fit.contains(where: { $0 < i && isDay(stands[$0].time) }) { out[i].clear = 3 }
            guard let top = fit.max(by: { out[$0].clear < out[$1].clear }) else { continue }
            for i in fit where out[i].clear < out[top].clear && yields(out[i], to: out[top].time) { out[i].duty = .noun(nil) }
        }
        return out
    }
    /// 같은 풀이말에 걸린 큰 때와 그 뒤의 해 없는 작은 때(「5년 전에 동무랑 3월에 옮겼다」)를 한 때로 묶은 것 — 작은 때는 큰 때에 딸린다. 이어 말한 둘(「3년 전 그리고 3월에」)은 한 때가 아니다.
    ///   이은 둘 가운데 뒤의 것이 해 없이 섰으면(「작년 3월과 5월에 갔다」) 앞의 때 뒤로 처음 오는 자리의 때다.
    private func enclosed(_ stands: [Stand], today: D) -> [Stand] {
        var out = stands
        // 지난 일로 이어 말한 「다음 봄」(「2085년 봄에 계약했고 다음 봄에 이사했다」)은 지금이 아니라 앞의 일에서 센다
        for i in out.indices where out[i].isDeed && out[i].tense == .past {
            guard let s = out[i].time.s, Rx.has(s.phrase, p.nextNamed), let known = stands.last(where: { !$0.isNoun && !$0.isAside && isBefore($0, out[i]) }), next(out[i].time, after: known.time) != nil else { continue }
            out[i].time.s?.bare = true
        }
        for small in stands where small.isDeed && isOpen(small) {
            guard let b = small.time.s else { continue }
            let ahead = { (x: Stand) in x.isDeed && x.verb == small.verb && x.time.lo < small.time.lo }
            if !small.paired, let big = out.firstIndex(where: { ahead($0) && $0.inner == nil && encloses($0.time, b) }) {
                out[big].inner = small.time
                out.removeAll { $0.time.lo == small.time.lo }
            } else if small.paired, let known = out.last(where: { ahead($0) && (isTold($0.time) || small.time.merged) }), let i = out.firstIndex(where: { $0.time.lo == small.time.lo }),
                      let s = next(small.time, after: known.time), direction == .future || s.from <= today {
                (out[i].time.s, out[i].time.merged, out[i].time.turn) = (s, true, nil)
            }
        }
        return out
    }
    /// 이름씨 앞에 선 때 `x` 가 또렷한 때 `clear` 에 지는가 — 겹치지 않거나 그 안에 또렷한 때가 든다. 홀로 선 요일은 앞에 말한 큰 때 안의 날이라(「작년 결혼식을 토요일에 했다」)
    ///   요일 뒤에 선 때(「토요일에 작년 여행 사진을 봤다」)와 때가 적힌 것의 때(「작년 사진을 토요일에 봤다」)만 진다.
    private func yields(_ x: Stand, to clear: Mention) -> Bool {
        if clear.isWeekday { return x.clear == 0 || clear.lo < x.time.lo }
        guard let a = x.time.s, let b = clear.s else { return true }
        return !SpanReader.meet(a, b) || a.from <= b.from && b.to <= a.to
    }

    /// 때가 하나뿐인데 말끝과 어긋나 이 글의 일의 때가 아닌가.
    func isAstray(_ m: Mention, _ raw: String, now: Date) -> Bool {
        let today = d(now)
        guard mayStray(m, today: today), let own = sentences(raw).first(where: { $0.contains(m.mask.last!.lowerBound) }),
              let x = stands([m], in: Clause(Array(raw), own, times: [m])).first else { return false }
        return isAstray(x, today: today)
    }
    /// 말끝과 어긋나 이 글의 일의 때가 아닌가 — 이름씨에 딸린 때(「내일 먹을 빵을 샀다」 · 「작년에 산 등을 내놓을 거야」)와 이름씨의 때일 수 있는 때, 풀이말이 그 때에 일어난 일을 말하는 때(「내일 이사했다」 · 「지난주에 이사할 거다」 — `isThen`)다.
    ///   옮긴 말과 하려는 일의 때, 말에 오른 앞날(「다음 주를 비워 뒀다」)은 말한 그대로다.
    private func isAstray(_ x: Stand, today: D) -> Bool {
        guard mayStray(x.time, today: today), !x.isTold else { return false }
        return x.isNoun && isLoose(x, today: today) || (x.isNoun || x.isDeed && x.clear < 3 || x.isThen) && strays(x, today: today)
    }
    /// 말끝과 견줄 때인가 — 읽는 방향에 어긋났거나 해를 채웠다.
    private func mayStray(_ m: Mention, today: D) -> Bool { !m.life && m.s.map { $0.bare || misses($0, today: today) } ?? false }
}
