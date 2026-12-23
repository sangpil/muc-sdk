import Foundation
import SpokenBase

// 구간 읽기 — 절대 · 상대(날 하나 읽기 `DayReader` 위에 구간을 세운다) · 생년 · 기준 사건으로 읽는 때(나이 · 학년 · 학교급 · 시대 · 인생 사건).
//   생년에서: 학년도 = 3월 1일 ~ 이듬해 2월 말일 · 「N살」 = 두 해(세는나이 해 … 만 나이 해) · 「만 N세」 = 생일부터 한 해 ·
//   1~2월생이고 생년 ≤ 2002 이면 한 해 일찍 입학한 무리라 학교급 구간을 한 해 앞으로 넓히고 흐리게 둔다.
//   기준 사건에서: 사건 낱말 바로 뒤 수식(직후 · 직전 · 첫해 · 그해 · 전 · 뒤 · 때)이 구간을 정한다 · 그 사건이 없으면 지어내지 않고 묻는다 ·
//   사건 낱말 바로 앞이 다른 사람이면 내 사건이 아니다.
//   겹치면 좁은 것이 이긴다 — 절대 · 상대가 생년으로 읽은 때와 겹치면 겹치는 구간만 · 겹치지 않는 둘은 고르지 않고 묻는다(`SaidTimes`).
//   연대는 문장의 해가 선 다른 때 표현 · 최근에 진다(「어제 90년대 노래」 = 어제 · 해 없는 달 · 계절에는 지지 않는다) · 빈도(「N년에 한 번」)는 되풀이 · 되풀이 낱말은 문장의 끝 풀이말 마디에 걸릴 때만 되풀이(꾸미는 마디 · 다른 문장의 되풀이는 나머지를 읽는다 — `clauseRead`) · 날 하나(`storedDay`)는 이 읽음의 저장 꼴.

struct SpanReader: Sendable {
    let day: DayReader
    /// 두 자리 해의 방향(지난 일 ⟂ 앞일).
    let direction: SpokenReading.Direction
    /// 읽기 앞에 바꾼 낱말 — `phrase` 에는 말한 글자를 낸다(`DayReader.renamed`).
    var renamed: [(read: String, said: String)] = []
    /// 앞 사건에서 센 때의 답 — 글의 자리표 글자가 가리킨다(`countFromEvents`).
    var counted: [Counted] = []
    var words: Words { day.words }
    var p: Words.Patterns { day.words.patterns }

    init(zone: TimeZone, words: Words, direction: SpokenReading.Direction) { day = DayReader(zone: zone, words: words); self.direction = direction }

    /// 사건 뒤 수식의 갈래.
    enum Mod: String, Decodable, Sendable { case after3m, before3m, firstYear, thatYear, before1y, after1y, at }

    /// 날(연 · 월 · 일) — 셈은 시간대 없는 그레고리력 날로 한다(정오 앵커라 시간대가 날을 바꾸지 않는다).
    struct D: Comparable, Hashable, Sendable {
        var y: Int, m: Int, d: Int
        init(_ y: Int, _ m: Int, _ d: Int) { self.y = y; self.m = m; self.d = d }
        static let utc: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(secondsFromGMT: 0)!; return c }()
        private var utcNoon: Date { D.utc.date(from: DateComponents(year: y, month: m, day: d, hour: 12))! }
        private init(utc date: Date) { let c = D.utc.dateComponents([.year, .month, .day], from: date); self.init(c.year!, c.month!, c.day!) }
        static func < (a: D, b: D) -> Bool { (a.y, a.m, a.d) < (b.y, b.m, b.d) }
        func adding(_ c: Calendar.Component, _ n: Int) -> D { D(utc: D.utc.date(byAdding: c, value: n, to: utcNoon)!) }
        /// 그 주의 월요일.
        var weekStart: D { adding(.day, -((D.utc.component(.weekday, from: utcNoon) + 5) % 7)) }
        static func last(_ y: Int, _ m: Int) -> D { D(y, m, utc.range(of: .day, in: .month, for: D(y, m, 1).utcNoon)!.count) }
    }
    /// 읽은 구간 — `parts` = 맞은 자리(읽은 글의 글자 자리 · 앞에서부터) · `bare` = 해를 기준 해로 채웠다(수식 없는 달 · 계절) · `decade` = 연대 · `bound` = 상한(「N년 안에」) ·
    /// `reach` = 겹침을 재는 폭(「결혼하고 나서 · 결혼 전」은 한 해만 말한 것이 아니다).
    struct S {
        var from: D, to: D
        var rule: String
        var soft: Bool
        var phrase: String
        var parts: [Range<Int>] = []
        var bare = false, decade = false, bound = false
        var reach: ClosedRange<D>?
    }
    enum Life {
        case span(S, Range<String.Index>)
        case ask(SpokenReading.Ask.Reason, String?, String, Range<String.Index>)
        /// 읽은 낱말의 자리.
        var range: Range<String.Index> {
            switch self {
            case .span(_, let r), .ask(_, _, _, let r): r
            }
        }
        /// 같은 읽음을 다른 자리로.
        func moved(to r: Range<String.Index>) -> Life {
            switch self {
            case .span(let s, _): .span(s, r)
            case .ask(let why, let key, let rule, _): .ask(why, key, rule, r)
            }
        }
    }

    func d(_ date: Date) -> D { let c = day.ymd(date); return D(c.0, c.1, c.2) }
    func date(_ x: D) -> Date { day.noon(x.y, x.m, x.d) }

    /// `x` 가 든 단위 하나의 첫 날 · 끝 날(날 · 월요일부터의 주 · 달 · 해).
    static func whole(_ x: D, _ unit: DistanceUnit) -> (D, D) {
        switch unit {
        case .day: (x, x)
        case .week: (x.weekStart, x.weekStart.adding(.day, 6))
        case .month: month(x.y, x.m)
        case .year: year(x.y)
        }
    }
    static func year(_ y: Int) -> (D, D) { (D(y, 1, 1), D(y, 12, 31)) }
    static func month(_ y: Int, _ m: Int) -> (D, D) { (D(y, m, 1), D.last(y, m)) }
    /// 달의 초 · 중순 · 말(붙은 자리만) — 없으면 그 달 전체.
    static func monthPart(_ y: Int, _ m: Int, in near: String, _ p: Words.Patterns) -> (D, D) {
        let (f, e) = month(y, m)
        if Rx.has(near, p.monthEarlySpaced) { return (f, D(y, m, 10)) }
        if Rx.has(near, p.monthMidSpaced) { return (D(y, m, 11), D(y, m, 20)) }
        if Rx.has(near, p.monthLateSpaced) { return (D(y, m, 21), e) }
        return (f, e)
    }
    static func schoolYear(_ y: Int) -> (D, D) { (D(y, 3, 1), D.last(y + 1, 2)) }
    /// 계절 구간 — 해(또는 학년도) y 안에서 · 겨울은 이듬해 2월까지.
    func season(_ word: String, in y: Int) -> (D, D) {
        guard let s = words.seasons.first(where: { $0.word == word }) else { return SpanReader.year(y) }
        let end = D(y, s.first, 1).adding(.month, s.months - 1)
        return (D(y, s.first, 1), D.last(end.y, end.m))
    }
    /// 구간 → 저장 값 — 앵커 = 구간 첫 날 · 정밀도 = 폭(하루 exact · 끝 < 첫 날 + 1달 month · 끝 < 첫 날 + 1해 year · 흐리면 둘 다 circa · 그 밖 period).
    static func store(_ f: D, _ t: D, soft: Bool) -> (D, SpokenReading.Precision) {
        if f == t { return (f, .exact) }
        if t < f.adding(.month, 1) { return (f, soft ? .circa : .month) }
        if t < f.adding(.year, 1) { return (f, soft ? .circa : .year) }
        return (f, .period)
    }
    func finish(_ s: S) -> SpokenReading.Span {
        let (a, precision) = SpanReader.store(s.from, s.to, soft: s.soft)
        let said = counted.enumerated().reduce(s.phrase) { $0.replacingOccurrences(of: SpanReader.mark($1.offset), with: $1.element.phrase) }
        let phrase = renamed.reduce(said.replacingOccurrences(of: SpanReader.gap, with: "")) { $0.replacingOccurrences(of: $1.read, with: $1.said) }
        return SpokenReading.Span(from: date(s.from), to: date(s.to), anchor: date(a), precision: precision, rule: s.rule, soft: s.soft, phrase: phrase)
    }
    func ask(_ reason: SpokenReading.Ask.Reason, _ key: String?, _ rule: String, candidates: [SpokenReading.Span] = [], direction: SpokenReading.Direction? = nil) -> SpokenReading {
        .ask(SpokenReading.Ask(reason: reason, anchorKey: key, rule: rule, candidates: candidates, direction: direction))
    }

    // ── 문장 하나 → 읽음 하나
    /// `rangeStart` = 날 하나 읽기(`day`) — 「A부터 B까지」가 서면 구간 전체가 아니라 A 의 읽음(시작 쪽 제 꼴 · 끝은 `end` 가 B 를 읽는다). 그 밖은 같은 읽음.
    func read(_ text: String, now: Date, context: SpokenReading.Context, rangeStart: Bool = false) -> SpokenReading {
        // 말 고침을 걷고(정정 표지 앞의 때를 가린다 — `settled`) 빈칸은 대부분 지우고 읽는다 · 낱말 경계가 뜻을 가르는 토막만 빈칸 있는 원문(raw)에서 본다
        let clear = { (s: String) -> String in self.compared(self.settled(SpanReader.plainSpaces(s), now: now, context: context), now: now, context: context) }
        var raw = clear(text)
        // 되풀이는 시점이 아니다 — 둘레 구간이 서면 그 구간 · 생년 · 기준 사건이 없어 묻는 때도 되풀이보다 먼저.
        // 빈도(「N년에 한 번」 · 세 자리까지 — 네 자리는 늘 해)도 되풀이다 — 그 토막은 해가 아니니 가리고 둘레를 읽는다.
        // 단 뒤의 풀이말이 지난 꼴이면(「98년에 한 번 가 봤어」) 그 해에 한 번이다 — 빈도가 아니다(「마다」는 늘 빈도).
        // 지난 꼴 = 한 번 일어난 일 — 과거 선어말(받침 ㅆ — 있 · 겠 밖) · 「-ㄴ 적」. 낱말 목록이 아니라 꼴로 잡으니 자모로 푼 글에서 본다 ·
        // 앞에 꾸밈 · 이음(는 — 대이름씨에 붙은 토씨 「나는」 밖 · 는데 · 지만 · 면서) · 지난 버릇(어간에 붙은 곤 하다 · 번씩)이 서면 거기서 끊는다(빈도).
        // 빈도 토막 바로 뒤가 「-던」 + 이름씨(「런던」 밖 · 받침 ㄴ · ㄹ 관형과 「는」은 이름씨 · 토씨와 꼴로 갈리지 않아 보지 않는다 · 「61년에 한 번 열리던 축제에 갔다」)면 빈도는 이름씨를 꾸민 것 — 사건의 때도 되풀이도 아니니 가리고 둘레를 읽는다
        while words.may("frequency", raw), let m = Rx.first(raw, p.frequency), Rx.hasDecomposed(SpanReader.lead(raw[m.range.upperBound...]), p.frequencyModifies) {
            raw.replaceSubrange(m.range, with: " ")
            raw = clear(raw)
        }
        let t = Rx.strip(raw)
        let frequency = (words.may("frequency", raw) ? Rx.first(raw, p.frequency) : nil).flatMap { m in Rx.hasDecomposed(String(raw[m.range.upperBound...]), p.pastAfter) ? nil : m.range }
        // 되풀이 낱말은 문장의 끝 풀이말 마디에 걸릴 때만 문장 때를 되풀이로 바꾼다(`clauseRead`) — 꾸미는 마디 · 다른 문장의 되풀이는 둘레를 읽는다 ·
        // 빈도가 함께 서도 같다(가른 글을 다시 읽는 손이 빈도를 빈도로 읽는다)
        if Rx.has(t, p.recurringWhen), let r = clauseRead(raw, now: now, context: context, rangeStart: rangeStart) { return r }
        if frequency != nil || Rx.has(t, p.recurringWhen) {
            var body = raw
            if let r = frequency { body.replaceSubrange(r, with: " ") }
            switch readOne(body, now: now, context: context) {
            case .span(let s): return .span(s)
            case .ask(let a) where a.reason == .needsBirth || a.reason == .needsAnchor || a.reason == .conflict: return .ask(a)
            default: return .recurring
            }
        }
        // 「A부터 B까지」 = A 의 처음 … B 의 끝(끝에 해 · 달이 없으면 시작의 것을 물려받는다)
        if let m = Rx.first(raw, p.range), case .span(let a) = readOne(m.g[0], now: now, context: context) {
            let named = fromStartYear(m.g[1], d(a.from).y), said = named ?? m.g[1]
            let end = inheritEnd(said, from: d(a.from)).map { SpokenReading.span(finish($0)) } ?? readOne(said, now: now, context: context)
            if case .span(let b) = end, a.from <= b.to {
                if rangeStart { return .span(a) }
                return .span(finish(S(from: d(a.from), to: d(b.to), rule: a.rule, soft: a.soft || b.soft, phrase: a.phrase + words.from + (named == nil ? b.phrase : Rx.strip(m.g[1])) + words.until)))
            }
            // 끝이 앞 사건에서 센 때인데 날을 못 정한다 — 시작만으로 정하지 않고 그 물음을 낸다
            if !rangeStart, case .ask(let x) = end, x.reason == .needsAnchor || x.reason == .conflict, m.g[1].unicodeScalars.contains(where: SpanReader.isMark) { return end }
        }
        // 달력 물결(「3월 2일~9일」) = 「A부터 B까지」
        if let x = tilde(raw, now: now, context: context) {
            return .span(rangeStart ? x.from : finish(S(from: d(x.from.from), to: d(x.to.to), rule: x.from.rule, soft: x.from.soft || x.to.soft, phrase: x.from.phrase + "~" + x.to.phrase)))
        }
        return readOne(raw, now: now, context: context)
    }
    /// 글의 첫 낱말과 그 뒤 낱말의 첫 글자까지.
    static func lead(_ s: Substring) -> String {
        guard let word = s.firstIndex(where: { $0 != " " }), let gap = s[word...].firstIndex(of: " "), let next = s[gap...].firstIndex(where: { $0 != " " }) else { return String(s) }
        return String(s[...next])
    }
    /// 빈칸을 하나로 줄이고 다듬은 글.
    static func plainSpaces(_ s: String) -> String { Rx.oneSpace(s).trimmingCharacters(in: .whitespaces) }

    /// 날 하나 — 같은 글 · 같은 방향 · 빈 맥락의 읽음이 낸 저장 꼴(앵커 · 정밀도) · 구간이 아니면(묻기 · 되풀이) nil · 「A부터 B까지」는 A 의 저장 꼴.
    func storedDay(_ text: String, now: Date) -> SpokenReading.Day? {
        guard case .span(let s) = read(text, now: now, context: .empty, rangeStart: true) else { return nil }
        return day.make(s.anchor, s.precision)
    }

    /// 끝 「M월 D일」 · 「D일」 · 「M월」(해 · 상대 낱말 없음) — 시작의 해 · 달을 잇고, 이은 끝이 시작보다 앞이면 한 칸 올린다.
    func inheritEnd(_ bRaw: String, from a: D) -> S? {
        let said = bareEnd(bRaw), b = Rx.strip(said).replacingOccurrences(of: SpanReader.gap, with: "")
        let matched = { (pattern: String) -> String in Rx.first(b, pattern).map { String(b[$0.range]) } ?? b }
        if let v = Rx.ints(b, p.endMonthDay), v.count == 2 {
            var e = D(a.y, v[0], v[1]); if e < a { e = D(a.y + 1, v[0], v[1]) }
            return S(from: e, to: e, rule: "absolute", soft: false, phrase: matched(p.endMonthDay))
        }
        if let v = Rx.ints(b, p.endDay), v.count == 1 {
            var e = D(a.y, a.m, v[0]); if e < a { e = D(a.y, a.m, 1).adding(.month, 1); e = D(e.y, e.m, v[0]) }
            return S(from: e, to: e, rule: "absolute", soft: false, phrase: matched(p.endDay))
        }
        if let v = Rx.ints(b, p.endMonth), v.count == 1, (1...12).contains(v[0]) {
            let y = v[0] < a.m ? a.y + 1 : a.y
            return S(from: D(y, v[0], 1), to: D.last(y, v[0]), rule: "absolute", soft: day.isFuzzy(said), phrase: matched(p.endMonth))
        }
        return nil
    }
    /// 빈칸 뺀 글(t)의 범위 → 원문(raw)의 범위.
    static func unstripped(_ raw: String, _ r: Range<String.Index>, in t: String) -> Range<String.Index> {
        let lo = t.distance(from: t.startIndex, to: r.lowerBound), n = t.distance(from: r.lowerBound, to: r.upperBound)
        var seen = 0, a = raw.endIndex, b = raw.endIndex, i = raw.startIndex
        while i < raw.endIndex {
            if raw[i] != " " {
                if seen == lo { a = i }
                seen += 1
                if seen == lo + n { b = raw.index(after: i); break }
            }
            i = raw.index(after: i)
        }
        if n == 0 { b = a }
        return a..<b
    }
    /// 원문(raw)의 범위 → 빈칸 뺀 글(t)의 범위.
    static func stripped(_ raw: String, _ r: Range<String.Index>, in t: String) -> Range<String.Index> {
        let lo = raw[..<r.lowerBound].filter { $0 != " " }.count, n = raw[r].filter { $0 != " " }.count
        let a = t.index(t.startIndex, offsetBy: lo, limitedBy: t.endIndex) ?? t.endIndex
        return a..<(t.index(a, offsetBy: n, limitedBy: t.endIndex) ?? t.endIndex)
    }

    /// 마디 하나의 읽음 — 때가 둘이면 먼저 가르고(`SaidTimes` — 고름 · 꾸미는 때 · 겹치지 않는 둘) 남은 하나를 읽는다.
    func readOne(_ raw: String, now: Date, context: SpokenReading.Context) -> SpokenReading {
        let raw = raw.trimmingCharacters(in: .whitespaces)
        let drawn = draw(raw, now: now, context: context)
        return twoTimes(raw, drawn, now: now, context: context) ?? pick(raw, drawn, now: now, context: context)
    }

    /// 읽는 차례가 하나를 고른다 — 첫 뽑음(`draw` — 생년 · 기준 사건으로 읽은 토막 + 바로 뒤 「때」를 지운 나머지의 절대 · 상대)에서.
    func pick(_ raw: String, _ drawn: Drawn, now: Date, context: SpokenReading.Context) -> SpokenReading {
        let t = Rx.strip(raw)
        let lifeHit = drawn.life
        // 겹칠 때: 절대 > 상대 > 생년 · 기준 사건으로 읽은 때 — 겹치면 겹치는 구간만(겹치지 않는 둘은 `twoTimes` 가 먼저 묻는다)
        if var a = drawn.rest {
            // 상한 안에 생년 · 기준 사건으로 읽은 때가 있으면 그 때다(「10년 안에 서른두 살 때」) — 상한은 다른 때가 없을 때의 점이다
            // 앞에 선 때도 그대로(「결혼하고 5년 안에」는 그 사건부터 센 것이다)
            if a.bound, let x = lifeHit {
                let first = lifeReach(x, raw: raw, t: t).lowerBound < (a.parts.first?.lowerBound ?? 0)
                switch x {
                case .span(let l, _): if first || (l.from <= a.to && d(now) <= l.to) { return .span(finish(l)) }
                case .ask(let w, let k, let b, let r): if first { return ask(w, k, b, candidates: countedCandidates(t[r])) }
                }
            }
            // 토씨 없이 이름씨를 꾸미는 연대는 학년에도 진다 · 해를 채운 달은 학년에 붙은 달에 진다
            if let x = lifeHit, case let reach = lifeReach(x, raw: raw, t: t),
               (gradeMonthOf(x, in: t) && a.bare && !describes(reach, a, raw)) || (a.decade && SpanReader.isGrade(x) && decadeYields(a, to: reach, raw)) {
                switch x {
                case .span(let l, _): return .span(finish(l))
                case .ask(let w, let k, let b, let r): return ask(w, k, b, candidates: countedCandidates(t[r]))
                }
            }
            if case .span(let l, let r)? = lifeHit, a.from <= l.to, l.from <= a.to {
                let f = max(a.from, l.from), e = min(a.to, l.to)
                if (f, e) != (a.from, a.to) {
                    a = S(from: f, to: e, rule: a.rule + "+" + (l.rule.split(separator: "+").first.map(String.init) ?? l.rule), soft: a.soft || l.soft,
                          phrase: SpanReader.text(raw, a.parts + [SpanReader.offsets(raw, SpanReader.unstripped(raw, r, in: t))]))
                }
            }
            return .span(finish(a))
        }
        switch lifeHit {
        case .span(let s, _)?: return .span(finish(s))
        case .ask(let w, let k, let b, let r)?: return ask(w, k, b, candidates: countedCandidates(t[r]))
        case nil: break
        }
        if let r = recent(t, now: now) { return .span(finish(r)) }
        if let v = vague(raw) { return ask(.unbounded, nil, "vague", direction: v.direction) }
        return ask(.noExpression, nil, "none")
    }

    /// 생년 · 기준 사건으로 읽은 토막 + 바로 뒤 「때」의 자리(원문의 글자 자리).
    func lifeReach(_ x: Life, raw: String, t: String) -> Range<Int> {
        let r = x.range
        var e = r.upperBound
        if t[e...].hasPrefix(words.when) { e = t.index(e, offsetBy: words.when.count) }
        return SpanReader.offsets(raw, SpanReader.unstripped(raw, r.lowerBound..<e, in: t))
    }

    /// 끝 없는 때 · 방향만 있는 말 — 있으면 낱말이 품은 방향(앞 · 뒤 낱말이 함께 서거나 「언젠가 · 그때」면 없음 — 부르는 쪽의 몫).
    struct Vague { let direction: SpokenReading.Direction? }
    func vague(_ raw: String) -> Vague? {
        let raw = words.may("thenNext", raw) ? Rx.replacing(raw, p.thenNext, with: SpanReader.gap) : raw   // 「그 다음에 · 그다음에」는 이음 낱말이다
        let t = Rx.strip(raw)
        let ahead = Rx.has(t, p.vagueFuture) || Rx.has(raw, p.futureWord), back = Rx.has(t, p.vaguePast) || Rx.has(raw, p.pastWord)
        guard ahead || back || Rx.has(t, p.vague) else { return nil }
        return Vague(direction: ahead == back ? nil : ahead ? .future : .past)
    }

    /// 최근(「최근 · 요즘 · 얼마 전 · 몇 달 전」) = 기준 날 한 해 전 … 기준 날(흐림).
    func recent(_ t: String, now: Date) -> S? {
        guard let m = Rx.first(t, p.recent) else { return nil }
        let n = d(now)
        return S(from: n.adding(.year, -1), to: n, rule: "relative", soft: true, phrase: String(t[m.range]))
    }

    /// 해가 선 때 표현이 있는가 — 날 단위 상대 · 요일 없는 주 · 네 자리 · 두 자리 해 · 해 낱말 · 수식 붙은 달 · 상대 달 · 상대 계절 · 「N달 · N년 전 · 후」 · 반년.
    /// 해 없는 달 · 계절은 기준 해로 채운 해라 서지 않는다(연대가 그것에 지면 해를 지어낸다).
    func yearIsSet(_ raw: String, now: Date) -> Bool {
        let t = Rx.strip(raw)
        if day.dayRelative(raw, now: now) != nil || Rx.has(t, p.plainWeek) { return true }
        if Rx.has(t, p.anyYear) || Rx.has(raw, p.twoDigitYear) { return true }
        if words.yearOffset.contains(where: { t.contains($0.word) }) || words.monthOffset.contains(where: { t.contains($0.word) }) { return true }
        if let g = Rx.groups(t, p.shiftedMonth), g.count == 3, !g[0].isEmpty { return true }
        return Rx.has(t, p.relativeSeason) || words.reach(raw, "fromNow", p.fromNow) != nil
    }

    // ── 절대 · 상대(날 하나 읽기 위에 구간)
    /// `decades` = 연대 꼴을 볼까 — 연대는 문장의 다른 때 표현에 지므로, 연대를 가린 나머지를 연대 없이 먼저 읽는다.
    func absRel(_ raw0: String, now: Date, decades: Bool = true) -> S? {
        let n = d(now)
        let century = n.y - n.y % 100
        // 두 자리 해 · 두 자리 연대(「98년」 · 「90년대」) = 기준 해의 세기에 붙인다 — 지난 일(기본): 기준 해보다 뒤면 한 세기 앞 ·
        // 앞일: 기준 해보다 앞이면 한 세기 뒤(기준 해 이상 가장 가까운 해)
        let yy = { (v: Int) -> Int in
            let y = century + v
            switch direction {
            case .past: return y > n.y ? y - 100 : y
            case .future: return y < n.y ? y + 100 : y
            }
        }
        // 연대 — 초반 0~3 · 중반 4~6 · 후반 · 말 7~9. 문장의 해가 선 다른 때 표현 · 최근에 진다 — 「90년대 노래」는 노래를 꾸민다
        // 연대 꼴은 빈칸 있는 원문에서 · 뒤가 때 표지 · 조사 · 낱말 경계일 때만(「30년 대장정」 · 「30년대장정」은 연대가 아니다)
        if decades, let m = Rx.first(raw0, p.decade), let v = Int(m.g[0]) {
            let own = SpanReader.offsets(raw0, m.range)
            let rest = SpanReader.blank(raw0, [own])
            // 해가 선 다른 때 표현에 진다 — 해 없는 달 · 계절에는 지지 않는다(「90년대 어느 5월」은 기준 해의 5월이 아니다).
            // 최근에는 연대가 이름씨를 꾸밀 때만 진다(「요즘 90년대 노래」 = 요즘 ⟂ 「80년대에 살던 골목이 요즘 생각나」 = 연대 — 때 토씨가 붙은 연대는 사건의 때)
            if yearIsSet(rest, now: now), let other = absRel(rest, now: now, decades: false) { return other }
            if !Rx.has(String(raw0[m.range.upperBound...]), p.decadeAsTime), let r = recent(Rx.strip(rest), now: now) { return r }
            let base = m.g[0].count == 2 ? yy(v) : v
            let (lo, hi) = range(words.parts[m.g[1]]) ?? (0, 9)
            return S(from: D(base + lo, 1, 1), to: D(base + hi, 12, 31), rule: "absolute", soft: true, phrase: SpanReader.text(raw0, [own]), parts: [own], decade: true)
        }
        // 두 자리 해 — 뒤에 때 표지가 올 때만 해로 읽는다(햇수와 가른다 — 「N년도 넘 · 더」 · 「N년에 걸쳐」 · 「N년 동안」은 햇수) ·
        // 해 뒤 「도 · 의 · 쉼표」를 건너 달을 잇는다(「98년도 3월」 · 「98년의 3월」) · 세기는 방향을 따른다(위)
        var raw = raw0
        var short: (Range<Int>, Int)?   // 세기를 붙인 두 자리 해의 자리 · 늘어난 글자 수
        if let m = Rx.first(raw, p.twoDigitYear), let v = Int(m.g[0]) {
            let long = "\(yy(v))" + words.yearSuffix, own = SpanReader.offsets(raw0, m.range)
            short = (own, long.count - own.count)
            raw.replaceSubrange(m.range, with: long)
        }
        let t = Rx.strip(raw)
        // 맞은 자리(빈칸 뺀 글)를 읽은 글의 자리로 — 흐림 표지는 맞은 자리에 닿은 것만
        let located = { (found: [Range<Int>]) -> [Range<Int>] in
            let chars = Array(raw)
            let solid = chars.indices.filter { chars[$0] != " " }
            var touched = found.filter { !$0.isEmpty && $0.upperBound <= solid.count }.map { solid[$0.lowerBound]..<(solid[$0.upperBound - 1] + 1) }
            for r in touched {
                let near = r.lowerBound..<min(r.upperBound + 16, chars.count)
                let window = String(chars[near])
                for m in (Rx.all(window, p.fuzzyAttached) + Rx.all(window, p.fuzzyWhen)).map({ DayReader.at($0, in: window) }) {
                    let gapOnly = chars[r.upperBound..<max(r.upperBound, min(near.upperBound, near.lowerBound + m.lowerBound))].allSatisfy { $0 == " " }
                    if gapOnly { touched.append((near.lowerBound + m.lowerBound)..<(near.lowerBound + m.upperBound)) }
                }
            }
            return SpanReader.joined(touched.map { r in
                var lo = r.lowerBound, hi = r.upperBound
                if let (own, grown) = short {
                    if lo > own.lowerBound { lo = max(own.lowerBound, lo - grown) }
                    if hi > own.lowerBound { hi = max(own.lowerBound + 1, hi - grown) }
                }
                return lo..<hi
            })
        }
        guard let h = day.hit(raw, now: now, future: direction == .future) else {
            // 요일 없는 주 = 그 주 월 … 일
            guard let g = Rx.first(t, p.plainWeek), let o = words.weekOffset[g.g[0]] else { return nil }
            let mon = d(day.cal.date(from: day.cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: now))!).adding(.day, 7 * o)
            let parts = located([DayReader.at(g.range, in: t)])
            return S(from: mon, to: mon.adding(.day, 6), rule: "relative", soft: day.isFuzzy(raw), phrase: SpanReader.text(raw0, parts), parts: parts)
        }
        let r = h.day
        let x = d(r.date)
        // 날 단위 상대가 때를 정했으면 relative — 같은 문장의 달 표현은 대상
        let absolute = !h.soft && !h.dayWord
            && (Rx.has(t, p.anyYear) || (Rx.has(t, p.anyMonth) && !Rx.has(t, p.yearWords)))
        var rule = absolute && !h.ago ? "absolute" : "relative"
        let near = h.tail ?? raw, close = h.tail.map(Rx.strip) ?? t   // 흐림을 볼 글
        var soft = h.soft || h.fuzzy || day.isFuzzy(near)
        var span: (D, D)
        switch r.precision {
        case .exact, .period: span = (x, x)
        case .month: span = SpanReader.month(x.y, x.m)
        case .year: span = SpanReader.year(x.y)
        case .circa:
            soft = true
            if let wide = h.span {
                span = (d(wide.0), d(wide.1))
            } else if let s = day.season(close), x.m == s.first {
                span = season(s.word, in: x.y); rule += "+season"
            } else if close.contains(words.thisTime) {
                span = SpanReader.month(x.y, x.m)
            } else if Rx.has(t, p.monthOrPart) {
                // 달의 초 · 중순 · 말 — 붙은 자리만
                span = SpanReader.monthPart(x.y, x.m, in: near, p)
            } else if Rx.has(raw, p.yearEarlySpaced) { span = (D(x.y, 1, 1), D.last(x.y, 3)) }
            else if Rx.has(raw, p.yearEnd) { span = (D(x.y, 10, 1), D(x.y, 12, 31)) }
            else { span = SpanReader.year(x.y) }
        }
        let parts = located(h.parts)
        // 「N년 안에」는 상한이다 — 겹침은 기준 날부터 상한까지로 잰다
        return S(from: span.0, to: span.1, rule: rule, soft: soft, phrase: SpanReader.text(raw0, parts), parts: parts, bare: h.bare, bound: h.soft,
                 reach: h.soft && n <= span.1 ? n...span.1 : nil)
    }
}
