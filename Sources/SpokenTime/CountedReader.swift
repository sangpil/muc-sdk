import Foundation
import SpokenBase

// 앞 사건에서 센 때 — 「결혼하고 세 달 뒤」 · 「이사하기 사흘 전」. 읽기 앞에 「말한 때 … 센 거리」 토막을 자리표 글자 하나로 바꾸고 그 답을 들어 둔다
//   (기준 시각에서 세지 않는다 — 생년 · 기준 사건으로 읽는 때의 자리 `lifeRead` 가 그 답을 낸다).
//   앞 사건의 날을 안다(맥락의 기준 사건)  : 그 날에서 달력으로 센다. 정밀도는 센 단위(날 · 그 주 · 그 달 · 그 해) · 「쯤 · 두세」는 흐림 · 「안에」는 그 날부터의 구간 · 「전」은 거꾸로.
//   앞 사건의 때만 말했다(「작년에 결혼하고」) : 그 구간을 센 거리만큼 민다(흐림). 맥락의 날이 그 때 안이면 그 날에서.
//   같은 키가 둘 이상                        : 말한 때로 하나가 가려지면 그것 · 아니면 저마다 센 구간을 후보로 묻는다(`conflict`).
//   지난 일인데 센 날이 오늘 뒤다            : 묻는다(`conflict`).
//   날을 모른다                              : 그 키를 묻는다(`needsAnchor`). 키가 없는 사건 · 남의 사건은 말한 때가 없으면 날을 내지 않는다.
//   지난 꼴로 이었다(「결혼했고 두 달 뒤」)    : 뒤 마디가 지난 일이면 위와 같고, 앞일이면 지금에서 센다(`CountedTail.swift`).
//   말한 때는 사건 낱말에 맞닿은 것만이다(사이에 풀이말 · 꾸밈말이 끼면 그 사건의 때가 아니다). 「몇」으로 센 것은 건드리지 않는다.
//   이어 센 때(「결혼하고 한 달 뒤에 임신하고 아홉 달 뒤에」 — 두 토막 사이에 풀이말 하나) : 앞 토막의 때를 뒤 토막 앞 사건의 말한 때로 삼아 거리를 더한다.
//     뒤 토막의 앞 사건에 제 말한 때가 있거나 맥락에 그 날이 하나 있으면 그것에서 센다. 정밀도는 가장 굵은 단위 · 흐림은 하나라도 흐리면 흐림 · 묻기는 그대로 잇는다.

extension SpanReader {
    /// 센 토막 하나의 답 — 자리표 글자의 차례가 이 목록의 자리다.
    struct Counted: Sendable {
        enum Answer: Sendable {
            case span(S)
            case ask(SpokenReading.Ask.Reason, String?, [SpokenReading.Span])
        }
        let answer: Answer
        /// 토막의 글(빈칸 없이) — `phrase` 에는 자리표 대신 이 글을 낸다.
        let phrase: String
    }
    /// 첫 자리표 글자(사용자 정의 영역) — 입력에 있던 것은 걷고 읽는다.
    static let markBase: UInt32 = 0xE000
    static func mark(_ i: Int) -> String { String(UnicodeScalar(markBase + UInt32(i))!) }
    static func isMark(_ c: Unicode.Scalar) -> Bool { (markBase..<0xF900).contains(c.value) }
    /// 말한 글자인가 — 글자 · 수 · 센 토막의 자리표.
    static func isSaid(_ c: Character) -> Bool { c.isLetter || c.isNumber || c.unicodeScalars.contains(where: isMark) }

    enum Way: Sendable { case after, before, within }
    /// 이어 센 거리(「전」은 음수) — 단위는 가장 굵은 토막의 것 · 흐림은 하나라도 흐리면 · 「안에」가 하나라도 있으면 구간.
    ///   토막은 말한 차례로 달력에 더한다(1월 30일의 「하루 뒤 · 한 달 뒤」는 1월 31일에서 한 달이다).
    struct Total: Sendable {
        typealias Step = (months: Int, days: Int)
        private var steps: [(early: Step, late: Step)] = []
        var unit = DistanceUnit.day
        var soft = false, within = false
        /// 「안에」 토막이 열두 달 이상의 달 거리인가 — 끝은 그 날의 전날이다.
        private(set) var closesYear = false

        mutating func add(_ n: Distance, _ way: Way, soft said: Bool) {
            switch way {
            case .after: steps.append((n.lo, n.hi))
            case .before: steps.append(((-n.hi.months, -n.hi.days), (-n.lo.months, -n.lo.days)))
            case .within: steps.append(((0, 0), n.hi))
            }
            unit = max(unit, n.unit)
            within = within || way == .within
            closesYear = closesYear || way == .within && n.hi.months >= 12 && n.hi.days == 0
            soft = soft || said || n.approximate || way == .within
        }
        /// `a` 에서 이른 쪽 · 늦은 쪽으로 센 날.
        func early(from a: D) -> D { steps.reduce(a) { $0.adding(.month, $1.early.months).adding(.day, $1.early.days) } }
        func late(from a: D) -> D { steps.reduce(a) { $0.adding(.month, $1.late.months).adding(.day, $1.late.days) } }
    }
    /// 센 거리를 재는 곳 — 사건의 키 · 맥락의 날(말한 때가 있으면 그 안의 것) · 말한 때.
    private struct Base {
        let key: String?
        let days: [D]
        let said: S?
    }

    /// 토막 하나 — 맞은 자리 · 앞 말의 끝(이어 주는 꼴과 빈칸) · 센 수 · 흐림 낱말 · 방향.
    private struct Found {
        let whole: Range<String.Index>
        let lead: Range<String.Index>
        let count: String
        let soft: Bool
        let way: Way
    }

    /// 센 토막 꼴 하나의 다음 자리 — 글을 바꾸지 않고 앞으로만 가므로, 지나지 않은 자리는 다시 찾지 않는다(긴 글에서 남은 글을 거듭 훑지 않는다).
    private struct Upcoming {
        let pattern: String
        private var hit: (range: Range<String.Index>, g: [Range<String.Index>?])?
        private var spent = false

        init(_ pattern: String) { self.pattern = pattern }

        mutating func next(_ s: String, from: String.Index) -> (range: Range<String.Index>, g: [Range<String.Index>?])? {
            if spent || hit.map({ $0.range.lowerBound >= from }) == true { return hit }
            hit = Rx.next(s, pattern, from: from)
            spent = hit == nil
            return hit
        }
    }

    private func nextCounted(_ s: String, from: String.Index, _ upcoming: inout [Upcoming]) -> Found? {
        var best: Found?
        for i in upcoming.indices {
            guard let m = upcoming[i].next(s, from: from), m.g.count >= 4, let lead = m.g[0], let count = m.g[1], let way = m.g[3] else { continue }
            if let b = best, b.whole.lowerBound <= m.range.lowerBound { continue }
            let said = String(s[way])
            best = Found(whole: m.range, lead: m.range.lowerBound..<lead.upperBound, count: String(s[count]),
                         soft: m.g[2] != nil || (m.g.count > 4 && m.g[4] != nil),
                         way: said == words.before ? .before : Rx.has(said, p.withinTail) ? .within : .after)
        }
        return best
    }

    /// 토막 바로 뒤에 이어 센 토막들 — 두 토막 사이의 풀이말이 뒤 토막의 것 하나뿐일 때만(둘이면 나란한 두 일이다).
    private func chained(_ s: String, from: String.Index) -> [Found] {
        var out: [Found] = [], at = from
        while out.count < SpanReader.most, let m = Rx.next(s, p.chainNext, from: at), m.g.count >= 4, let lead = m.g[0], let count = m.g[1], let way = m.g[3] {
            // 끝 낱말(차례 말 「나서 · 지 · 뒤」 밖)은 뒤 토막의 것이고 그 앞에는 풀이말 · 꾸밈말이 없어야 한다
            let said = s[lead].split(separator: " ").map { String($0).trimmingCharacters(in: .punctuationCharacters) }.filter { !Rx.has($0, p.chainMarker) }
            guard !said.dropLast().contains(where: { SpanReader.pastPredicate($0) || Rx.has($0, p.chainPredicate) || Rx.has($0, p.chainAdnominal) }) else { break }
            let within = Rx.has(String(s[way]), p.withinTail)
            guard !(within && Rx.has(String(s[count]), p.countedThisWeek)) else { break }
            out.append(Found(whole: m.range, lead: at..<lead.upperBound, count: String(s[count]),
                             soft: m.g[2] != nil || (m.g.count > 4 && m.g[4] != nil),
                             way: within ? .within : .after))
            at = m.range.upperBound
        }
        return out
    }

    /// 센 토막을 자리표 글자로 바꾼 글 — 답은 `counted` 에 든다. 사건의 키도 말한 때도 없는 토막은 그대로 둔다(뒤의 가림이 읽는다).
    mutating func countFromEvents(_ text: String, now: Date, context: SpokenReading.Context) -> String {
        guard ["countedAfter", "countedBefore", "countedNoun"].contains(where: { words.may($0, text) }) else { return text }
        let s = String(String.UnicodeScalarView(text.unicodeScalars.filter { !(SpanReader.markBase..<0xF900).contains($0.value) }))
        var upcoming = [("countedAfter", p.countedAfter), ("countedBefore", p.countedBefore), ("countedNoun", p.countedNoun)]
            .filter { words.may($0.0, s) }.map { Upcoming($0.1) }
        var start = s.startIndex   // 이 자리 앞은 다 읽었다
        var out = "", kept = s.startIndex   // 바꾼 글 · 원문에서 거기 옮긴 자리
        var length = 0   // `out` 의 글자 수
        var touched: [Int] = []   // 센 토막이 선 글자 자리 — 뒤의 바꿈은 늘 그 뒤라 자리가 밀리지 않는다
        // 토막을 새 글자로 바꾸고 그 뒤부터 읽는다 — 돌려주는 것은 바꾼 글에서 그 토막의 글자 자리
        func swap(_ piece: Range<String.Index>, _ new: String) -> Int {
            let lead = s[kept..<piece.lowerBound]
            let at = length + lead.count
            out += lead
            out += new
            length = at + new.count
            kept = piece.upperBound
            start = piece.upperBound
            return at
        }
        let hole = " " + SpanReader.gap + " "
        while counted.count < SpanReader.most, let found = nextCounted(s, from: start, &upcoming) {
            let past = found.whole.upperBound
            // 「이 주 안에」는 두 주인지 이번 주인지 갈리지 않아 세지 않는다
            guard !(found.way == .within && Rx.has(found.count, p.countedThisWeek)) else { start = past; continue }
            // 앞 말 — 이 문장의 처음부터 센 수 앞까지
            let head = found.lead.upperBound, before = String(s[start..<head])
            let open = Rx.all(before, p.sentenceEnd).last.map { s.index(start, offsetBy: before.distance(from: before.startIndex, to: $0.upperBound)) } ?? start
            let segment = String(s[open..<head])
            let event = countedEvent(segment)
            let eventAt = event.map { wordStart(segment, $0.at) } ?? eventWord(segment, max(0, s.distance(from: open, to: found.lead.lowerBound)))
            let said = saidTime(String(segment.prefix(eventAt)), now: now)
            let after = Rx.has(String(s[found.lead]), p.pastLinkTail) ? linkedTail(s[found.whole.upperBound...]) : .past
            if said == nil, event == nil, after == .past {
                start = past
                continue
            }
            let pieceStart = s.index(open, offsetBy: said?.at ?? eventAt)
            // 지난 꼴로 이은 뒤가 앞일이면 앞 마디만 가려 지금에서 읽게 하고, 둘로 읽히면 센 거리까지 가려 때를 내지 않는다
            guard after == .past else {
                _ = swap(pieceStart..<(after == .ahead ? head : past), hole)
                continue
            }
            let links = chained(s, from: found.whole.upperBound)
            var end = links.last?.whole.upperBound ?? found.whole.upperBound
            let steps = ([found] + links).map { $0.count }
            guard !steps.contains(where: { Rx.has($0, p.countedFew) }), let first = words.distance(found.count) else {
                // 「몇」으로 센 것은 세지 않는다 — 이어 센 토막이 있으면 그 때도 모르니 함께 가린다(기준 시각에서 세지 않는다)
                if links.isEmpty { start = past; continue }
                touched.append(swap(pieceStart..<end, hole))
                continue
            }
            var from = base(event, said: said?.time, context)
            var total = Total()
            total.add(first, found.way, soft: found.soft)
            var at = found.whole.upperBound
            // 이어 센 때는 앞 토막이 세기 시작한 때보다 이르지 않다(「전」으로 센 첫 토막은 닿은 때부터)
            var floor = from.days.first ?? from.said?.from
            if found.way == .before, case .span(let reached)? = answer(from, total, phrase: "", now: now, direct: true) {
                floor = floor.map { min($0, reached.from) }
            }
            for link in links {
                guard let n = words.distance(link.count) else { end = at; break }
                let between = String(s[at..<link.lead.upperBound])
                let own = countedEvent(between)
                let bare = Rx.replacing(between, p.countedGap, with: "")
                let ownAt = own.map { wordStart(between, $0.at) } ?? eventWord(bare, bare.count)
                let ownSaid = saidTime(String(between.prefix(ownAt)), now: now)
                let next = base(own, said: ownSaid?.time, context)
                if ownSaid != nil || next.key != nil && next.days.count == 1 && floor.map({ next.days[0] >= $0 }) ?? true {
                    from = next
                    total = Total()
                    floor = from.days.first ?? from.said?.from
                } else if next.days.count > 1, case .span(let reached)? = answer(from, total, phrase: "", now: now, direct: true) {
                    // 같은 키가 둘 이상이면 앞 토막의 때 안의 것이 하나일 때 그 날에서
                    let inner = next.days.filter { $0 >= reached.from && $0 <= reached.to }
                    if inner.count == 1 {
                        from = Base(key: next.key, days: inner, said: nil)
                        total = Total()
                        floor = inner[0]
                    }
                }
                total.add(n, link.way, soft: link.soft)
                at = link.whole.upperBound
            }
            let phrase = Rx.strip(String(s[pieceStart..<end]))
            guard let answer = answer(from, total, phrase: phrase, now: now) else {
                // 남의 사건 · 다시 겪은 사건에 말한 때가 없다 — 날을 내지 않는다
                touched.append(swap(pieceStart..<end, hole))
                continue
            }
            touched.append(swap(pieceStart..<end, SpanReader.mark(counted.count)))
            counted.append(Counted(answer: answer, phrase: phrase))
        }
        out += s[kept...]
        return touched.isEmpty ? out : hidingNounTimes(out, at: touched, now: now, context: context)
    }

    /// 센 토막이 든 문장에서 이름씨를 꾸미는 말한 때를 가린다 — 그 이름씨의 때이지 사건의 때가 아니다(두 때 문장의 `described` 와 같은 판정).
    ///   뒤의 때부터 본다 — 때가 둘 겹쳐 꾸며도(「2010년 대학 때 만난 친구」) 둘 다 그 이름씨의 때다.
    private func hidingNounTimes(_ s: String, at pieces: [Int], now: Date, context: SpokenReading.Context) -> String {
        var chars = Array(s)
        for sentence in sentences(s) where pieces.contains(where: sentence.contains) {
            // 때를 뽑는 손은 자리표 글자를 때로 읽는다 — 가름 글자로 덮고 뽑는다
            let body = String(chars[sentence].map { $0.unicodeScalars.contains(where: SpanReader.isMark) ? Character(SpanReader.gap) : $0 })
            let times = mentions(SpanReader.blanked(SpanReader.splitSino(body, p), p.vagueUnit), now: now, context: context).map(\.mask)
            for time in times.sorted(by: { ($0.last?.upperBound ?? 0) > ($1.last?.upperBound ?? 0) }) {
                guard let end = time.last?.upperBound else { continue }
                let after = String(chars[(sentence.lowerBound + end)..<sentence.upperBound])
                let said = SpanReader.afterParticle(after).filter { w in w.contains { String($0) != SpanReader.gap } }
                guard Rx.has(after, p.bareTime), modifiesNoun(said, closed: false) else { continue }
                for r in time { for j in r where chars[sentence.lowerBound + j] != " " { chars[sentence.lowerBound + j] = Character(SpanReader.gap) } }
            }
        }
        return String(chars)
    }

    /// 앞 사건과 말한 때에서 재는 곳 — 다시 겪은 사건은 그 키의 날이 하나뿐이면 그 날이 아니다(둘 이상이면 저마다 센 후보로 묻는다).
    private func base(_ event: (key: String?, again: Bool, end: Bool, at: Int)?, said: S?, _ context: SpokenReading.Context) -> Base {
        let key = event.flatMap { e in e.again && e.key.map({ anchors($0, context).count }) ?? 0 < 2 ? nil : e.key }
        let end = event?.end ?? false
        let days = (key.map { anchors($0, context) } ?? []).compactMap { end ? $0.end : $0.start }.map(d).sorted()
        return Base(key: key, days: said.map { s in days.filter { inside($0, s) } } ?? days, said: said)
    }

    /// 앞 말의 끝에 선 사건 — 키(남의 사건이면 nil) · 다시 겪었나 · 끝에서 세는가 · 사건 낱말이 시작하는 글자 자리.
    private func countedEvent(_ segment: String) -> (key: String?, again: Bool, end: Bool, at: Int)? {
        let bare = Rx.replacing(segment, p.countedGap, with: ""), e = Rx.strip(bare)
        for (owner, row) in words.afterForms {
            guard let x = Rx.first(e, row.pattern) else { continue }
            let event = SpanReader.unstripped(bare, x.range, in: e)
            let at = bare.distance(from: bare.startIndex, to: event.lowerBound)
            // 다시 겪은 것을 이르는 말은 이 사건에 걸친 것만이다(「둘째를 낳고 이사하고」의 둘째는 이사의 말이 아니다)
            let again = Rx.all(bare, p.countedAgain).contains { $0.lowerBound <= event.lowerBound && event.lowerBound < $0.upperBound }
            let who = String(e[..<x.range.lowerBound])
            let others = belongsToOther(who, shared: owner.shared == true)
            return (others ? nil : owner.key, again, row.end ?? false, at)
        }
        return nil
    }

    /// 글자 자리 `i` 가 든 낱말의 처음.
    private func wordStart(_ s: String, _ i: Int) -> Int {
        let head = s.prefix(i)
        return head.lastIndex(of: " ").map { head.distance(from: head.startIndex, to: $0) + 1 } ?? 0
    }
    /// 키가 없는 사건의 낱말 처음 — 이어 주는 꼴(`i` 부터)이 따로 선 차례 말(「나서 · 뒤」)이면 그 앞 낱말부터다.
    private func eventWord(_ s: String, _ i: Int) -> Int {
        let at = wordStart(s, i)
        guard at > 1, Rx.has(String(s.dropFirst(at)), p.countedMarker) else { return at }
        return wordStart(s, at - 1)
    }

    /// 사건 낱말 앞의 말한 때 — 마지막 것이 사건에 맞닿았을 때만(상한 「N년 안에」는 때가 아니다).
    private func saidTime(_ head: String, now: Date) -> (time: S, at: Int)? {
        // 읽개는 빈칸을 뺀 글을 본다 · 흐린 겹수는 뒤 글자만 읽지 않는다 — 글자 수가 같은 가름이라 자리는 그대로다
        let head = SpanReader.blanked(SpanReader.splitSino(head, p), p.vagueUnit)
        var body = head, best: (S, Int, Int)?
        for _ in 0..<SpanReader.most {
            guard let x = absRel(body, now: now), let first = x.parts.first?.lowerBound, let end = x.parts.last?.upperBound else { break }
            if best.map({ end > $0.2 }) ?? true { best = (x, first, end) }
            body = SpanReader.gapped(body, x.parts)
        }
        guard let (x, first, end) = best, !x.bound, Rx.has(String(head.dropFirst(end)), p.countedTight) else { return nil }
        return (x, first)
    }

    /// 맥락의 날이 말한 때 안인가 — 해를 기준 해로 채운 때(「5월에」)는 해를 따지지 않는다.
    private func inside(_ a: D, _ said: S) -> Bool {
        guard said.bare else { return said.from <= a && a <= said.to }
        let x = (a.m, a.d), from = (said.from.m, said.from.d), to = (said.to.m, said.to.d)
        return from <= to ? (from <= x && x <= to) : (x >= from || x <= to)
    }

    /// 날 `a` 에서 센 구간.
    private func count(from a: D, _ t: Total, phrase: String) -> S {
        if t.within {
            var to = t.late(from: a)
            if t.closesYear { to = to.adding(.day, -1) }
            return S(from: t.early(from: a), to: to, rule: "lifeEvent", soft: true, phrase: phrase)
        }
        let x = t.early(from: a), y = t.late(from: a)
        return S(from: SpanReader.whole(min(x, y), t.unit).0, to: SpanReader.whole(max(x, y), t.unit).1, rule: "lifeEvent", soft: t.soft, phrase: phrase)
    }

    /// 말한 때의 구간을 센 거리만큼 민 것(늘 흐림).
    private func shift(_ said: S, _ t: Total, phrase: String) -> S {
        let past = said.to.adding(.day, 1)
        let from = t.early(from: said.from)
        // 옮겨 간 달에 그날이 없으면 끝이 처음에 선다
        let end = max(from, t.late(from: past).adding(.day, -1))
        // 말한 때가 센 단위보다 좁으면(하루에서 달을 셈) 구간은 센 단위를 따른다
        let next = switch t.unit {
        case .day: said.from.adding(.day, 1)
        case .week: said.from.adding(.day, 7)
        case .month: said.from.adding(.month, 1)
        case .year: said.from.adding(.year, 1)
        }
        guard !t.within, past < next else { return S(from: from, to: end, rule: "relative", soft: true, phrase: phrase) }
        return S(from: SpanReader.whole(from, t.unit).0, to: SpanReader.whole(end, t.unit).1, rule: "relative", soft: true, phrase: phrase)
    }

    /// 토막의 답 — nil 이면 날을 내지도 묻지도 않는다(키도 말한 때도 없다). `direct` = 구간만(묻기는 nil).
    private func answer(_ from: Base, _ t: Total, phrase: String, now: Date, direct: Bool = false) -> Counted.Answer? {
        let today = d(now)
        // 해까지 밝힌 앞일(「내년 5월에」)을 말했으면 센 날이 앞인 것이 맞다. 해를 채운 때(「12월에」)는 지난 일이면 묻는다
        let past = direction == .past && !(from.said.map { !$0.bare && $0.from > today } ?? false)
        let conflict = { (candidates: [S]) in direct ? nil : Counted.Answer.ask(.conflict, from.key, candidates.map(finish)) }
        // 지난 일인지는 넓힌 구간이 아니라 센 날로 가린다(9월 20일의 「한 달 뒤」는 10월 1일이 아니라 10월 20일이다)
        if !from.days.isEmpty {
            var spans: [(s: S, day: D)] = []
            for a in from.days {
                let s = count(from: a, t, phrase: phrase)
                if !spans.contains(where: { $0.s.from == s.from && $0.s.to == s.to }) { spans.append((s, t.early(from: a))) }
            }
            let possible = (past ? spans.filter { $0.day <= today } : spans).map(\.s)
            if possible.count > 1 { return conflict(possible) }
            return possible.first.map { .span($0) } ?? conflict([])
        }
        if let said = from.said {
            return past && t.early(from: said.from) > today ? conflict([]) : .span(shift(said, t, phrase: phrase))
        }
        if direct { return nil }
        return from.key.map { .ask(.needsAnchor, $0, []) }
    }

    /// 「A부터 B까지」의 B 에 앞 사건에서 센 때가 있는가 — 말 고침 앞의 글에서 본다(센 때를 고쳐 말한 끝도 센 글에서 고친다).
    func endsCounted(_ text: String) -> Bool {
        Rx.groups(Rx.strip(text), p.fromUntil)?.first?.unicodeScalars.contains(where: SpanReader.isMark) ?? false
    }

    /// 읽는 글에 선 자리표의 답.
    func countedRead(_ t: String) -> Life? {
        guard !counted.isEmpty, let i = t.unicodeScalars.firstIndex(where: { (SpanReader.markBase..<SpanReader.markBase + UInt32(counted.count)).contains($0.value) }) else { return nil }
        let x = counted[Int(t.unicodeScalars[i].value - SpanReader.markBase)]
        let r = i..<t.unicodeScalars.index(after: i)
        switch x.answer {
        case .span(let s): return .span(s, r)
        case .ask(let why, let key, _): return .ask(why, key, why == .conflict ? "conflict" : "lifeEvent", r)
        }
    }
    /// 그 토막이 묻는 후보.
    func countedCandidates(_ said: Substring) -> [SpokenReading.Span] {
        for (i, x) in counted.enumerated() where said.contains(SpanReader.mark(i)) {
            if case .ask(_, _, let candidates) = x.answer { return candidates }
        }
        return []
    }
}
