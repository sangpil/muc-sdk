import Foundation
import SpokenBase

// 때가 둘 — 한 글에 선 때 표현을 하나씩 뽑아(맞은 자리를 가리며 같은 읽기 손을 다시 부른다) 무엇이 사건의 때인지 가른다.
//   말 고침   : 두 때 사이에 정정 표지(아니 · 아니다 · 아니라 · 정정할게 …)가 서면 앞 것을 가린다(`corrected` — 문장을 읽기 전에).
//   고름      : 「A였나 B였나 · A 아니면 B · A나 B」 — 맞닿거나 겹치면 합친 구간(흐림) · 떨어지면 묻기 `conflict`. 나잇대의 「A에서 B 사이 · A~B」는 A 의 처음 … B 의 끝(나이는 `age` 가 읽는다).
//     제 해를 저마다 말한 고름은 고름 말에서 갈라 읽는다(`chosen` — 말한 차례 · 방향과 상관없이) · 달력 물결은 「A부터 B까지」(`tilde`).
//   견줌      : 때에 붙은 「보다」 앞의 때는 가린다(`compared` — 문장을 읽기 전에).
//   꾸미는 때 : 이름씨를 꾸미는 때(「때 + 꼴이 또렷한 관형 + 이름씨」 바로 뒤에 다른 때 · 「때(의) + 이름씨 + 을/를」)는 또렷한 다른 때에 진다.
//   그 밖의 둘: 잇는 꼴 없이 한 마디에서 겹치지 않으면 고르지 않고 묻는다(`conflict` + 후보 · 문장에 나온 차례).
//     잇는 꼴(-아서 · -고 · -다가 · -는데 · -지만 …)로 이은 두 때 · 다른 문장의 두 때는 다투지 않는다 — 읽는 차례(`pick`)가 하나를 읽는다.
//     해 없는 달 · 계절은 해를 기준 해로 채운 것이라 해가 선 때와 다투지 않고 · 연대 · 최근 · 끝 없는 때도 다투지 않는다 ·
//     「결혼하고 나서 · 결혼 전」은 그 뒤 · 앞 전부와 겹치는 것으로 본다(`S.reach`). 이름씨를 꾸미는 때가 홀로면 문장의 때다.

extension SpanReader {
    /// 문장에 선 때 표현 하나 — `s` 가 없으면 생년 · 기준 사건이 있어야 정하는 때(자리만 안다).
    struct Mention {
        var s: S?
        var parts: [Range<Int>]
        /// 가릴 자리 — 맞은 자리(생년 · 기준 사건으로 읽은 때는 바로 뒤 「때」까지).
        var mask: [Range<Int>]
        let life: Bool
        /// 합친 것(고름 · 사이) — 다시 읽지 않고 이 구간을 쓴다.
        var merged = false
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
            case .span(let s, let r): out.append(Mention(s: s, parts: [SpanReader.offsets(body, SpanReader.unstripped(body, r, in: t))], mask: [reach], life: true))
            case .ask: out.append(Mention(s: nil, parts: [reach], mask: [reach], life: true))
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
        return Drawn(list: out, life: hit, rest: rest)
    }
    /// 한 글에서 뽑는 때의 상한.
    static let most = 6

    /// 흩어진 토막 사이에 다른 때가 끼면(「작년 … 올해 3월」) 그 자리에서 갈라 따로 뽑는다.
    func separated(_ ms: [Mention], _ raw: String, now: Date, context: SpokenReading.Context, depth: Int = 0) -> [Mention] {
        let spread = ms.lazy.filter { !$0.life && $0.parts.count > 1 }
        let within = spread.compactMap { a in ms.first { b in b.lo >= a.parts[0].upperBound && b.hi <= a.parts.last!.lowerBound }?.lo }.first
        // 앞 때 뒤에 선 작은 단위를 더 뒤의 해가 끌어간 것(「올해 3월 … 작년에」)은 뒤의 해에서 가른다
        let stolen = spread.compactMap { a in
            ms.contains { $0.hi <= a.lo } && Rx.has(SpanReader.text(raw, [a.parts.last!]), "^(?:" + p.yearWords + "|" + p.anyYear + ")") ? a.parts.last!.lowerBound : nil
        }.first
        guard let cut = within ?? stolen, depth < 2 else { return ms.sorted { $0.lo < $1.lo } }
        return [SpanReader.gapped(raw, [cut..<raw.count]), SpanReader.gapped(raw, [0..<cut])].flatMap { half in
            separated(mentions(half, now: now, context: context).filter { $0.s != nil }, half, now: now, context: context, depth: depth + 1)
        }
    }

    // ── 때가 둘
    /// 때가 둘일 때의 답 — nil 이면 지금 손(`pick`)이 하나를 읽는다.
    func twoTimes(_ raw: String, _ drawn: Drawn, now: Date, context: SpokenReading.Context) -> SpokenReading? {
        let drawn = drawn.list.filter { $0.s != nil }
        guard let first = drawn.first(where: { !$0.life }) ?? drawn.first else { return nil }
        if drawn.count >= SpanReader.most { return nil }   // 때가 여섯 넘게 선 글은 가르지 않는다(길이에 비례하는 만큼만 일한다)
        // 흩어진 토막이 있거나 계절이 선 글만 고름 말에서 갈라 본다
        let pair = drawn.contains { $0.parts.count > 1 } || Rx.has(raw, p.seasonWord) ? chosen(raw, now: now, context: context) : nil
        if drawn.count == 1, pair == nil {
            if let x = ahead(first, raw, now: now) { return x.s.map { .span(finish($0)) } }
            return choiceApart(first, raw, now: now)
        }
        if let pair, pair.count > 2, !zip(pair, pair.dropFirst()).contains(where: { a, b in SpanReader.touch(a.s!, b.s!) }) { return conflict(pair, pair, raw, now: now) }
        let ms = merged(pair ?? separated(drawn, raw, now: now, context: context), raw, now: now, context: context)
        if let split = ms.split { return split }
        let all = ms.list
        let head = pair == nil ? first : all[0]
        let parts = sentences(raw)
        let section = { (m: Mention) -> Int in parts.firstIndex { $0.contains(m.lo) } ?? 0 }
        let apart = { (a: Mention, b: Mention) in a.s.map { x in b.s.map { !SpanReader.meet(x, $0) } ?? true } ?? true }
        let exact = { (m: Mention) in m.s.map { !m.life && $0.from == $0.to } ?? false }
        let beside = { (a: Mention, b: Mention) in section(a) == section(b) && self.level(a, b, raw) }
        // 옮긴 말(「-다고 · -대 · -다는」)이 든 문장은 어느 때가 누구의 것인지 꼴로 갈리지 않는다 — 읽는 차례 그대로
        let told = { (m: Mention) -> Bool in
            let own = parts.first { $0.contains(m.lo) } ?? 0..<raw.count
            return Rx.has(SpanReader.slice(raw, own), self.p.reported)
        }
        // 꾸미는 때 · 목적어 덩이의 때는 또렷한 사건의 때에 진다
        let weak = { (i: Int) -> Bool in
            let m = all[i]
            return all.indices.contains { j in
                let other = all[j]
                guard j != i, self.marked(m, raw), apart(m, other), other.s?.decade == false, self.solid(other, raw), beside(m, other), !told(m) else { return false }
                // 이기는 때 — 날 하나이거나 때 토씨(에 · 은 · 는 · 안에 · 쉼표 …)가 붙었거나 바로 뒤가 그 꾸미는 때 · 다른 이름씨를 꾸미거나 목적어 덩이거나 옮긴 끝이 아닌 것
                let clear = exact(other) || other.s?.bound == true || Rx.has(SpanReader.slice(raw, other.hi..<raw.count), self.p.plainTime)
                    || (other.mask.last!.upperBound <= m.lo && SpanReader.text(raw, [other.mask.last!.upperBound..<m.lo]).isEmpty)
                guard clear, !self.leads(other, among: all, raw), !self.inObject(other, among: all, raw) else { return false }
                if self.described(m, by: other, raw) { return true }
                // 「어제 책을」의 날은 사건의 때로도 흔하다 — 앞에 선 날 하나에만 진다
                //   쉼표 · 「그리고」로 이은 때에 때 표지가 선 것(「20대, 40대 때 온실을」)은 이름씨를 꾸미는 것이 아니다
                if self.sideBySide(m, other, raw), Rx.has(SpanReader.slice(raw, max(m.lo, m.hi - 2)..<raw.count), self.p.markedTime) { return false }
                return self.inObject(m, among: all, raw) && (!exact(m) || (exact(other) && other.lo < m.lo))
            }
        }
        let gone = all.indices.filter { weak($0) }
        if !gone.isEmpty, gone.count < all.count { return readOne(SpanReader.gapped(raw, gone.flatMap { all[$0].mask }), now: now, context: context) }
        // 한 마디에 겹치지 않는 둘 — 읽는 차례가 고를 때와 다투는 때가 있으면 묻는다
        guard let main = all.first(where: { $0.lo == head.lo }) ?? all.first(where: { $0.lo <= head.lo && head.lo < $0.hi }), let a = main.s,
              main.merged || solid(main, raw) else { return nil }
        let rivals = all.filter { m in
            guard let b = m.s, m.lo != main.lo, !told(m) else { return false }
            // 해 없는 달 · 계절은 해가 선 때와 · 연대와 상한(「N년 안에」)은 무엇과도 다투지 않는다
            if a.bare != b.bare || a.decade || b.decade || a.bound || b.bound { return false }
            return apart(main, m) && solid(m, raw) && sideBySide(main, m, raw)
        }
        if !rivals.isEmpty { return conflict([main] + rivals, all, raw, now: now) }
        return main.merged ? .span(finish(a)) : nil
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

    /// 다툴 만한 때인가 — 낱말의 처음에서 시작해 토씨 · 낱말 끝에서 끝난 것만(빈칸을 뺀 글에서 이웃 낱말에 걸친 「월세 살았다」 · 「내 일」 · 「3년 후배」는 때가 아니다) ·
    /// 견주는 때(「작년보다」)도 아니다 · 나이 · 학년 · 나잇대는 때 표지와 함께일 때만(「두 살 어린 사촌」 · 「고3 사촌」은 사건의 때가 아니다).
    func solid(_ m: Mention, _ raw: String) -> Bool {
        let c = Array(raw)
        if m.lo > 0, c[m.lo - 1].isLetter { return false }
        let after = SpanReader.slice(raw, m.hi..<raw.count)
        guard Rx.has(after, p.timeEnd), !Rx.has(after, p.comparing) else { return false }
        if m.life, let s = m.s, ["age", "grade"].contains(s.rule), !Rx.has(after, p.ageTime) { return false }
        if !marked(m, raw) { return false }
        return !m.parts.contains { r in
            let said = SpanReader.text(raw, [r])
            return !said.contains(where: \.isNumber) && !words.dayOffset.contains { $0.word == said } && words.dayOffset.contains { r.count > $0.word.count && said.first == $0.word.first && said.last == $0.word.last }
        }
    }
    /// 때 표지가 선 때인가 — 나잇대는 표지가 없으면(「20대는 힘들었다」) 읽는 차례의 것이고 다른 때와 겨루지 않는다.
    func marked(_ m: Mention, _ raw: String) -> Bool {
        guard let s = m.s, s.rule == "ageBand", !m.merged else { return true }
        return Rx.has(s.phrase, p.bandPart) || Rx.has(SpanReader.slice(raw, m.hi..<raw.count), p.bandTime)
    }
    /// 나란한 사건의 때 둘인가 — 사이가 「그리고 · 쉼표 · 고름 말」뿐이거나 앞 때 뒤에 쉼표가 서고 뒤 때에 「에」가 붙고 사이에 풀이말이 없다(「30년 전, 내가 30대에」).
    ///   「고등학교 때 친구가 작년에」 · 「내년 달력이 오늘」 · 「작년엔 … 올해는」은 꾸밈인지 견줌인지 두 사건인지 모른다 — 읽는 차례 그대로.
    func sideBySide(_ a: Mention, _ b: Mention, _ raw: String) -> Bool {
        let (x, y) = a.lo < b.lo ? (a, b) : (b, a)
        guard x.hi <= y.lo else { return false }
        let between = SpanReader.slice(raw, x.hi..<y.lo)
        if Rx.has(between, p.joinedOnly), Rx.has(between, p.joinMark) { return true }
        if let g = Rx.groups(between, p.choiceBetween), g.contains(where: { !$0.isEmpty }) { return true }   // 떨어진 고름
        return Rx.has(between, p.commaTime) && Rx.has(SpanReader.slice(raw, y.hi..<raw.count), p.eventTime) && level(x, y, raw)
    }
    /// 두 때 사이에 풀이말이 없는가 — 토씨 붙은 낱말 · 풀이말이 아닌 꼴 · 「그리고」뿐(「비가 와 어제 쉬었다」 · 「본 뒤 어제」 · 「부산, 올해에」는 두 사건이다).
    func level(_ a: Mention, _ b: Mention, _ raw: String) -> Bool {
        let (x, y) = a.lo < b.lo ? (a, b) : (b, a)
        guard x.hi <= y.lo else { return false }
        return SpanReader.afterParticle(SpanReader.slice(raw, x.hi..<y.lo)).allSatisfy { w in
            let s = String(w)
            return Rx.has(s, p.joinsTimes) || (!Rx.has(s, p.afterEvent) && !Rx.has(s, p.openEnd) && (Rx.has(s, p.withParticle) || plain(w)))
        }
    }
    /// 풀이말이 아닌 꼴의 낱말(토씨 없는 이름씨 · 꾸밈말).
    func plain(_ w: Substring) -> Bool { Rx.has(" " + String(w), "^" + p.nounLink + "$") }
    /// 묻기 — 후보는 문장에 나온 차례 · 저마다 다른 때를 가리고 다시 읽은 것.
    func conflict(_ ms: [Mention], _ all: [Mention], _ raw: String, now: Date) -> SpokenReading {
        let spans = ms.sorted { $0.lo < $1.lo }.compactMap { m -> SpokenReading.Span? in
            if m.merged || m.life { return m.s.map(finish) }
            let others = all.filter { $0.lo != m.lo }.flatMap(\.mask)
            return (absRel(SpanReader.gapped(raw, others), now: now) ?? m.s).map(finish)
        }
        let once = spans.enumerated().filter { i, s in !spans[..<i].contains { $0.from == s.from && $0.to == s.to } }.map(\.element)
        return .ask(SpokenReading.Ask(reason: .conflict, anchorKey: nil, rule: "conflict", candidates: once))
    }

    // ── 꾸미는 때
    /// 때 뒤의 글 — 다음 때 앞까지.
    func room(_ m: Mention, among all: [Mention], _ raw: String) -> String {
        SpanReader.slice(raw, m.hi..<(all.map(\.lo).filter { $0 >= m.hi }.min() ?? raw.count))
    }
    /// 목적어 덩이 안의 때인가 — 「때(의) + 이름씨 + 을/를」.
    func inObject(_ m: Mention, among all: [Mention], _ raw: String) -> Bool { Rx.has(room(m, among: all, raw), p.modifiesObject) }
    /// 낱말 끝 글자의 받침 자리(ㄴ = 4 · ㄹ = 8 · 없음 = 0) — 한글 음절이 아니면 nil.
    static func coda(_ w: Substring) -> Int? { w.unicodeScalars.last.flatMap { Hangul.final(Character($0)) } }
    /// 때 `m` 이 관형 풀이말로 이름씨를 꾸미고 그 이름씨 덩이 바로 뒤에 `other` 가 서는가 — 「그저께 (임자말) 산 (이름씨) 책을 어제 …」.
    ///   관형 풀이말은 꼴이 또렷한 것만(`adnominal` — 「-은 · -는」은 토씨와 · 「-한 · -운」과 그 밖의 받침 ㄴ 은 그림씨 · 이름씨와 겹쳐 보지 않는다) ·
    ///   이름씨 덩이 = 낱말 둘까지 · 끝에 토씨가 붙은 것 · 첫 낱말이 매인 이름씨 · 「뒤 · 다음」 · 하루 중 낱말이면 아니다.
    func described(_ m: Mention, by other: Mention, _ raw: String) -> Bool {
        guard m.hi <= other.lo else { return false }
        let between = SpanReader.slice(raw, m.hi..<other.lo)
        guard Rx.has(between, p.bareTime) else { return false }
        return modifiesNoun(SpanReader.afterParticle(between), closed: true)   // 덩이 안의 풀이말은 `level` 이 거른다
    }
    /// 낱말들이 「(임자말) + 관형 풀이말 + 이름씨 덩이(낱말 둘까지 · 토씨로 끝남)」로 서는가 — `closed` 면 덩이가 낱말의 끝까지다(뒤에 다른 때) ·
    ///   아니면 덩이 뒤에 말이 이어진다(센 때가 든 문장 — 덩이는 자리표 글자 앞까지). 첫 낱말이 매인 이름씨 · 「뒤 · 다음」 · 하루 중 낱말이면 아니다.
    func modifiesNoun(_ said: [Substring], closed: Bool) -> Bool {
        said.indices.prefix(2).contains { k in
            let rest = said[(k + 1)...]
            guard Rx.has(String(said[k]), p.adnominal), said[..<k].allSatisfy({ Rx.has(String($0), p.doer) }),
                  let first = rest.first, !Rx.has(String(first), p.notDescribed) else { return false }
            if closed { return rest.count <= 2 && Rx.has(String(rest.last!), p.withParticle) }
            return rest.prefix(2).prefix { !$0.unicodeScalars.contains(where: SpanReader.isMark) }.contains { Rx.has(String($0), p.withParticle) }
        }
    }
    /// 낱말들 — 앞의 때에 붙은 토씨는 낱말이 아니다.
    static func afterParticle(_ s: String) -> [Substring] { Array(s.split(separator: " ").dropFirst(s.hasPrefix(" ") || s.isEmpty ? 0 : 1)) }
    /// 사건의 때로 또렷하지 않은 쪽 — 뒤가 「로 · 까지 · 부터」(옮긴 끝)이거나 받침 ㄴ · ㄹ 관형으로 다른 이름씨를 꾸민다(「모레 볼 영화가 …」).
    func leads(_ m: Mention, among all: [Mention], _ raw: String) -> Bool {
        let tail = room(m, among: all, raw)
        if Rx.has(tail, p.toward) { return true }
        let said = SpanReader.afterParticle(tail)
        return said.indices.dropLast().prefix(3).contains { k in
            [4, 8].contains(SpanReader.coda(said[k]) ?? 0) && !Rx.has(String(said[k]), p.notModifying) && !Rx.has(String(said[k]), p.plainAdverb)
                && !Rx.has(String(said[k + 1]), "^" + p.dependentNoun)
        }
    }
    // ── 학년에 붙은 달 · 연대
    /// 학년에 붙은 달이 다른 이름씨를 꾸미거나 목적어 덩이 안에 있는가(「고3 때 5월 사진을 6월에」).
    func describes(_ r: Range<Int>, _ a: S, _ raw: String) -> Bool {
        let x = Mention(s: nil, parts: [r], mask: [r], life: true), y = Mention(s: a, parts: a.parts, mask: a.parts, life: false)
        return described(x, by: y, raw) || (x.hi <= y.lo && inObject(x, among: [x, y], raw))
    }
    /// 연대가 토씨 없이 이름씨를 꾸미고 · 학년에 때 표지가 서고 · 둘 사이에 풀이말이 없는가(「80년대 노래를 고3 때 들었다」).
    func decadeYields(_ a: S, to r: Range<Int>, _ raw: String) -> Bool {
        guard let own = a.parts.last else { return false }
        let after = SpanReader.slice(raw, own.upperBound..<(r.lowerBound >= own.upperBound ? r.lowerBound : raw.count))
        let x = Mention(s: nil, parts: [own], mask: [own], life: false), y = Mention(s: nil, parts: [r], mask: [r], life: true)
        let said = SpanReader.slice(raw, r).hasSuffix(words.when) || SpanReader.slice(raw, r).contains(words.monthUnit) || Rx.has(SpanReader.slice(raw, r.upperBound..<raw.count), p.ageTime)
        return said && Rx.has(after, p.decadeNoun) && level(x, y, raw)
    }
}
