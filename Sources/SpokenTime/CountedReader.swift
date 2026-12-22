import Foundation

// 앞 사건에서 센 때 — 「결혼하고 세 달 뒤」 · 「이사하기 사흘 전」. 읽기 앞에 「말한 때 … 센 거리」 토막을 자리표 글자 하나로 바꾸고 그 답을 들어 둔다
//   (기준 시각에서 세지 않는다 — 생년 · 기준 사건으로 읽는 때의 자리 `lifeRead` 가 그 답을 낸다).
//   앞 사건의 날을 안다(맥락의 기준 사건)  : 그 날에서 달력으로 센다. 정밀도는 센 단위(날 · 그 주 · 그 달 · 그 해) · 「쯤 · 두세」는 흐림 · 「안에」는 그 날부터의 구간 · 「전」은 거꾸로.
//   앞 사건의 때만 말했다(「작년에 결혼하고」) : 그 구간을 센 거리만큼 민다(흐림). 맥락의 날이 그 때 안이면 그 날에서.
//   같은 키가 둘 이상                        : 말한 때로 하나가 가려지면 그것 · 아니면 저마다 센 구간을 후보로 묻는다(`conflict`).
//   지난 일인데 센 날이 오늘 뒤다            : 묻는다(`conflict`).
//   날을 모른다                              : 그 키를 묻는다(`needsAnchor`). 키가 없는 사건 · 남의 사건은 말한 때가 없으면 날을 내지 않는다.
//   말한 때는 사건 낱말에 맞닿은 것만이다(사이에 풀이말 · 꾸밈말이 끼면 그 사건의 때가 아니다). 「몇」으로 센 것은 건드리지 않는다.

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

    /// 센 거리의 단위 — 가는 것이 정밀도를 정한다.
    enum Unit: Int, Comparable, Sendable {
        case day, week, month, year
        static func < (a: Unit, b: Unit) -> Bool { a.rawValue < b.rawValue }
    }
    /// 센 거리 — 어림수면 작은 것과 큰 것이 다르다.
    struct Distance: Sendable {
        var lo = (months: 0, days: 0), hi = (months: 0, days: 0)
        var unit = Unit.year
        var approximate = false
    }
    enum Way: Sendable { case after, before, within }

    /// 토막 하나 — 맞은 자리 · 앞 말의 끝(이어 주는 꼴과 빈칸) · 센 수 · 흐림 낱말 · 방향.
    private struct Found {
        let whole: Range<String.Index>
        let lead: Range<String.Index>
        let count: String
        let soft: Bool
        let way: Way
    }

    private func nextCounted(_ s: String, from: String.Index) -> Found? {
        var best: Found?
        for (name, pattern) in [("countedAfter", p.countedAfter), ("countedBefore", p.countedBefore), ("countedNoun", p.countedNoun)]
        where words.may(name, s) {
            guard let m = Rx.next(s, pattern, from: from), m.g.count >= 4, let lead = m.g[0], let count = m.g[1], let way = m.g[3] else { continue }
            if let b = best, b.whole.lowerBound <= m.range.lowerBound { continue }
            let said = String(s[way])
            best = Found(whole: m.range, lead: m.range.lowerBound..<lead.upperBound, count: String(s[count]),
                         soft: m.g[2] != nil || (m.g.count > 4 && m.g[4] != nil),
                         way: said == words.before ? .before : Rx.has(said, p.withinTail) ? .within : .after)
        }
        return best
    }

    /// 센 토막을 자리표 글자로 바꾼 글 — 답은 `counted` 에 든다. 사건의 키도 말한 때도 없는 토막은 그대로 둔다(뒤의 가림이 읽는다).
    mutating func countFromEvents(_ text: String, now: Date, context: SpokenReading.Context) -> String {
        guard ["countedAfter", "countedBefore", "countedNoun"].contains(where: { words.may($0, text) }) else { return text }
        var s = String(String.UnicodeScalarView(text.unicodeScalars.filter { !(SpanReader.markBase..<0xF900).contains($0.value) }))
        var done = 0   // 이 자리 앞은 다 읽었다
        while counted.count < SpanReader.most, let start = s.index(s.startIndex, offsetBy: done, limitedBy: s.endIndex),
              let found = nextCounted(s, from: start) {
            let past = s.distance(from: s.startIndex, to: found.whole.upperBound)
            // 「이 주 안에」는 두 주인지 이번 주인지 갈리지 않아 세지 않는다
            guard !Rx.has(found.count, p.countedFew), !(found.way == .within && Rx.has(found.count, p.countedThisWeek)), let distance = distance(found.count) else { done = past; continue }
            // 앞 말 — 이 문장의 처음부터 센 수 앞까지
            let head = found.lead.upperBound, before = String(s[start..<head])
            let open = Rx.all(before, p.sentenceEnd).last.map { s.index(start, offsetBy: before.distance(from: before.startIndex, to: $0.upperBound)) } ?? start
            let segment = String(s[open..<head])
            let event = countedEvent(segment)
            let eventAt = event.map { wordStart(segment, $0.at) } ?? eventWord(segment, max(0, s.distance(from: open, to: found.lead.lowerBound)))
            let said = saidTime(String(segment.prefix(eventAt)), now: now)
            // 끝 날을 모르는 사건(대학 졸업)은 생년 · 처음 날이 있으면 학교 셈이 읽는다
            let schooled = said == nil && event.map { e in
                e.end && !context.anchors.contains { $0.key == e.key && $0.end != nil }
                    && (context.birth != nil || e.key.map { context.anchor($0) != nil } == true)
            } == true
            if said == nil && event == nil || schooled {
                done = past
                continue
            }
            // 다시 겪은 사건은 그 키의 날이 하나뿐이면 그 날이 아니다 — 둘 이상이면 저마다 센 후보로 묻는다
            let key = event.flatMap { e in e.again && context.anchors.filter { $0.key == e.key }.count < 2 ? nil : e.key }
            let pieceStart = s.index(open, offsetBy: said?.at ?? eventAt)
            let phrase = Rx.strip(String(s[pieceStart..<found.whole.upperBound]))
            let cut = s.distance(from: s.startIndex, to: pieceStart)
            guard let answer = answer(key, end: event?.end ?? false, said: said?.time, distance, found.way, soft: found.soft, phrase: phrase, now: now, context: context) else {
                // 남의 사건 · 다시 겪은 사건에 말한 때가 없다 — 날을 내지 않는다
                s.replaceSubrange(pieceStart..<found.whole.upperBound, with: " " + SpanReader.gap + " ")
                done = cut + 3
                continue
            }
            s.replaceSubrange(pieceStart..<found.whole.upperBound, with: SpanReader.mark(counted.count))
            counted.append(Counted(answer: answer, phrase: phrase))
            done = cut + 1
        }
        return s
    }

    /// 앞 말의 끝에 선 사건 — 키(남의 사건이면 nil) · 다시 겪었나 · 끝에서 세는가 · 사건 낱말이 시작하는 글자 자리.
    private func countedEvent(_ segment: String) -> (key: String?, again: Bool, end: Bool, at: Int)? {
        let bare = Rx.replacing(segment, p.countedGap, with: ""), e = Rx.strip(bare)
        for row in words.countedEvents {
            guard let x = Rx.first(e, row.pattern) else { continue }
            let at = bare.distance(from: bare.startIndex, to: SpanReader.unstripped(bare, x.range, in: e).lowerBound)
            let who = String(e[..<x.range.lowerBound])
            let others = othersEvent(e, x.range) || Rx.has(who, p.countedOthers) || row.shared != true && Rx.has(who, p.countedSpouse)
            return (others ? nil : row.key, Rx.has(e, p.countedAgain), row.end ?? false, at)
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
        var body = head, best: (S, Int, Int)?
        for _ in 0..<SpanReader.most {
            guard let x = absRel(body, now: now), let first = x.parts.first?.lowerBound, let end = x.parts.last?.upperBound else { break }
            if best.map({ end > $0.2 }) ?? true { best = (x, first, end) }
            body = SpanReader.gapped(body, x.parts)
        }
        guard let (x, first, end) = best, !x.bound, Rx.has(String(head.dropFirst(end)), p.countedTight) else { return nil }
        return (x, first)
    }

    /// 센 수 → 거리(「1년 6개월」 · 「한 달 반」 · 「두세 주」 · 「사흘」).
    func distance(_ said: String) -> Distance? {
        var out = Distance(), last: Unit?, at = said.startIndex
        let add = { (lo: Int, hi: Int, unit: Unit) in
            switch unit {
            case .year: out.lo.months += 12 * lo; out.hi.months += 12 * hi
            case .month: out.lo.months += lo; out.hi.months += hi
            case .week: out.lo.days += 7 * lo; out.hi.days += 7 * hi
            case .day: out.lo.days += lo; out.hi.days += hi
            }
            out.unit = min(out.unit, unit)
            last = unit
        }
        let unit = { (w: String) -> Unit in
            words.monthUnits.contains(w) ? .month : words.weekUnits.contains(w) ? .week : w == words.dayUnit ? .day : .year
        }
        while let m = Rx.next(said, p.countedParts, from: at), m.g.count == 7 {
            at = m.range.upperBound
            let g = m.g.map { $0.map { String(said[$0]) } }
            if let a = g[0], let u = g[1], let v = words.approxCounts[a], v.count == 2 {
                add(v[0], v[1], unit(u)); out.approximate = true
            } else if g[2] != nil {
                add(6, 6, .month)
            } else if let d = g[3].flatMap({ w in words.nativeDays.first { $0.word == w } }) {
                add(d.value, d.value, .day)
            } else if let n = g[4].map(Rx.strip), let u = g[5], let v = day.count(n) ?? nativeNumber(n) {
                add(v, v, unit(u))
            } else if g[6] != nil {
                switch last {
                case .year?: add(6, 6, .month)
                case .month?: out.lo.days += 15; out.hi.days += 15
                case .week?: out.lo.days += 3; out.hi.days += 3
                default: return nil
                }
            }
        }
        return last == nil ? nil : out
    }

    /// 맥락의 날이 말한 때 안인가 — 해를 기준 해로 채운 때(「5월에」)는 해를 따지지 않는다.
    private func inside(_ a: D, _ said: S) -> Bool {
        guard said.bare else { return said.from <= a && a <= said.to }
        let x = (a.m, a.d), from = (said.from.m, said.from.d), to = (said.to.m, said.to.d)
        return from <= to ? (from <= x && x <= to) : (x >= from || x <= to)
    }

    /// 날 `a` 에서 센 구간.
    private func count(from a: D, _ n: Distance, _ way: Way, soft: Bool, phrase: String) -> S {
        let sign = way == .before ? -1 : 1
        let shifted = { (x: (months: Int, days: Int)) in a.adding(.month, sign * x.months).adding(.day, sign * x.days) }
        let soft = soft || n.approximate || way == .within
        if way == .within {
            var to = shifted(n.hi)
            if n.hi.months >= 12, n.hi.days == 0 { to = to.adding(.day, -1) }
            return S(from: a, to: to, rule: "lifeEvent", soft: true, phrase: phrase)
        }
        let early = min(shifted(n.lo), shifted(n.hi)), late = max(shifted(n.lo), shifted(n.hi))
        return S(from: whole(early, n.unit).0, to: whole(late, n.unit).1, rule: "lifeEvent", soft: soft, phrase: phrase)
    }

    /// `x` 가 든 단위 하나의 첫 날 · 끝 날(날 · 월요일부터의 주 · 달 · 해).
    private func whole(_ x: D, _ unit: Unit) -> (D, D) {
        switch unit {
        case .day: (x, x)
        case .week: (x.weekStart, x.weekStart.adding(.day, 6))
        case .month: SpanReader.month(x.y, x.m)
        case .year: SpanReader.year(x.y)
        }
    }

    /// 말한 때의 구간을 센 거리만큼 민 것(늘 흐림).
    private func shift(_ said: S, _ n: Distance, _ way: Way, phrase: String) -> S {
        let move = { (x: D, by: (months: Int, days: Int), sign: Int) in x.adding(.month, sign * by.months).adding(.day, sign * by.days) }
        let past = said.to.adding(.day, 1)
        let (from, to): (D, D) = switch way {
        case .after: (move(said.from, n.lo, 1), move(past, n.hi, 1).adding(.day, -1))
        case .within: (said.from, move(past, n.hi, 1).adding(.day, -1))
        case .before: (move(said.from, n.hi, -1), move(past, n.lo, -1).adding(.day, -1))
        }
        // 옮겨 간 달에 그날이 없으면 끝이 처음에 선다
        let end = max(from, to)
        // 말한 때가 센 단위보다 좁으면(하루에서 달을 셈) 구간은 센 단위를 따른다
        let next = switch n.unit {
        case .day: said.from.adding(.day, 1)
        case .week: said.from.adding(.day, 7)
        case .month: said.from.adding(.month, 1)
        case .year: said.from.adding(.year, 1)
        }
        guard way != .within, past < next else { return S(from: from, to: end, rule: "relative", soft: true, phrase: phrase) }
        return S(from: whole(from, n.unit).0, to: whole(end, n.unit).1, rule: "relative", soft: true, phrase: phrase)
    }

    /// 토막의 답 — nil 이면 날을 내지도 묻지도 않는다(키도 말한 때도 없다).
    private func answer(_ key: String?, end: Bool, said: S?, _ n: Distance, _ way: Way, soft: Bool, phrase: String,
                        now: Date, context: SpokenReading.Context) -> Counted.Answer? {
        let today = d(now)
        // 해까지 밝힌 앞일(「내년 5월에」)을 말했으면 센 날이 앞인 것이 맞다. 해를 채운 때(「12월에」)는 지난 일이면 묻는다
        let past = direction == .past && !(said.map { !$0.bare && $0.from > today } ?? false)
        let conflict = { (candidates: [S]) in Counted.Answer.ask(.conflict, key, candidates.map(finish)) }
        let days = context.anchors.filter { $0.key == key }.compactMap { end ? $0.end : $0.start }.map(d).sorted()
        let known = said.map { s in days.filter { inside($0, s) } } ?? days
        if !known.isEmpty {
            var spans: [S] = []
            for s in known.map({ count(from: $0, n, way, soft: soft, phrase: phrase) }) where !spans.contains(where: { $0.from == s.from && $0.to == s.to }) {
                spans.append(s)
            }
            let possible = past ? spans.filter { $0.from <= today } : spans
            if spans.count > 1 { return conflict(possible) }
            return possible.first.map { .span($0) } ?? conflict([])
        }
        if let said {
            let s = shift(said, n, way, phrase: phrase)
            return past && s.from > today ? conflict([]) : .span(s)
        }
        return key.map { .ask(.needsAnchor, $0, []) }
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
