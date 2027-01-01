import Foundation
import SpokenBase

// 때가 둘 — 한 글에 선 때 표현을 하나씩 뽑는다(맞은 자리를 가리며 같은 읽기 손을 다시 부른다).
//   말 고침   : 두 때 사이에 정정 표지(아니 · 아니다 · 아니라 · 정정할게 …)가 서면 앞 것을 가린다(`corrected` — 문장을 읽기 전에).
//   고름      : 「A였나 B였나 · A 아니면 B · A나 B」 — 맞닿거나 겹치면 합친 구간(흐림) · 떨어지면 묻기 `conflict`. 나잇대의 「A에서 B 사이 · A~B」는 A 의 처음 … B 의 끝(나이는 `age` 가 읽는다).
//     제 해를 저마다 말한 고름은 고름 말에서 갈라 읽는다(`chosen` — 말한 차례 · 방향과 상관없이) · 달력 물결은 「A부터 B까지」(`tilde`).
//   견줌      : 때에 붙은 「보다 · 에 비해 · 와 비교하면」 앞의 때는 가린다(`compared` — 문장을 읽기 전에).
//   그 밖의 둘: 때마다 맡은 일을 정하고(`SaidRoles.swift`) 이 글의 일의 때를 고른다(`SaidChoice.swift`). 고를 수 없으면 묻는다(`conflict` + 후보 · 문장에 나온 차례).
//   날을 낼 수 없는 때(「며칠 전에」 · 날을 모르는 센 토막 · 홀로 선 요일 「금요일에」)도 때다 — 그 일의 때면 앞에 선 이름씨의 때를 대신 내지 않고 묻는다.
//   해 없는 계절(지난 일을 읽을 때)과 달 없이 말한 날 · 연말은 앞의 일 뒤에 섰을 때만 때다(`later`).
//   「결혼하고 나서 · 결혼 전」은 그 뒤 · 앞 전부와 겹치는 것으로 본다(`S.reach`).

extension SpanReader {
    /// 문장에 선 때 표현 하나 — `s` 가 없으면 생년 · 기준 사건이 있어야 정하는 때(자리만 안다).
    struct Mention {
        var s: S?
        var parts: [Range<Int>]
        /// 가릴 자리 — 맞은 자리(생년 · 기준 사건으로 읽은 때는 바로 뒤 「때」까지).
        var mask: [Range<Int>]
        let life: Bool
        /// 생년을 알아야 정하는 때인가(나이 · 학년 · 학교급).
        var needsBirth = false
        var source = Source.said
        /// 합친 것(고름 · 사이) — 다시 읽지 않고 이 구간을 쓴다.
        var merged = false
        /// 앞에 말한 때 뒤에서만 때가 되는 말(「9일에 · 연말에 · 가을에」)이 되돌아오는 차례.
        var turn: Turn?
        /// 때의 출처 — 말한 그대로 · 앞의 일에서 센 때(`carried` = 그 일의 때를 이 글에 말했다) · 날을 모르는 센 토막 · 풀이말이 된 길이(「판 지 두 해 됐다」) · 어느 주인지 모르는 요일 · 주말.
        enum Source: Equatable { case said, counted(carried: Bool), lost, length, weekday }
        var isCounted: Bool { if case .counted = source { true } else { false } }
        var isLost: Bool { source == .lost || source == .length }
        var isWeekday: Bool { source == .weekday }
        /// 기록의 사건에서 센 때인가(「결혼하고 · 수능 끝나고」).
        var isEvent: Bool { life && s?.rule == "lifeEvent" }
        var lo: Int { parts.first!.lowerBound }
        var hi: Int { parts.last!.upperBound }
    }

    // ── 글자 자리
    static func offsets(_ s: String, _ r: Range<String.Index>) -> Range<Int> { DayReader.at(r, in: s) }
    /// 자리 범위들을 빈칸으로(자리 수는 그대로 — 빈칸을 뺀 글에서는 둘레가 붙는다).
    static func blank(_ raw: String, _ rs: [Range<Int>]) -> String {
        var c = Array(raw)
        for r in rs { for i in r { c[i] = " " } }
        return String(c)
    }
    /// 가름 글자 — 가린 토막의 자리(빈칸을 뺀 글에서도 둘레의 수 · 낱말이 붙지 않게 · 낸 `phrase` 에서는 뺀다).
    static let gap = "|"
    /// 낱말 끝의 수 글자(「동생이 · 회사」)와 뒤의 「십」 사이 빈칸 하나를 가름 글자로(글자 수 그대로).
    static func splitSino(_ s: String, _ p: Words.Patterns) -> String { Rx.replacing(s, p.splitSino, with: "$1" + gap) }
    /// 맞은 토막을 같은 글자 수의 가름 글자로.
    static func blanked(_ s: String, _ pattern: String) -> String {
        var out = s
        for r in Rx.all(s, pattern).reversed() { out.replaceSubrange(r, with: String(repeating: gap, count: s[r].count)) }
        return out
    }
    /// 끝 네 글자에 받침 ㅆ 이 있다 — 지난 일을 말하는 풀이말이다(이름씨에는 서지 않는다). 「있 · 겠」(U+C788 · U+ACA0)은 세지 않는다 — 「재미있게」는 지난 꼴이 아니다.
    static func pastPredicate(_ word: String) -> Bool {
        word.unicodeScalars.suffix(4).contains { Hangul.final(Character($0)) == 20 && $0.value != 0xC788 && $0.value != 0xACA0 }
    }
    /// 자리 범위들을 가른 글 — 범위마다 첫 자리는 가름 글자 · 나머지는 빈칸(자리 수는 그대로).
    static func gapped(_ raw: String, _ rs: [Range<Int>]) -> String {
        var c = Array(raw)
        for r in rs where !r.isEmpty {
            for i in r { c[i] = " " }
            c[r.lowerBound] = Character(gap)
        }
        return String(c)
    }
    /// 겹치거나 닿은 범위를 이은 것(앞에서부터).
    static func joined(_ rs: [Range<Int>]) -> [Range<Int>] {
        var out: [Range<Int>] = []
        for r in rs.sorted(by: { ($0.lowerBound, $0.upperBound) < ($1.lowerBound, $1.upperBound) }) {
            if let last = out.last, r.lowerBound <= last.upperBound { out[out.count - 1] = last.lowerBound..<max(last.upperBound, r.upperBound) } else { out.append(r) }
        }
        return out
    }
    /// 자리 범위들의 글(빈칸을 뺀다) — 맞은 토막.
    static func text(_ raw: String, _ rs: [Range<Int>]) -> String {
        let c = Array(raw)
        return Rx.strip(joined(rs).map { String(c[$0]) }.joined())
    }
    static func slice(_ raw: String, _ r: Range<Int>) -> String { let c = Array(raw); return String(c[r.clamped(to: 0..<c.count)]) }

    /// 글의 문장들 — 끝 표지로 가른다(수 뒤 마침표는 아니다).
    func sentences(_ raw: String) -> [Range<Int>] {
        var out: [Range<Int>] = [], lo = 0
        for end in SpanReader.ends(raw, Rx.all(raw, p.sentenceEnd)) + [raw.count] where end > lo { out.append(lo..<end); lo = end }
        return out
    }
    /// 앞에서부터 선 자리들의 끝(글자 수) — 앞자리에서 이어 세어 글을 한 번만 지난다.
    static func ends(_ s: String, _ rs: [Range<String.Index>]) -> [Int] {
        var at = s.startIndex, n = 0
        return rs.map { r in
            n += s.distance(from: at, to: r.upperBound)
            at = r.upperBound
            return n
        }
    }

    // ── 때 표현 뽑기
    /// 글에 선 때 표현들 — 읽는 차례로 뽑고(앞 것을 가리며 다시 읽는다) 나온 차례로 낸다. 첫 뽑음이 읽는 손(`pick`)이 고르는 때다(`first`).
    func mentions(_ raw: String, now: Date, context: SpokenReading.Context) -> [Mention] { draw(raw, now: now, context: context).list }
    /// 뽑은 것 — 첫 생년 · 기준 사건의 때 · 그것을 지운 나머지의 첫 절대 · 상대(`pick` 이 다시 읽지 않게).
    struct Drawn {
        var list: [Mention]
        var life: Life?
        var rest: S?
    }
    func draw(_ raw: String, now: Date, context: SpokenReading.Context) -> Drawn {
        var out: [Mention] = []
        var body = raw
        var hit: Life?, seen = false
        let take = { (x: Life, t: String, first: Bool) in
            let reach = self.lifeReach(x, raw: body, t: t)
            switch x {
            case .span(let s, let r): out.append(Mention(s: s, parts: [SpanReader.offsets(body, SpanReader.unstripped(body, r, in: t))], mask: [reach], life: true, source: self.source(t[r])))
            case .ask(let why, _, _, let r): out.append(Mention(s: nil, parts: [reach], mask: [reach], life: true, needsBirth: why == .needsBirth, source: self.source(t[r])))
            }
            body = first ? SpanReader.blank(body, [reach]) : SpanReader.gapped(body, [reach])
        }
        let life = { (first: Bool) -> Bool in
            let t = Rx.strip(body)
            let found = self.lifeRead(t, raw: body, context)
            if !seen { seen = true; hit = found }
            guard let x = found else { return false }
            take(x, t, first)
            return true
        }
        _ = life(true)
        // 달이 붙은 학년이 이어 서면(「고3 때 5월이었나 고2 때 5월이었나」) 그 달을 먼저 묶는다
        while !out.isEmpty, out.count < SpanReader.most, case let t = Rx.strip(body), let x = lifeRead(t, raw: body, context), gradeMonthOf(x, in: t) { take(x, t, true) }
        var rest: S?
        for k in 0..<SpanReader.most {
            let found = absRel(body, now: now)
            if k == 0 { rest = found }
            guard let s = found, !s.parts.isEmpty else { break }
            out.append(Mention(s: s, parts: s.parts, mask: s.parts, life: false))
            body = SpanReader.gapped(body, s.parts)
        }
        for _ in 0..<SpanReader.most where out.contains(where: \.life) { if !life(false) { break } }
        return Drawn(list: out.filter { x in !out.contains { isInside(x, $0) } }, life: hit, rest: rest)
    }
    /// 때 `m` 의 자리 안에 선 때인가 — 흩어진 토막 사이의 해 없는 큰 때(「작년 여름에, 7월 3일에」의 여름)나, 밝힌 해와 달 사이에 되말한 학년 · 나이(「2068년 고3 1월」)는 다른 때가 아니다.
    private func isInside(_ x: Mention, _ m: Mention) -> Bool {
        if x.life {
            guard !m.life, !x.isEvent, !x.isCounted, x.needsBirth || x.s != nil, isTold(m) else { return false }
            let near = { (a: Int, b: Int) in a <= b && b <= a + 1 }
            return m.parts.contains { $0.lowerBound < x.lo && x.hi < $0.upperBound } || zip(m.parts, m.parts.dropFirst()).contains { near($0.upperBound, x.lo) && near(x.mask.last!.upperBound, $1.lowerBound) }
        }
        guard m.parts.count > 1, m.parts[0].upperBound <= x.lo, x.hi <= m.parts.last!.lowerBound, let a = m.s, let b = x.s, b.bare else { return false }
        return b.from.adding(.year, a.from.y - b.from.y) <= a.from && a.to <= b.to.adding(.year, a.from.y - b.from.y)
    }
    /// 한 글에서 뽑는 때의 상한 · 앞의 때에서 세는 거리의 상한.
    static let most = 6, mostSteps = 24

    /// 흩어진 토막 사이에 다른 때가 끼면(「작년 … 올해 3월」) 그 자리에서 갈라 따로 뽑는다.
    func separated(_ ms: [Mention], _ raw: String, now: Date, context: SpokenReading.Context, depth: Int = 0) -> [Mention] {
        guard let cut = seam(ms.filter { $0.s != nil }, raw), depth < 2 else { return ms.sorted { $0.lo < $1.lo } }
        let found = [SpanReader.gapped(raw, [cut..<raw.count]), SpanReader.gapped(raw, [0..<cut])].flatMap { half in
            separated(mentions(half, now: now, context: context).filter { $0.s != nil }, half, now: now, context: context, depth: depth + 1)
        }
        // 날을 모르는 때(「며칠 전에」)도 그 일의 때로 남는다
        return (found + ms.filter { m in m.s == nil && !found.contains { $0.mask.contains { $0.overlaps(m.mask[0]) } } }).sorted { $0.lo < $1.lo }
    }
    /// 한 때로 뽑혔지만 두 때인 것의 사이 — 뒤의 때가 시작하는 자리.
    private func seam(_ ms: [Mention], _ raw: String) -> Int? {
        let spread = ms.lazy.filter { !$0.life && $0.parts.count > 1 }
        // 해에 바로 붙은 계절(「작년 가을에」)은 그 해의 것이다
        let within = spread.compactMap { a in
            ms.first { b in b.lo >= a.parts[0].upperBound && b.hi <= a.parts.last!.lowerBound && !(b.lo <= a.parts[0].upperBound + 1 && b.s?.bare ?? false && Rx.has(b.s?.phrase ?? "", "^" + self.p.seasonWord)) }?.lo
        }.first
        // 앞 때 뒤에 선 작은 단위를 더 뒤의 해가 끌어간 것(「올해 3월 … 작년에」)은 뒤의 해에서 가른다
        let stolen = spread.compactMap { a in
            ms.contains { $0.hi <= a.lo } && Rx.has(SpanReader.text(raw, [a.parts.last!]), "^(?:" + p.yearWords + "|" + p.anyYear + ")") ? a.parts.last!.lowerBound : nil
        }.first
        // 사이에 꾸밈말이 서면(「작년에 산 차를 3월에 팔았다」) 두 토막은 한 때가 아니다 — 뒤의 때를 바로 꾸미면(「내년에 나올 5월」) 한 때다
        let described = { (r: Range<Int>) in self.modifier(SpanReader.slice(raw, r)).map { $0.said[($0.k + 1)...].joined().contains(where: \.isLetter) } ?? false }
        let modified = spread.compactMap { a in
            zip(a.parts, a.parts.dropFirst()).first { x, y in x.upperBound < y.lowerBound && described(x.upperBound..<y.lowerBound) }?.1.lowerBound
        }.first
        // 풀이말을 사이에 둔 해와 달(「작년 가을에 심었고 5월에 거뒀다」)은 두 일의 때다
        let linked = spread.compactMap { a in
            zip(a.parts, a.parts.dropFirst()).first { x, y in x.upperBound < y.lowerBound && SpanReader.afterParticle(SpanReader.slice(raw, x.upperBound..<y.lowerBound)).contains { self.closes($0) } }?.1.lowerBound
        }.first
        // 때가 적힌 것의 해(「작년 여름 사진을 3월에 찾았다」)와 뒤의 달도 한 때가 아니다
        let seasonless = { (r: Range<Int>) in Rx.replacing(SpanReader.slice(raw, r), self.p.seasonWord, with: "") }
        let labeled = spread.compactMap { a in
            zip(a.parts, a.parts.dropFirst()).first { x, y in x.upperBound < y.lowerBound && Rx.has(seasonless(x.upperBound..<y.lowerBound), self.p.agoThing) }?.1.lowerBound
        }.first
        // 저마다 제 수식이 붙은 해와 계절(「올겨울은 넘기고 내년 여름에」)도 한 때가 아니다 — 맞닿은 것(「작년 지난 5월에」)은 한 때다
        let own = { (r: Range<Int>) in Rx.first(SpanReader.slice(raw, r), self.p.ownSeason).map { r.lowerBound + SpanReader.offsets(SpanReader.slice(raw, r), $0.range).lowerBound } }
        let apart = { (r: Range<Int>) in SpanReader.afterParticle(seasonless(r)).contains { $0.contains(where: \.isLetter) } }
        let owned = spread.compactMap { a in
            zip(a.parts, a.parts.dropFirst()).lazy.compactMap { x, y in
                own(x.upperBound..<y.lowerBound).flatMap { apart(x.upperBound..<$0) ? $0 : nil } ?? own(0..<x.lowerBound).map { _ in y.lowerBound }
            }.first
        }.first
        // 밝힌 해와 달 사이에 기록의 사건이 서면(「2081년 결혼하고 5월에」) 달은 그 사건 뒤의 것이다
        let passed = ms.lazy.filter(\.isEvent).first { b in ms.contains { a in !a.life && a.parts.contains { $0.lowerBound < b.lo && b.hi < $0.upperBound } } }?.lo
        guard let found = within ?? passed ?? stolen ?? modified ?? linked ?? labeled ?? owned else { return nil }
        // 계절에 붙은 수식(「올가을 · 지난 겨울」)은 그 계절의 것이다
        return Rx.has(SpanReader.slice(raw, found..<raw.count), "^" + p.seasonWord) ? own(0..<found) ?? found : found
    }

    // ── 때가 둘
    /// 때가 둘일 때의 답 — nil 이면 읽는 차례(`pick`)가 하나를 읽는다. `chosen` = 이미 고르고 나머지를 가린 글이다.
    func twoTimes(_ raw: String, _ drawn: Drawn, now: Date, context: SpokenReading.Context, chosen isChosen: Bool = false) -> SpokenReading? {
        // 기준 사건을 몰라 값이 없는 때(「이사하고 · 결혼한 뒤」)는 그 일의 풀이말로만 본다
        let valued = drawn.list.filter { $0.s != nil }
        var said = drawn.list.filter { $0.s != nil || $0.needsBirth || $0.isCounted } + unread(raw, besides: drawn.list)
        guard said.count < SpanReader.most else { return nil }   // 때가 여섯 넘게 선 글은 가르지 않는다(길이에 비례하는 만큼만 일한다)
        said += loneDays(raw, besides: drawn.list + said)
        // 기준 사건을 몰라 고르는 데 들지 않는 말의 자리
        let unknown = drawn.list.filter { $0.s == nil && !$0.needsBirth && !$0.isCounted }.flatMap(\.mask)
        guard let first = valued.first(where: { !$0.life }) ?? valued.first else {
            return said.count > 1 && !isChosen ? chooseByRole(said.sorted { $0.lo < $1.lo }, order: said, unknown: unknown, raw, now: now, context: context) : nil
        }
        // 앞의 때와 고른 요일(「내일 아니면 화요일에」)은 그 때 곁의 날로 읽는다
        if said.contains(where: \.isWeekday), let at = choiceAfter(first, raw, now: now)?.2 { said.removeAll { $0.isWeekday && $0.lo == at } }
        // 흩어진 토막이 있거나 계절이 선 글만 고름 말에서 갈라 본다
        let pair = valued.contains { $0.parts.count > 1 } || Rx.has(raw, p.seasonWord) ? chosen(raw, now: now, context: context) : nil
        if valued.count == 1, pair == nil {
            if let x = ahead(first, raw, now: now) {
                // 날을 모르는 때가 함께 서면(「월요일 아니면 화요일에 산 책을 며칠 전에 받았다」) 그것과 견준다
                guard said.count > 1, let i = said.firstIndex(where: { $0.lo == first.lo }) else { return x.s.map { .span(finish($0)) } }
                said[i] = x
            } else if let own = sentences(raw).first(where: { $0.contains(first.lo) }), said.allSatisfy({ $0.lo == first.lo || !own.contains($0.lo) }), let x = choiceApart(first, raw, now: now) {
                return x
            }
        }
        if let pair, pair.count > 2, !zip(pair, pair.dropFirst()).contains(where: { a, b in SpanReader.touch(a.s!, b.s!) }) { return conflict(pair, pair, raw, now: now) }
        let ms = merged(pair ?? separated(said, raw, now: now, context: context), raw, now: now, context: context)
        if let split = ms.split { return split }
        let list = isChosen || pair != nil ? ms.list : ms.list + later(raw, besides: ms.list.filter { !$0.isWeekday }, now: now)
        guard list.count == 1, let m = list.first else {
            let order = pair ?? said
            guard !isChosen else { return front(list, order: order).flatMap { m in m.merged ? m.s.map { .span(finish($0)) } : nil } }
            return chooseByRole(list, order: order, unknown: unknown, raw, now: now, context: context)
        }
        if m.merged { return m.s.map { .span(finish($0)) } }
        return !isChosen && isAstray(m, raw, now: now) ? readOne(SpanReader.gapped(raw, m.mask), now: now, context: context) : nil
    }

    /// 앞의 때에 붙지 않은 해 없는 작은 때 — 지난 일을 읽을 때의 계절(「작년 봄에 심고 가을에 거뒀다」)과 「9일에 · 연말에」. 앞에 다른 때가 서야 때다.
    private func later(_ raw: String, besides ms: [Mention], now: Date) -> [Mention] {
        guard let first = ms.map(\.hi).min() else { return [] }
        var body = SpanReader.gapped(raw, [0..<first] + ms.flatMap(\.mask)), out: [Mention] = []
        // 앞의 때나 가린 토막(「다음 달」을 가린 뒤의 「5일에」)에 바로 붙은 것은 그것의 나머지다
        let free = { (at: Int) in at > first && !ms.contains { !$0.isEvent && $0.mask.last!.upperBound <= at && Rx.strip(SpanReader.slice(raw, $0.mask.last!.upperBound..<at)).isEmpty } && !Rx.strip(SpanReader.slice(raw, 0..<at)).hasSuffix(SpanReader.gap) }
        let reader = SpanReader(zone: day.zone, words: words, direction: .future)
        for _ in 0..<SpanReader.most * 2 where direction == .past && out.count < SpanReader.most {
            guard Rx.has(Rx.strip(body), p.season), let s = reader.absRel(body, now: now), s.bare, s.rule.hasSuffix("season"), let at = s.parts.first?.lowerBound else { break }
            if free(at) { out.append(Mention(s: s, parts: s.parts, mask: s.parts, life: false, turn: .year(s.from, s.to))) }
            body = SpanReader.gapped(body, s.parts)
        }
        // 날짜와 연말은 앞에 말한 때에서 놓은 날을 든다 — 놓지 못하면 때가 아니다. 지난 일인데 놓은 날이 아직 오지 않았으면 고르는 손이 묻는다
        for x in smallDates(body, now: now) where free(x.at) {
            guard let front = ms.last(where: { $0.hi <= x.at && !$0.life }), let known = front.s, var s = SpanReader.next(x.time, x.turn, after: onward(known, now: now)) else { continue }
            if isExcepted(front, before: x.at, raw) {
                // 해 없이 뺀 날이면 「8월 21일에」를 말한 것과 같다 — 뺀 날이 지났어도 남은 날은 올해의 것일 수 있다
                let own = known.bare ? absRel("\(known.from.m)" + words.monthUnit + " \(s.from.d)" + words.dayUnit, now: now) : s
                // 뺀 날보다 이른 날(「8월 28일 말고 5일에」)은 그 달의 것인지 다음 달의 것인지, 달을 뺐으면(「8월 말고 21일에」) 어느 달의 것인지, 지난 일인데 아직 오지 않은 날이면 어느 해의 것인지 모른다
                guard s.from.m == known.from.m, known.from == known.to, let own, direction == .future || own.from <= d(now) || !saysPast(SpanReader.slice(raw, (x.time.parts.last?.upperBound ?? x.at)..<raw.count)) else {
                    out.append(Mention(s: nil, parts: s.parts, mask: s.parts, life: false, source: .lost))
                    continue
                }
                (s.from, s.to) = (own.from, own.to)
            }
            out.append(Mention(s: s, parts: s.parts, mask: s.parts, life: false, merged: true, turn: x.turn))
        }
        return out
    }

    /// 지난 일을 읽는데 아직 오지 않은 자리에 놓인 해 없는 때(「8일에 받았다 · 12월에 옮겼다」) — 지금 앞의 마지막 그때다. 그런 때가 아니면 nil(갈래를 받은 글의 달은 `YearRule` 이 이미 골랐다).
    func lately(_ m: Mention, now: Date) -> S? {
        guard direction == .past, let s = m.s, s.from > d(now), m.turn != nil || s.bare && !year.isTold else { return nil }
        let turn = m.turn ?? yearly(s)
        var known = s
        known.from = if case .month = turn { d(now).adding(.month, -1) } else { d(now).adding(.year, -1) }
        known.to = known.from
        return SpanReader.next(s, turn, after: known)
    }
    /// 앞일이 뒤따르는 때 — 앞에 말한 때가 이미 지났으면(「지난달에 신청했고 3일에 간다」) 오늘이다.
    func onward(_ known: S, now: Date) -> S {
        guard direction == .future, case let today = d(now), known.to < today else { return known }
        var x = known
        (x.from, x.to) = (today, today)
        return x
    }

    /// 날을 낼 수 없는 거리(「며칠 전에 · 판 지 두 해 됐다」)와 센 토막의 자리 — 값은 없지만 그 일의 때는 따로 있다. 때가 적힌 것(「며칠 전 사진」)의 것은 아니다.
    private func unread(_ raw: String, besides ms: [Mention]) -> [Mention] {
        let ago = Rx.all(raw, p.agoUnread).prefix(SpanReader.most).filter { !Rx.has(String(raw[$0.upperBound...].prefix(SpanReader.tailReach)), p.agoThing) }.map { r in
            // 풀이말로 끝난 것은 그 낱말의 끝까지다
            raw[r].hasSuffix(words.before) ? (r, Mention.Source.said) : (r.lowerBound..<(raw[r.upperBound...].firstIndex { !$0.isLetter } ?? raw.endIndex), .length)
        }
        let found = ago + Rx.all(raw, SpanReader.lost).prefix(SpanReader.most).map { ($0, .lost) }
        return found.map { (SpanReader.offsets(raw, $0), $1) }.filter { r, _ in !ms.contains { $0.mask.contains { $0.overlaps(r) } } }
            .map { Mention(s: nil, parts: [$0], mask: [$0], life: false, source: $1) }
    }

    /// 어느 주인지 말하지 않은 요일 · 주말(「금요일에 · 주말엔」) — 날짜로 읽지 않지만 그 일의 때는 따로 있다. 되풀이(「토요일마다」)와 다른 때의 낱말(「지난주 금요일」)은 아니다.
    private func loneDays(_ raw: String, besides ms: [Mention]) -> [Mention] {
        guard words.may("loneDay", raw) else { return [] }
        let body = SpanReader.blanked(raw, p.habitTime)
        var out: [Mention] = [], at = body.startIndex
        while out.count < SpanReader.most, let m = Rx.next(body, p.loneDay, from: at) {
            at = m.range.upperBound
            let spot = SpanReader.offsets(body, m.range), day = m.g[0].flatMap { words.weekday[String(body[$0])] }
            guard !ms.contains(where: { $0.mask.contains { $0.overlaps(spot) } }) else { continue }
            out.append(Mention(s: nil, parts: [spot], mask: [spot], life: false, source: .weekday, turn: SpanReader.weekly(day)))
        }
        return out
    }

    /// 맞닿거나 겹치는가.
    static func touch(_ a: S, _ b: S) -> Bool {
        let (early, late) = a.from <= b.from ? (a, b) : (b, a)
        return late.from <= early.to.adding(.day, 1)
    }
    /// 겹치는가 — 「뒤 · 앞」은 말이 닿는 폭으로.
    static func meet(_ a: S, _ b: S) -> Bool {
        let x = a.reach ?? a.from...a.to, y = b.reach ?? b.from...b.to
        return x.overlaps(y)
    }

    /// 다툴 만한 때인가 — 낱말의 처음에서 시작해 토씨 · 낱말 끝에서 끝난 것만(빈칸을 뺀 글에서 이웃 낱말에 걸친 「월세 살았다」 · 「3년 후배」는 때가 아니다) ·
    /// 견주는 때(「작년보다」)도 아니다 · 나이 · 학년 · 나잇대는 때 표지나 바로 붙은 달(「서른 살 3월에」)과 함께일 때만(「두 살 어린 사촌」 · 「고3 사촌」은 사건의 때가 아니다).
    func solid(_ m: Mention, _ raw: String) -> Bool {
        let c = Array(raw)
        if m.lo > 0, c[m.lo - 1].isLetter { return false }
        let after = SpanReader.slice(raw, m.hi..<raw.count)
        guard Rx.has(after, p.timeEnd) || Rx.has(after, p.timeCompound), !Rx.has(after, p.comparing) else { return false }
        if m.life, Rx.has(after, p.innerMonth) { return true }
        if m.life, let s = m.s, ["age", "grade"].contains(s.rule), !Rx.has(after, p.ageTime), !s.phrase.contains(words.monthUnit) { return false }
        return marked(m, raw)
    }
    /// 때 표지가 선 때인가 — 나잇대는 표지가 없으면(「20대는 힘들었다」) 읽는 차례의 것이고 다른 때와 겨루지 않는다.
    func marked(_ m: Mention, _ raw: String) -> Bool {
        guard let s = m.s, s.rule == "ageBand", !m.merged else { return true }
        return Rx.has(s.phrase, p.bandPart) || Rx.has(SpanReader.slice(raw, m.hi..<raw.count), p.bandTime)
    }
    /// 묻기 — 후보는 문장에 나온 차례 · 저마다 다른 때를 가리고 다시 읽은 것. 둘이 못 되면 후보를 내지 않는다(하나뿐인 후보는 답처럼 보인다).
    func conflict(_ ms: [Mention], _ all: [Mention], _ raw: String, now: Date) -> SpokenReading {
        let spans = ms.sorted { $0.lo < $1.lo }.compactMap { m -> SpokenReading.Span? in
            if let s = lately(m, now: now) { return finish(s) }
            if m.merged || m.life { return m.s.map(finish) }
            let others = all.filter { $0.lo != m.lo }.flatMap(\.mask)
            return (absRel(SpanReader.gapped(raw, others), now: now) ?? m.s).map(finish)
        }
        let once = spans.enumerated().filter { i, s in !spans[..<i].contains { $0.from == s.from && $0.to == s.to } }.map(\.element)
        return .ask(SpokenReading.Ask(reason: .conflict, anchorKey: nil, rule: "conflict", candidates: once.count > 1 ? once : []))
    }

    /// 낱말 끝 글자의 받침 자리(ㄴ = 4 · ㄹ = 8 · 없음 = 0) — 한글 음절이 아니면 nil.
    static func coda(_ w: Substring) -> Int? { w.unicodeScalars.last.flatMap { Hangul.final(Character($0)) } }
    /// 낱말들 — 앞의 때에 붙은 토씨는 낱말이 아니다.
    static func afterParticle(_ s: String) -> [Substring] { Array(s.split(separator: " ").dropFirst(s.hasPrefix(" ") || s.isEmpty ? 0 : 1)) }
}
