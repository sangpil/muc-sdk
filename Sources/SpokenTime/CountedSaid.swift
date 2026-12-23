import Foundation
import SpokenBase

// 앞에 말한 때에서 센 때 — 사건에 맞닿지 않은 거리(「3월에 이사했다. 두 달 뒤 …」 · 「… 그 이틀 전에」 · 「… 이듬해」)를 무엇에서 세는지 정하는 차례다.
//   1. 이 글의 일이 일어난 때가 아니면(`aside`) 세지 않는다 — 거리를 가리고 말한 때 그대로 읽는다. 「몇」으로 세어 수를 모르는 것도 같다.
//   2. 같은 글에서 그보다 앞에 말한 가장 가까운 때에서 센다 — 해 · 달 · 날 · 나이 · 기록의 사건 · 생년으로 아는 학교의 처음과 끝 · 이미 센 때. 문장이 나뉘어도 같다.
//      앞의 때도 지금에서 센 거리면(「사흘 뒤에 시작해서 이틀 뒤에 끝난다」) 나란한 두 일일 수 있다 — 지금에서 세면 그보다 앞서는 앞일만 거기서 센다.
//   3. 지금에서 세는 것 — 「지금부터 · 앞으로」가 바로 앞에 섰다 · 앞의 때가 지난 때인데 뒤가 앞일이다.
//   4. 앞의 때가 이름씨를 꾸미고(「1990년에 지은 집」) 그 뒤에 때를 말하지 않은 다른 일이 있으면 그 일에서 세야 한다 — 그 날을 모르니 묻는다.
//   셀 자리가 앞에 없거나 갈리지 않으면(지난 때 뒤의 지금 꼴) 거리를 그대로 두어 읽는 차례가 읽는다 — 그 문장의 뒤에 지난 일의 때를 따로 말했으면(「일주일 뒤에 볼 시험 공부를 어제 했어」) 가린다.

extension SpanReader {
    /// 앞에 말한 때에서 가는 거리 하나.
    private struct Step {
        let spot: Range<String.Index>
        /// 갈 거리 — 수를 모르면(「몇 달 뒤」) nil.
        let total: Total?
        /// 앞에 말한 때를 꼭 가리키는 말인가(「그 이틀 전 · 이튿날」) — 지금에서 세지 않는다.
        var pointing = false
        /// 앞의 때가 지난 때이고 뒤가 지난 일일 때만 거기서 세는 말인가(「다음 달」).
        var loose = false
        /// 달력의 걸음인가(「이튿날 · 다음 달 · 이듬해」) — 앞의 때가 든 날 · 주 · 달 · 해의 다음 것이다.
        var calendar = false
        /// 「N 만에」인가 — 다시 만난 일이면 지난번부터 센 길이다.
        var again = false
    }
    /// 셀 자리 하나 — 재는 곳(그 답을 이미 알면 `answer`) · 그 때를 말한 토막 · 낸 글 · 이미 센 토막의 번호.
    private struct Origin {
        let base: Base
        var answer: Counted.Answer?
        let piece: Range<String.Index>
        let phrase: String
        var mark: Int?
        /// 토막이 사건으로 끝났는가 — 그 때에 일어난 일을 말했다.
        var event = false
        /// 지금에서 센 거리인가 — 세지 않고 지나온 거리다.
        var ahead = false
    }
    private enum Verdict { case count, said, now, unknown, unread }
    private typealias Edit = (at: Range<String.Index>, new: String)

    /// 거리를 차례로 보며 드는 것 — 바꿀 자리 · 지금의 셀 자리와 그 앞 마디의 때들 · 읽은 데까지 · 바로 앞의 세지 않은 거리(그 글도 다음 거리의 셀 자리가 된다 — 「다음 달 5일에 … 사흘 뒤」).
    private struct Walk {
        var from: String.Index
        var edits: [Edit] = [], origin: Origin?, times: [Range<String.Index>] = [], left: Step?

        /// 앞선 자리부터 바꾼 글 — 넓은 토막 안의 것은 그 토막에 든다.
        func written(_ s: String) -> String {
            var out = "", kept = s.startIndex
            for e in edits.sorted(by: { ($0.at.lowerBound, $1.at.upperBound) < ($1.at.lowerBound, $0.at.upperBound) }) where e.at.lowerBound >= kept {
                out += s[kept..<e.at.lowerBound] + e.new
                kept = e.at.upperBound
            }
            return out + s[kept...]
        }
    }

    /// 셀 자리를 찾는 글자 수 — 거리마다 앞 글을 다 훑으면 읽는 시간이 글 길이의 제곱이 된다(더 앞의 때는 찾은 것을 들고 간다).
    static let originReach = 240

    /// 남은 거리를 앞에 말한 때에서 세어 바꾼 글 — 되풀이 글은 보지 않는다.
    mutating func countFromSaid(_ s: String, now: Date, context: SpokenReading.Context) -> String {
        var upcoming = [("stepAfter", p.stepAfter), ("stepBefore", p.stepBefore), ("stepNamed", p.stepNamed)].filter { words.may($0.0, s) }.map { Upcoming($0.1) }
        guard !upcoming.isEmpty, !Rx.has(Rx.strip(s), p.recurringWhen) else { return s }
        var walk = Walk(from: s.startIndex)
        while counted.count < SpanReader.most, let step = nextStep(s, from: walk.from, &upcoming) {
            meet(s, step, &walk, now: now, context)
            // 사이에 풀이말이 없는 두 거리(「사흘 뒤인가 열흘 뒤」 · 「일주일 뒤, 아니 사흘 뒤」)는 이어 센 것이 아니다 — 앞의 것과 함께 그대로 둔다
            let joined = walk.left.map { !$0.loose && !s[$0.spot.upperBound..<step.spot.lowerBound].split(separator: " ").contains { closes($0) } } ?? false
            guard let at = walk.origin else {
                walk.left = direction == .past && saysPastTime(after: s[step.spot.upperBound...], now: now) ? nil : step
                if walk.left == nil { walk.edits.append((step.spot, SpanReader.hole)) }
                continue
            }
            var verdict = joined ? Verdict.unread : verdict(s, step, at, now: now)
            // 「그저께 형은 병원에 다음 주에 갈 거다」 — 앞의 때를 지우지 않고 읽는 차례가 견준다
            if step.loose, verdict == .now { verdict = .unread }
            walk.left = verdict == .unread || verdict == .now ? step : nil
            settle(verdict, s, step, at, &walk, now: now, context)
        }
        return walk.written(s)
    }

    /// 거리 `step` 앞에서 새로 말한 셀 자리를 든다 — 없으면 들고 온 것 그대로다.
    private func meet(_ s: String, _ step: Step, _ walk: inout Walk, now: Date, _ context: SpokenReading.Context) {
        let ahead = walk.left.flatMap { $0.loose ? nil : $0.spot.upperBound }
        if var found = lastOrigin(s, (walk.left?.spot.lowerBound ?? walk.from)..<step.spot.lowerBound, now: now, context: context) {
            let onward = ahead != nil && found.origin?.piece.upperBound == ahead
            found.origin?.ahead = onward
            // 지난 일은 지금에서 센 거리에서 세지 않는다
            if !onward || !saysPast(after: s[step.spot.upperBound...]) { walk.origin = found.origin ?? walk.origin }
            walk.times += found.times.filter { $0.upperBound != ahead }
        }
        walk.from = step.spot.upperBound
    }

    /// 가른 대로 바꿀 자리를 더한다 — 센 답과 물음은 다음 거리의 셀 자리가 된다.
    private mutating func settle(_ verdict: Verdict, _ s: String, _ step: Step, _ at: Origin, _ walk: inout Walk, now: Date, _ context: SpokenReading.Context) {
        switch verdict {
        case .unread: break
        case .said: walk.edits.append((step.spot, SpanReader.hole))
        case .now:
            // 앞 마디를 통째로 가린다 — 사건 낱말(「이사했고」)이 남으면 거리가 그 사건에 걸린다
            walk.edits += (walk.times + [at.piece.lowerBound..<step.spot.lowerBound]).map { (at: $0, new: SpanReader.hole) }
            (walk.origin, walk.times) = (nil, [])
        case .unknown:
            let piece = at.piece.lowerBound..<step.spot.upperBound
            if let key = lastEvent(String(s[at.piece.upperBound..<step.spot.lowerBound]), after: 0)?.event?.key {
                walk.origin = counting(.ask(.needsAnchor, key, []), base(nil, said: nil, context), piece, at.phrase, &walk.edits)
            } else {
                walk.edits.append((piece, SpanReader.unknownMark))
                walk.origin = nil
            }
        case .count:
            guard let total = step.total, let found = reading(s, step, at, total, now: now) else {
                walk.edits.append((step.spot, SpanReader.hole))
                return
            }
            walk.from = found.end
            walk.origin = counting(found.answer, found.base, at.piece.lowerBound..<found.end, found.phrase, &walk.edits)
        }
    }

    /// 센 답을 들고 그 토막을 자리표로 바꾼다 — 다음 거리의 셀 자리가 된다.
    private mutating func counting(_ answer: Counted.Answer, _ base: Base, _ piece: Range<String.Index>, _ phrase: String, _ edits: inout [Edit]) -> Origin {
        edits.append((piece, keep(answer, phrase, from: base)))
        return Origin(base: base, answer: answer, piece: piece, phrase: phrase, mark: counted.count - 1)
    }

    // ── 거리
    private func nextStep(_ s: String, from: String.Index, _ upcoming: inout [Upcoming]) -> Step? {
        var best: (range: Range<String.Index>, g: [Range<String.Index>?], pattern: String)?
        for i in upcoming.indices {
            guard let m = upcoming[i].next(s, from: from), best.map({ m.range.lowerBound < $0.range.lowerBound }) ?? true else { continue }
            best = (m.range, m.g, upcoming[i].pattern)
        }
        guard let (range, g, pattern) = best, let said = g[0].map({ String(s[$0]) }) else { return nil }
        if pattern == p.stepNamed {
            guard let row = words.steps.first(where: { Rx.has(said, "^(?:" + $0.pattern + ")$") }) else { return Step(spot: range, total: nil) }
            var total = Total()
            total.add(row.distance, row.back ? .before : .after, soft: false)
            return Step(spot: range, total: total, pointing: row.ofNow != true, loose: row.ofNow == true, calendar: true)
        }
        let back = pattern == p.stepBefore, way = g[2].map { String(s[$0]) } ?? ""
        var total: Total?
        if !Rx.has(said, p.countedFew), let n = words.distance(said) {
            var t = Total()
            t.add(n, back ? .before : .after, soft: g[1] != nil || g[3] != nil)
            total = t
        }
        return Step(spot: range, total: total, pointing: back, again: Rx.has(way, p.againWay))
    }

    // ── 셀 자리
    /// 글 `r` 에서 가장 뒤에 말한 셀 자리와 말한 때들의 자리 — 때 · 기록의 사건 · 이미 센 토막 가운데 가장 가까운 것 · 하나도 없으면 생년으로 읽는 때(나이 · 학년).
    private func lastOrigin(_ s: String, _ r: Range<String.Index>, now: Date, context: SpokenReading.Context) -> (origin: Origin?, times: [Range<String.Index>])? {
        let near = s[r].suffix(SpanReader.originReach), text = String(near)
        guard near.contains(where: SpanReader.isSaid) else { return nil }
        let index = { (i: Int) -> String.Index in s.index(near.startIndex, offsetBy: i) }
        let said = saidTimes(text, now: now), last = said.last
        let times = said.map { index($0.parts.first!.lowerBound)..<index($0.parts.last!.upperBound) }
        let chars = Array(text), mark = chars.lastIndex { $0.unicodeScalars.contains(where: SpanReader.isMark) }
        let saidEnd = last?.parts.last?.upperBound ?? 0
        // 생년 · 기록으로 읽는 때 가운데 가장 가까운 것
        func lifeOrigin(events: Bool) -> (origin: Origin?, times: [Range<String.Index>])? {
            guard let x = lifeTimes(text, context, events: events).last else { return nil }
            let piece = index(x.at.lowerBound)..<index(x.at.upperBound)
            return (Origin(base: Base(key: nil, days: [], said: x.time), piece: piece, phrase: x.time.phrase), [piece])
        }
        if let e = lastEvent(text, after: max(saidEnd, mark.map { $0 + 1 } ?? 0), touching: true, context) {
            // 말한 때가 그 사건에 맞닿았으면 그 때 안의 날에서 · 아니면 그 사건의 날에서
            let tight = last.flatMap { x in saidEnd <= e.at && Rx.has(String(chars[saidEnd..<e.at]), p.countedTight) ? x : nil }
            let life = tight == nil && e.school == nil && mark == nil ? lifeTime(String(chars[..<e.at]), context) : nil
            let own = tight ?? e.school?.time ?? life?.time, found = base(e.event, said: own, context)
            // 생년을 모르면 학교의 처음과 끝도 모른다 — 생년을 묻는다
            let ask = e.school != nil && own == nil ? Counted.Answer.ask(.needsBirth, nil, []) : nil, known = own != nil || ask != nil || !found.days.isEmpty
            if known || last == nil && mark == nil {
                // 그 사건의 때를 모르면 그보다 앞에 말한 나이 · 학년에서 센다
                if !known, let before = lifeOrigin(events: false) { return before }
                let start = tight?.parts.first?.lowerBound ?? life?.at ?? e.at
                return (Origin(base: found, answer: ask, piece: index(start)..<index(e.end), phrase: Rx.strip(String(chars[start..<e.end])), event: true), times)
            }
        }
        if let mark, mark >= saidEnd {
            guard let i = chars[mark].unicodeScalars.first.map({ Int($0.value - SpanReader.markBase) }), counted.indices.contains(i) else { return nil }
            return (Origin(base: counted[i].from, answer: counted[i].answer, piece: index(mark)..<index(mark + 1), phrase: counted[i].phrase, mark: i), times)
        }
        if let last, let piece = times.last {
            return (Origin(base: Base(key: nil, days: [], said: last), piece: piece, phrase: last.phrase), times)
        }
        return lifeOrigin(events: true) ?? askedOrigin(near, context)
    }

    /// 생년이나 기록을 물어야 아는 때(「고등학교 때」)에서 센 것은 그 물음을 잇는다.
    private func askedOrigin(_ near: Substring, _ context: SpokenReading.Context) -> (origin: Origin?, times: [Range<String.Index>])? {
        let text = String(near), t = Rx.strip(text)
        guard case .ask(let why, let key, _, let r)? = lifeRead(t, raw: text, context) else { return nil }
        let own = SpanReader.offsets(text, SpanReader.unstripped(text, r, in: t))
        let piece = near.index(near.startIndex, offsetBy: own.lowerBound)..<near.index(near.startIndex, offsetBy: own.upperBound)
        return (Origin(base: Base(key: key, days: [], said: nil), answer: .ask(why, key, []), piece: piece, phrase: String(t[r])), [piece])
    }

    /// 사건 앞의 글에 그 사건의 때로 볼 말한 때(해 · 달 · 날 · 나이 · 학년)가 있는가.
    ///   이름씨를 꾸미는 때(「작년에 타던 차를 팔고」) · 구간을 여는 때(「2080년부터」) · 고쳐 말한 때(「어제, 아니」) · 지금에서 센 앞날은 아니다.
    func saysTime(before s: Substring, now: Date, _ context: SpokenReading.Context) -> Bool {
        var near = Array(s.suffix(SpanReader.originReach))
        guard near.contains(where: SpanReader.isSaid) else { return false }
        for r in nounTimes(near, now: now, context: context).spots { for i in r where near[i] != " " { near[i] = Character(SpanReader.gap) } }
        let text = String(near), said = saidTimes(text, now: now).last, life = lifeTimes(text, context, events: false).last?.at.upperBound ?? 0
        let end = max(said?.parts.last?.upperBound ?? 0, life), between = String(near[end...])
        if end == 0 || end > life && said.map({ Rx.has($0.phrase, p.stepAfter) }) ?? false { return false }
        return !Rx.strip(between).hasPrefix(words.from) && !Rx.has(between, p.correctedNext)
    }

    /// 글에 말한 때들(나온 차례) — 상한(「N년 안에」)과 낱말에 걸친 것은 때가 아니다 · 해 없는 때는 앞서 말한 해를 잇는다(그보다 앞이면 이듬해).
    private func saidTimes(_ text: String, now: Date) -> [S] {
        var body = SpanReader.blanked(SpanReader.splitSino(text, p), p.vagueUnit), out: [S] = []
        for _ in 0..<SpanReader.most {
            guard let x = absRel(body, now: now, since: false), !x.parts.isEmpty else { break }
            body = SpanReader.gapped(body, x.parts)
            if !x.bound, solid(Mention(s: x, parts: x.parts, mask: x.parts, life: false), text) { out.append(x) }
        }
        out.sort { $0.parts.last!.upperBound < $1.parts.last!.upperBound }
        for i in out.indices where out[i].bare {
            guard let known = out[..<i].last(where: { !$0.bare }) else { continue }
            let years = known.from.y - out[i].from.y, next = out[i].to.adding(.year, years) < known.from ? years + 1 : years
            (out[i].from, out[i].to, out[i].bare) = (out[i].from.adding(.year, next), out[i].to.adding(.year, next), false)
        }
        return out
    }

    /// 사건 하나로 끝난 마디 — 사건 · 생년으로 아는 학교의 때 · 처음과 끝 자리.
    private typealias Closed = (event: (key: String?, again: Bool, end: Bool, at: Int)?, school: (time: S?, at: Int)?, at: Int, end: Int)

    /// 글자 자리 `after` 뒤에서 가장 뒤에 말한 기록의 사건 — 풀이말이 끝난 자리(`touching` 이면 글의 끝도)마다 그 앞 말이 사건으로 끝나는지 본다.
    private func lastEvent(_ text: String, after: Int, touching: Bool = false, _ context: SpokenReading.Context = .empty) -> Closed? {
        let t = Rx.strip(text)
        guard words.atForms.contains(where: { Rx.has(t, $0.form.pattern) }) || Rx.has(t, p.schoolName) else { return nil }
        for (i, word) in text.split(separator: " ").reversed().prefix(SpanReader.most * 2).enumerated() {
            let end = text.distance(from: text.startIndex, to: word.endIndex)
            guard end > after else { return nil }
            guard i == 0 && touching || closes(word) || Rx.has(String(word), p.sentenceEnd) else { continue }
            let head = relinked(text[..<word.endIndex])
            if let e = countedEvent(head) { return e.key == nil ? nil : (e, nil, e.at, end) }
            if let x = schoolTime(head, context) { return (nil, x, x.at, end) }
        }
        return nil
    }
    /// 풀이말로 끝난 낱말인가 — 지난 꼴이거나 이음 꼴이다.
    func closes(_ word: some StringProtocol) -> Bool {
        let bare = word.trimmingCharacters(in: .punctuationCharacters)
        return SpanReader.pastPredicate(bare) || Rx.has(bare, p.chainPredicate)
    }
    /// 끝 낱말의 말꼬리를 이음 꼴로 바꾼 글(「식을 올렸다 · 이사했어요」 → 「식을 올렸고 · 이사했고」 · 「이사함」 → 「이사」) — 사건의 꼴은 이음 꼴로 적혀 있다.
    private func relinked(_ s: Substring) -> String {
        let bare = s.trimmingCharacters(in: .punctuationCharacters), last = bare.split(separator: " ").last ?? ""
        guard let k = last.firstIndex(where: { SpanReader.pastPredicate(String($0)) }) else { return Rx.replacing(bare, p.closedNoun, with: "") }
        return String(bare[...k]) + words.andThen
    }

    /// 앞 말의 끝에 선 학교의 처음 · 끝(「고등학교를 졸업하고」) — 생년에서 센 그 달과 자리 · 생년을 모르면 때가 nil. 대학은 기록의 사건이다.
    func schoolTime(_ segment: String, _ c: SpokenReading.Context) -> (time: S?, at: Int)? {
        let bare = Rx.replacing(segment, p.countedGap, with: ""), e = Rx.strip(bare)
        guard let m = Rx.first(e, p.schoolStep), !belongsToOther(String(e[..<m.range.lowerBound]), shared: false) else { return nil }
        let at = SpanReader.unstripped(bare, m.range, in: e).lowerBound
        let month = birth(c).flatMap { schoolMonth(m.g[0], entry: !m.g[1].isEmpty, $0) }
        return (month.map { S(from: $0.0, to: $0.1, rule: "lifeEvent", soft: true, phrase: "") }, bare.distance(from: bare.startIndex, to: at))
    }

    // ── 무엇에서 세는가
    private func verdict(_ s: String, _ step: Step, _ at: Origin, now: Date) -> Verdict {
        let between = String(s[at.piece.upperBound..<step.spot.lowerBound].suffix(SpanReader.originReach)), rest = s[step.spot.upperBound...], today = d(now)
        let first = at.base.days.first ?? at.base.said?.from, deed = describesNoun(between), closed = between.split(separator: " ").contains { closes($0) }
        // 앞의 때가 앞날인가 — 앞일의 글에서도 지난 꼴의 말에 붙은 때(「2월에 주문한」)는 지난 때다
        let coming = (first ?? today) > today && !(direction == .future && at.base.said?.bare == true && (deed != nil || saysPast(between)))
        // 「N 뒤까지」는 일의 끝이다 — 지난 때에 일어난 일이 앞에 따로 있으면(「…부터 일했고 사흘 뒤까지 쉬었다」) 그 때 그대로다
        if Rx.has(String(rest.prefix(8)), p.stepEnd) { return !coming && saysPast(after: rest) && closed ? .said : .unread }
        // 앞 걸음이 지금에서 세게 둔 것 · 「A부터 B까지」의 구간 · 「오늘부터 N 뒤」는 셀 자리가 아니다
        if between.trimmingCharacters(in: .whitespaces).hasSuffix(SpanReader.gap) || Rx.has(between, p.stepAgainst) || inRange(s, at, between, rest)
            || first == today && Rx.strip(between).hasSuffix(words.from) { return .unread }
        if namesTheDay(s, from: at.piece.upperBound, to: step.spot.upperBound) { return .said }
        let why = aside(rest, before: between)
        // 말한 때가 없는 자리(기록의 사건)는 이 글의 일이 일어난 때일 때만 센다
        if at.base.said == nil, at.answer == nil, why != nil || step.total == nil { return .unread }
        // 오늘에서 센 것은 지금에서 센 것과 같다 · 오늘이 든 때(「올해」)는 뒤가 지난 일일 때만 센다 — 지난 일의 글에서 이 글의 일이 아닌 거리는 그 때 그대로다
        let near = first == today || at.base.said.map { $0.from <= today && today <= $0.to } ?? false
        if near, why == nil || direction == .future, first == today || !saysPast(after: rest) { return .unread }
        if at.ahead, let x = at.base.said, step.total.map({ $0.early(from: today) > x.from }) ?? true { return .unread }
        if Rx.has(between, p.stepNow) { return why != nil && direction == .past ? .said : .now }
        if at.mark != nil, between.split(separator: " ").filter({ closes($0) }).count > 1 { return .said }
        if let why {
            if coming && why == .told { return .count }
            if direction == .future && !coming && why != .unreal { return .now }
            return deed == true ? .unknown : .said
        }
        // 「사흘 동안 일했고 이틀 뒤」는 그 동안이 끝난 날에서 센다 — 그 날을 말하지 않았다(「10년 동안 다닌 회사를 그만뒀고」의 동안은 그 회사의 것이다)
        if Rx.all(between, p.stepLength).contains(where: { !belongsToNoun(String(between[$0.upperBound...])) }) { return .said }
        // 「A부터 N 뒤」는 읽는 차례(`sinceStart`)가 세고 고름으로 이은 것만 여기서 센다
        let starts = startsHere(between)
        if starts, Rx.has(String(s[step.spot]), p.fromNow), !leadsChoice(rest) { return .unread }
        if linkedTail(rest) == .ahead { return coming || step.pointing ? .count : .now }
        let present = endsPresent(rest)
        // 때와 거리만 나란한 말은 뒤가 지난 일일 때만 센다
        if !starts, !step.pointing, Rx.has(between, p.stepBare), present || Rx.strip(String(rest.prefix(SpanReader.tailReach))).count < 2 { return .unread }
        if present, !coming, !step.pointing { return direction == .future ? .now : .unread }
        // 「다음 주」는 앞의 때에 일어난 일이 따로 있을 때만 거기서 센다(「그저께 형은 편지를 다음 주에 받았다」는 때가 둘이다)
        if step.loose, coming || present || deed == nil && !closed && !at.event { return .unread }
        if step.again, Rx.has(String(rest.prefix(SpanReader.tailReach)), p.reunion) { return .said }
        return deed == true ? .unknown : .count
    }

    /// 이 문장의 뒤에 지난 일의 때를 따로 말했는가 — 날을 낼 수 없는 앞 거리(「며칠 전에」)도 때다.
    private func saysPastTime(after rest: Substring, now: Date) -> Bool {
        let near = tail(rest).text, unread = Rx.all(near, p.agoUnread).map { near.distance(from: near.startIndex, to: $0.upperBound) }
        return (saidTimes(near, now: now).filter { $0.from <= d(now) }.compactMap { $0.parts.last?.upperBound } + unread).contains { end in
            let after = String(near.dropFirst(end))
            return !belongsToNoun(after) && saysPast(after: after[...])
        }
    }
    /// 두 거리 사이가 고름 말뿐인가(「사흘 뒤인가 열흘 뒤」).
    private func isChoice(_ between: String) -> Bool { Rx.groups(between, p.choiceBetween)?.contains { !$0.isEmpty } ?? false }
    /// 거리 바로 뒤에 고름 말로 이은 거리가 서는가.
    private func leadsChoice(_ rest: Substring) -> Bool {
        let near = String(rest.prefix(32))
        return Rx.next(near, p.stepAfter, from: near.startIndex).map { isChoice(String(near[..<$0.range.lowerBound])) } ?? false
    }
    /// 때와 거리 사이가 「부터」와 그 둘레의 말(시각 · 「약 · 다시」)뿐인가.
    private func startsHere(_ between: String) -> Bool {
        let t = Rx.strip(between)
        return Rx.first(t, p.startLead).map { Rx.has(String(t[..<$0.range.lowerBound]), p.startTail) } ?? false
    }
    /// 셀 자리나 거리가 「A부터 B까지」의 구간에 드는가.
    private func inRange(_ s: String, _ at: Origin, _ between: String, _ rest: Substring) -> Bool {
        if Rx.holds(between, words.from) { return Rx.holds(between, words.until) || Rx.has(String(rest.prefix(24)), p.stepUntil) }
        return Rx.strip(between).hasPrefix(words.until) && Rx.holds(String(s[..<at.piece.lowerBound].suffix(SpanReader.originReach)), words.from)
    }
    /// 때 뒤의 첫 풀이말이 지난 꼴인가.
    private func saysPast(_ after: String) -> Bool {
        SpanReader.afterParticle(after).first { closes($0) }.map { SpanReader.pastPredicate($0.trimmingCharacters(in: .punctuationCharacters)) } ?? false
    }

    // ── 답
    /// 그 자리에서 센 답 · 셀 자리 · 낸 글 · 토막의 끝 — 뒤에 선 달 · 계절(「3년 뒤 5월」 · 「이듬해 봄」)로 좁히고 · 고름으로 이은 거리는 앞 거리와 같은 자리에서 센다. 세지 못하면 nil.
    private func reading(_ s: String, _ step: Step, _ at: Origin, _ total: Total, now: Date) -> (answer: Counted.Answer, base: Base, phrase: String, end: String.Index)? {
        let end = step.spot.upperBound, phrase = at.phrase + Rx.strip(String(s[step.spot]))
        var from = at.base
        if at.mark != nil, isChoice(String(s[at.piece.upperBound..<step.spot.lowerBound])) {
            guard case .span(let a)? = at.answer, case .span(let b)? = answer(from, total, phrase: phrase, now: now) else { return nil }
            return (either(a, b, phrase: phrase), from, phrase, end)
        }
        switch at.answer {
        case .span(let reached)?: from = Base(key: from.key, days: [], said: reached)
        case .ask?: return at.answer.map { ($0, from, phrase, end) }
        case nil: break
        }
        if step.calendar { from = from.opened(total.unit) }
        guard let found = outruns(from, s[end...], now: now) ? .ask(.conflict, nil, []) : answer(from, total, phrase: phrase, now: now) else { return nil }
        if step.again, case .ask = found { return nil }
        let (answer, more) = narrowed(found, total, s[end...], now: now)
        return (answer, from, phrase + Rx.strip(String(s[end...].prefix(more))), s.index(end, offsetBy: more))
    }

    /// 고름으로 이은 두 때 — 맞닿으면 합친 구간(흐림) · 떨어지면 그 둘을 묻는다.
    private func either(_ a: S, _ b: S, phrase: String) -> Counted.Answer {
        guard SpanReader.touch(a, b) else { return .ask(.conflict, nil, [a, b].map(finish)) }
        return .span(S(from: min(a.from, b.from), to: max(a.to, b.to), rule: a.rule, soft: true, phrase: phrase))
    }
}
