import Foundation
import SpokenBase

// 앞에 말한 때에서 센 때 — 사건에 맞닿지 않은 거리(「3월에 이사했다. 두 달 뒤 …」 · 「… 그 이틀 전에」 · 「… 이듬해」)를 무엇에서 세는지 정하는 차례다.
//   1. 이 글의 일이 일어난 때가 아니면(`aside`) 세지 않는다 — 거리를 가리고 말한 때 그대로 읽는다. 「몇」으로 세어 수를 모르는 것도 같다.
//   2. 같은 글에서 그보다 앞에 말한 가장 가까운 때에서 센다 — 해 · 달 · 날 · 나이 · 기록의 사건 · 생년으로 아는 학교의 처음과 끝 · 이미 센 때. 문장이 나뉘어도 같다.
//      앞의 때가 든 해 · 달 · 주를 되짚는 말(「그해 여름에 · 그 주말에」)은 그 단위로 넓힌 뒤 뒤의 말로 좁힌다 — 앞의 때를 말하지 않았으면 날을 모른다.
//      해 없이 말한 때(「5월에 · 여름에」)는 그 앞의 때 뒤로 처음 오는 그때다(`CountedTimes.swift`) · 고쳐 말한 거리(「두 달 뒤가 아니라 석 달 뒤에」)와 일 없이 늘어놓은 거리(「사흘 뒤에도 열흘 뒤에도」)는 앞 거리와 같은 자리에서 센다.
//      고름으로 이은 두 때(「3월인가 그다음 달에」)는 함께 낸다 — 떨어져 있으면 묻는다. 「다음 달까지 쉬고」의 거리는 일의 끝이라 말한 때가 답이고, 다음 거리는 그 끝에서 센다.
//      그 사이에 날을 모르는 다른 일이 있으면(「한참 뒤에 취직했다 · 추석에 청혼했다」) 세지 않는다 — 말한 때 그대로다.
//      앞의 때도 지금에서 센 거리면(「사흘 뒤에 시작해서 이틀 뒤에 끝난다」) 나란한 두 일일 수 있다 — 지금에서 세면 그보다 앞서는 앞일만 거기서 센다.
//   3. 지금에서 세는 것 — 「지금부터 · 앞으로」가 바로 앞에 섰다 · 앞의 때가 지난 때인데 뒤가 앞일이다(지난 일의 글에서 앞 문장에 말한 때가 있으면 그 때가 이 글의 때다).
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
        /// 바로 앞의 때를 가리키는 말인가(「그다음 달 · 그 이틀 전」) — 앞 걸음과 나란히 서도 그 걸음에서 센다.
        var onward = false
        /// 앞의 때가 지난 때이고 뒤가 지난 일일 때만 거기서 세는 말인가(「다음 달」).
        var loose = false
        /// 달력의 걸음인가(「이튿날 · 다음 달 · 이듬해」) — 앞의 때가 든 날 · 주 · 달 · 해의 다음 것이다.
        var calendar = false
        /// 앞의 때가 든 주 · 달 · 해를 되짚는 말인가(「그해 여름에 · 그 주말에」).
        var same = false
        /// 「N 만에」인가 — 다시 만난 일이면 지난번부터 센 길이다.
        var again = false
        /// 견줄 때를 앞에서 말했을 때만 거리인 말인가(「이틀 먼저 · 한 달 앞서」).
        var early = false
    }
    /// `.modifier` = 앞의 때가 이름씨를 꾸밀 뿐이라 가리고 지금에서 센다 — `.now` 와 달리 「다음 …」의 걸음도 앞의 때를 남기지 않는다.
    private enum Verdict { case count, said, until, now, modifier, unknown, unread }
    private typealias Edit = (at: Range<String.Index>, new: String)

    /// 거리를 차례로 보며 드는 것 — 바꿀 자리 · 지금의 셀 자리와 그 앞 마디의 때들 · 읽은 데까지 · 바로 앞의 세지 않은 거리(그 글도 다음 거리의 셀 자리가 된다 — 「다음 달 5일에 … 사흘 뒤」).
    private struct Walk {
        var from: String.Index
        var edits: [Edit] = [], origin: Origin?, times: [Range<String.Index>] = [], left: Step?
        /// 가장 가까운 앞 일의 날을 모르는가 — 그보다 앞의 때에서 세지 않는다.
        var lost = false
        /// 앞 문장에 이 글의 일의 때를 따로 말했는가.
        var stood = false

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

    /// 남은 거리를 앞에 말한 때에서 세어 바꾼 글.
    mutating func countFromSaid(_ s: String, now: Date, context: SpokenReading.Context) -> String {
        var upcoming = [("stepAfter", p.stepAfter), ("stepBefore", p.stepBefore), ("stepEarly", p.stepEarly), ("stepNamed", p.stepNamed)].filter { words.may($0.0, s) }.map { Upcoming($0.1) }
        guard !upcoming.isEmpty else { return s }
        var walk = Walk(from: s.startIndex)
        while let step = nextStep(s, from: walk.from, &upcoming) {
            // 세는 수에도 끝이 있다(글 길이에 비례하는 만큼만 일한다) — 넘은 거리는 가린다. 그대로 두면 지금에서 센 때로 읽힌다
            guard counted.count < SpanReader.mostSteps else {
                walk.edits.append((step.spot, SpanReader.hole))
                walk.from = step.spot.upperBound
                continue
            }
            meet(s, step, &walk, now: now, context)
            if step.early {
                if let at = walk.origin, !walk.lost, let verdict = led(s, step, at, now: now) { settle(verdict, s, step, at, &walk, now: now, context) }
                walk.left = nil
                continue
            }
            // 사이에 풀이말이 없는 두 거리(「사흘 뒤인가 열흘 뒤」 · 「일주일 뒤, 아니 사흘 뒤」)는 이어 센 것이 아니다 — 앞의 것과 함께 그대로 둔다
            let joined = walk.left.map { !$0.loose && !closes(in: s[$0.spot.upperBound..<step.spot.lowerBound]) } ?? false
            guard let at = walk.origin else {
                leave(s, step, &walk, now: now)
                continue
            }
            var verdict = joined && !walk.lost ? Verdict.unread : verdict(s, step, at, beside: walk.stood || walk.times.first.map { $0.upperBound <= at.piece.lowerBound } ?? false, now: now, context)
            if walk.lost, verdict == .count || verdict == .unknown { verdict = .said }
            // 「그저께 형은 병원에 다음 주에 갈 거다」 — 앞의 때를 지우지 않고 읽는 차례가 견준다
            if step.loose, verdict == .now { verdict = .unread }
            walk.left = [.unread, .now, .modifier].contains(verdict) ? step : nil
            settle(verdict, s, step, at, &walk, now: now, context)
        }
        return walk.written(s)
    }

    /// 셀 자리를 말하지 않은 거리를 둔다 — 지금에서 센 거리면 그대로(읽는 차례가 읽는다), 날을 모르는 일에서 센 것이면 가린다.
    private func leave(_ s: String, _ step: Step, _ walk: inout Walk, now: Date) {
        walk.left = nil
        // 되짚을 때를 말하지 않았다 — 뒤에 선 작은 때(「그해 여름」)도 어느 해의 것인지 모른다
        if step.pointing, step.calendar { return walk.edits.append((step.spot.lowerBound..<narrowEnd(s, step), SpanReader.unknownMark)) }
        let head = s[..<step.spot.lowerBound], rest = s[step.spot.upperBound...]
        // 말한 때가 있는데 가장 가까운 앞 일의 날을 모르면 지난 일의 거리를 지금에서 읽지 않는다
        let lost = walk.lost && !walk.times.isEmpty && linkedTail(rest) == .past
        let apart = direction == .past && (strays(step, head, rest) || !Rx.has(String(rest.prefix(12)), p.ownDay) && saysPastTime(after: rest, now: now))
        if lost || apart || waits(step, head) { walk.edits.append((step.spot, SpanReader.hole)) } else { walk.left = step }
    }

    /// 거리 `step` 앞에서 새로 말한 셀 자리를 든다 — 없으면 들고 온 것 그대로다.
    private func meet(_ s: String, _ step: Step, _ walk: inout Walk, now: Date, _ context: SpokenReading.Context) {
        let ahead = walk.left.flatMap { $0.loose ? nil : $0.spot.upperBound }
        if let found = lastOrigin(s, (walk.left?.spot.lowerBound ?? walk.from)..<step.spot.lowerBound, after: walk.origin?.span, now: now, context: context) {
            walk.lost = found.lost
            if var new = found.origin {
                new.ahead = ahead != nil && new.piece.upperBound == ahead
                if let at = walk.origin, let same = joined(at, new, between: s[at.piece.upperBound..<max(at.piece.upperBound, new.piece.lowerBound)]) {
                    walk.origin = same
                } else if !new.ahead || !saysPast(after: s[step.spot.upperBound...]) {
                    // 지난 일은 지금에서 센 거리에서 세지 않는다
                    walk.origin = new
                }
            }
            walk.times += found.times.filter { $0.upperBound != ahead }
        }
        walk.from = step.spot.upperBound
    }

    /// 가른 대로 바꿀 자리를 더한다 — 센 답과 물음은 다음 거리의 셀 자리가 된다.
    private mutating func settle(_ verdict: Verdict, _ s: String, _ step: Step, _ at: Origin, _ walk: inout Walk, now: Date, _ context: SpokenReading.Context) {
        switch verdict {
        case .unread: break
        case .said: walk.edits.append((step.spot, SpanReader.hole))
        case .until:
            // 「N 뒤까지」는 일의 끝이다 — 말한 때가 답이고(「…부터 일했고 사흘 뒤까지 쉬었다」), 다음 거리는 그 끝에서 센다
            let found = step.total.flatMap { reading(s, step, at, $0, now: now) }
            walk.edits.append((step.spot.lowerBound..<(found?.end ?? step.spot.upperBound), SpanReader.hole))
            if let found, case .span = found.answer { walk.origin = Origin(base: found.base, answer: found.answer, piece: at.piece.lowerBound..<found.end, phrase: found.phrase) }
        case .now, .modifier:
            // 앞 마디를 통째로 가린다 — 사건 낱말(「이사했고」)이 남으면 거리가 그 사건에 걸린다
            let open = direction == .past ? sentenceStart(s, before: step.spot.lowerBound, from: s.startIndex) ?? s.startIndex : s.startIndex
            // 지난 일의 글에서 앞 문장에 말한 때가 따로 있으면 그 때가 이 글의 때다 — 이 문장의 때와 거리만 가린다. 이름씨를 꾸미는 때는 이 글의 때가 아니다
            walk.stood = walk.stood || (walk.times + [at.piece]).contains { $0.upperBound <= open && !belongsToNoun(String(s[$0.upperBound...].prefix(SpanReader.tailReach))) }
            let hide = (walk.times + [at.piece.lowerBound..<step.spot.lowerBound]).filter { !walk.stood || $0.lowerBound >= open }
            walk.edits += (hide + (walk.stood ? [step.spot] : [])).map { (at: $0, new: SpanReader.hole) }
            (walk.origin, walk.times) = (walk.stood ? walk.origin : nil, [])
        case .unknown:
            let piece = at.piece.lowerBound..<step.spot.upperBound
            if let key = lastEvent(String(s[at.piece.upperBound..<step.spot.lowerBound]), after: 0)?.event?.key {
                walk.origin = counting(.ask(.needsAnchor, key, []), base(nil, said: nil, context), piece, at.phrase, &walk.edits)
            } else {
                walk.edits.append((piece, SpanReader.unknownMark))
                (walk.origin, walk.lost) = (nil, true)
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
        guard let (range, g, pattern) = best, let said = g[pattern == p.stepNamed ? 1 : 0].map({ String(s[$0]) }) else { return nil }
        if pattern == p.stepNamed {
            guard let row = words.steps.first(where: { Rx.has(said, "^(?:" + $0.pattern + ")$") }) else { return Step(spot: range, total: nil) }
            var total = Total()
            total.add(row.distance, row.back ? .before : .after, soft: false)
            let ofNow = row.ofNow == true && g[0] == nil
            return Step(spot: range, total: total, pointing: !ofNow, onward: g[0] != nil || row.same, loose: ofNow, calendar: true, same: row.same)
        }
        let early = pattern == p.stepEarly, back = early || pattern == p.stepBefore, way = g[2].map { String(s[$0]) } ?? ""
        var total: Total?
        if !Rx.has(said, p.countedFew), let n = words.distance(said, nth: Rx.has(way, p.stepNth)) {
            var t = Total()
            t.add(n, back ? .before : .after, soft: g[1] != nil || g[3] != nil)
            total = t
        }
        return Step(spot: range, total: total, pointing: back, onward: back, again: Rx.has(way, p.againWay), early: early)
    }

    // ── 무엇에서 세는가
    /// 가름이 함께 보는 것 — 셀 자리와 거리 사이 · 뒤의 글.
    private struct Gap {
        /// 사이의 글 · 그 끝의 `originReach` 글자 · 거리 뒤의 글.
        let whole: Substring, between: String, rest: Substring
        /// 오늘 · 셀 자리의 첫 날.
        let today: D, first: D?
        /// 오늘 뒤로 셀 수 없는 지난 일인가 · 앞의 때가 앞날인가.
        let happens: Bool, coming: Bool
        /// 앞의 때가 이름씨를 꾸미면 그 뒤에 때를 말하지 않은 다른 일이 있는가 · 사이에 끝난 일이 있는가.
        let deed: Bool?, closed: Bool
    }
    private func gap(_ s: String, _ step: Step, _ at: Origin, now: Date) -> Gap {
        let whole = s[at.piece.upperBound..<step.spot.lowerBound], between = String(whole.suffix(SpanReader.originReach)), rest = s[step.spot.upperBound...]
        // 토막이 일까지 들었으면(「3월에 이사했다. 만난 친구를 …」) 그 뒤의 꾸밈말은 그 때에 걸리지 않는다
        let deed = at.event && at.mark == nil ? nil : describesNoun(String(whole.prefix(SpanReader.originReach)))
        // 앞일의 글에서도 지난 꼴의 말에 붙은 때(「2월에 주문한」)는 지난 때다
        let coming = (at.first ?? d(now)) > d(now) && !(direction == .future && at.base.said?.bare == true && (deed != nil || saysPast(between)))
        return Gap(whole: whole, between: between, rest: rest, today: d(now), first: at.first, happens: direction == .past && saysPast(after: rest), coming: coming,
                   deed: deed, closed: closes(in: between) || Rx.has(between, p.stepInstead))
    }

    /// `beside` = 셀 자리보다 앞에 다른 때를 말했는가.
    private func verdict(_ s: String, _ step: Step, _ at: Origin, beside: Bool, now: Date, _ context: SpokenReading.Context) -> Verdict {
        let gap = gap(s, step, at, now: now), rest = gap.rest
        if Rx.has(String(rest.prefix(8)), p.stepEnd) {
            return gap.coming || linkedTail(rest) != .past ? .unread : gap.closed || at.event || at.mark != nil && !opensRange(gap.between) ? .until : gap.deed != nil ? .said : .unread
        }
        if let base = stated(step, at, gap) { return base }
        if step.same, let x = at.span ?? at.base.said, let unit = step.total?.unit, !Base.fits(x, unit) { return .said }
        // 쉼표로 끊은 때는 뒤에 말한 일의 때다 — 제 사건에서 센 거리(「2080년 3월, 입사한 지 두 달 만에 그만뒀다」)는 그 때에서 세지 않는다
        if !gap.closed, Rx.has(String(s[at.piece.lowerBound..<step.spot.lowerBound].suffix(SpanReader.tailReach)), p.wholeTime) { return .said }
        if let bar = barred(s, step, at, gap) ?? (gap.first == gap.today && !gap.happens && Rx.strip(gap.between).hasSuffix(words.from) ? .unread : nil) { return bar }
        if namesTheDay(s, from: at.piece.upperBound, to: step.spot.upperBound) { return .said }
        // 「두 달 뒤가 아니라 …」의 거리는 이 글의 일의 때가 아니다
        let why = Rx.has(String(rest.prefix(10)), p.stepAgainst) ? .unreal : aside(rest, before: gap.between)
        // 말한 때가 없는 자리(기록의 사건)는 이 글의 일이 일어난 때일 때만 센다
        if at.base.said == nil, at.answer == nil, why != nil || step.total == nil { return .unread }
        if staysNow(step, at, gap, why) { return .unread }
        if Rx.has(gap.between, p.stepNow) { return why != nil && direction == .past ? .said : .now }
        if let why {
            if gap.coming && why == .told { return .count }
            if direction == .future && !gap.coming && why != .unreal { return .now }
            return gap.deed == true ? .unknown : .said
        }
        // 「사흘 동안 일했고 이틀 뒤」는 그 동안이 끝난 날에서 센다 — 그 날을 말하지 않았다(「10년 동안 다닌 회사를 그만뒀고」의 동안은 그 회사의 것이다)
        if Rx.all(gap.between, p.stepLength).contains(where: { !belongsToNoun(String(gap.between[$0.upperBound...])) }) { return .said }
        return countedFrom(s, step, at, gap, beside: beside, context)
    }

    /// 「N 먼저 · 앞서 · 일찍」의 가름 — 앞의 때가 이름씨의 날이거나(「마감이 30일이었는데 사흘 먼저 냈다」) 끝난 일 뒤에 다른 사람 · 일이 새로 섰으면(「3월에 입사했는데 친구가 두 달 먼저 들어왔다」)
    ///   그 때에서 거꾸로 센다. 같은 마디의 때와 다른 것에 견준 말(「어제 예정보다 이틀 먼저 왔다 · 아이가 2주 일찍 나왔다」)과 고쳐 말한 앞 거리(「이틀 먼저 말고 사흘 먼저」)는 거리가 아니라 nil.
    ///   한 사람의 다른 두 일이거나, 며칠인지 모르거나, 지난 일인데 센 날이 아직 오지 않았거나(해를 밝힌 때는 아니다), 앞일인데 센 날이 이미 지났으면(「내일이 마감인데 사흘 먼저 낼 거다」) 그 날을 모른다.
    private func led(_ s: String, _ step: Step, _ at: Origin, now: Date) -> Verdict? {
        let gap = gap(s, step, at, now: now), tail = linkedTail(gap.rest)
        guard gap.deed == nil, ![.noun, .unreal].contains(aside(gap.rest)), !Rx.has(String(gap.rest.prefix(10)), p.stepAgainst) else { return nil }
        let isDay = at.span.map { $0.from == $0.to } ?? false, against = comparesElse(gap.between, head: s[..<at.piece.lowerBound])
        guard !against, namesDay(gap.between, isDay: isDay) || (gap.closed || at.event) && Rx.has(gap.between + s[step.spot], p.otherDoer) else { return isOtherDeed(String(s[at.piece.lowerBound..<step.spot.lowerBound].suffix(SpanReader.originReach)), gap.rest) ? .unknown : nil }
        let told = at.base.said.map { !$0.bare && $0.rule.hasPrefix("absolute") } ?? false
        guard let total = step.total, let first = gap.first, told || !gap.happens || total.early(from: first) <= gap.today else { return .unknown }
        return (tail == .ahead || direction == .future && tail != .past) && !lands(step, at, gap.today) ? .unknown : .count
    }

    /// 밝혀 말한 셀 자리면 그 가름 — 「A로부터 · A에서 · A 기준으로 · A보다」 바로 뒤의 거리는 A 에서 센다. A 가 오늘이면 「지금으로부터」와 같고,
    ///   그 거리가 이 글의 일의 때가 아니거나(「어제로부터 1년 전에 산 …」) 하루가 아닌 때와 견준 것(「작년보다 사흘 뒤에」)이면 날을 모른다.
    private func stated(_ step: Step, _ at: Origin, _ gap: Gap) -> Verdict? {
        guard let a = at.span else { return nil }
        let today = a.from == gap.today && a.to == gap.today
        if Rx.has(gap.between, p.statedBase) {
            if today { return .now }
            let why = aside(gap.rest, before: gap.between), wide = a.from != a.to && Rx.has(gap.between, p.statedCompare)
            return wide || step.total == nil || why == .noun || why == .unreal ? .unknown : .count
        }
        // 「오늘부터 1년 전에 만났다」는 오늘에서 세고, 「오늘부터 1년 전 일기를 읽기 시작했다」의 오늘은 시작한 때다
        guard today, step.pointing, !step.calendar, Rx.has(gap.between, p.statedToday) else { return nil }
        return Rx.has(String(gap.rest.prefix(8)), p.eventTime) && aside(gap.rest) == nil ? .now : .unread
    }

    /// 지금에서 센 것과 같은 거리인가 — 오늘에서 센 것 · 오늘이 든 때(「오늘 · 올해」)는 뒤가 지난 일일 때만 센다(지난 일의 글에서 이 글의 일이 아닌 거리는 그 때 그대로다) · 지금에서 세어도 앞의 때보다 뒤인 나란한 앞일.
    private func staysNow(_ step: Step, _ at: Origin, _ gap: Gap, _ why: Aside?) -> Bool {
        let today = gap.first == gap.today, near = today || at.span.map { $0.from <= gap.today && gap.today <= $0.to } ?? false
        if near, !(step.onward && direction == .future), why == nil || direction == .future, today ? !gap.happens : !saysPast(after: gap.rest) { return true }
        guard at.ahead, let x = at.base.said else { return false }
        return step.total.map { $0.early(from: gap.today) > x.from } ?? true
    }

    /// 이 글에서 일어난 일(이나 앞일)의 거리를 무엇에서 세는가.
    private func countedFrom(_ s: String, _ step: Step, _ at: Origin, _ gap: Gap, beside: Bool, _ context: SpokenReading.Context) -> Verdict {
        if step.same { return .count }
        let (between, rest, coming) = (gap.between, gap.rest, gap.coming)
        // 말한 때의 「A부터 N 뒤」는 읽는 차례(`sinceStart`)가 센다 — 고름으로 이은 것과 A 가 이미 센 때나 묻는 때인 것(「두 달 뒤부터 사흘 뒤에」)만 여기서 센다
        let starts = startsHere(between)
        let runs = gap.happens && step.total.map { t in gap.first.map { t.early(from: $0) > gap.today } ?? false } ?? false
        if starts, !runs, at.answer == nil, Rx.has(String(s[step.spot]), p.fromNow), !leadsChoice(rest) { return .unread }
        if linkedTail(rest) == .ahead {
            // 「내년 달력을 다음 달에 살 거야」 — 앞의 때에 일이 없으면 「다음 달」은 지금의 다음 달이다
            if step.loose, !gap.closed, !at.event, at.mark == nil { return .unread }
            return coming || step.pointing && lands(step, at, gap.today) ? .count : step.pointing ? .unread : .now
        }
        let present = endsPresent(rest)
        // 때와 거리만 나란한 말은 뒤가 지난 일일 때만 센다
        if !starts, !step.pointing, Rx.has(between, p.stepBare), present || Rx.strip(String(rest.prefix(SpanReader.tailReach))).count < 2 { return .unread }
        if present, !coming, !step.pointing { return direction == .future ? .now : .unread }
        // 「다음 주」는 앞의 때에 일어난 일이 따로 있을 때만 거기서 센다(「그저께 형은 편지를 다음 주에 받았다」는 때가 둘이다)
        if step.loose, coming && !gap.happens || present || gap.deed == nil && !gap.closed && !at.event && at.mark == nil && !isChoice(between, after: at.phrase) { return .unread }
        if beside && !at.event && Rx.has(between, p.restates) || staysSaid(step, at, between, rest) || drifts(step, at, between, context) { return .said }
        if gap.deed == true { return .unknown }
        // 앞일의 글에서 지난 때가 이름씨를 꾸미기만 하면(「지난주에 산 우유 사흘 뒤 만료」) 셀 자리가 아니다 — 뒤를 지난 일로 말하지 않았으면 지금에서 센다
        let memo = direction == .future && !coming && !step.pointing && !gap.closed && !at.event && at.answer == nil && at.base.said?.rule.hasPrefix("relative") == true
        return memo && belongsToNoun(String(gap.whole.prefix(SpanReader.originReach))) && !saysPast(after: rest) ? .modifier : .count
    }

    /// 앞의 때에서 간 걸음이 오늘이나 그 뒤에 닿는가 — 앞일은 지난 때에 닿지 않는다(「재작년에 이사했고 그다음 달에 결혼할 거야」).
    private func lands(_ step: Step, _ at: Origin, _ today: D) -> Bool {
        step.total.map { $0.late(from: at.span?.to ?? at.base.days.last ?? today) >= today } ?? false
    }

    /// 셀 자리가 아니면 그 가름 — 앞 걸음이 지금에서 세게 둔 것 · 「A부터 B까지」의 구간은 읽는 차례가 읽고, 맞세워 뺀 때(「3월 말고 두 달 뒤에 갈래」)는 앞일이면 가리고 지금에서 센다(지난 일이면 그 때에서 센다).
    private func barred(_ s: String, _ step: Step, _ at: Origin, _ gap: Gap) -> Verdict? {
        // 낱말을 가른 자리(「25일 |전날」)는 가린 토막(뒤에 빈칸이 선다)이 아니다
        let between = gap.between, hidden = between.hasSuffix(" ") && between.trimmingCharacters(in: .whitespaces).hasSuffix(SpanReader.gap)
        if hidden || inRange(s, at, between, gap.rest) { return .unread }
        // 앞의 때를 가리키는 말(「8월 14일 말고 그다음 날에」)은 뺀 때에서 센다
        guard Rx.has(between, p.stepAgainst), !corrects(at, between), !step.pointing else { return nil }
        return direction == .future ? .now : gap.coming || !done(gap.rest) ? .unread : nil
    }
    /// 앞의 거리를 고쳐 말했는가(「두 달 뒤가 아니라 석 달 뒤에」).
    private func corrects(_ at: Origin, _ between: String) -> Bool { at.mark != nil && Rx.has(between, p.stepInstead) }
    /// 앞 거리와 같은 자리에서 셀 거리인가 — 고쳐 말했거나, 사이에 일이 없이 고르거나 늘어놓았다(「사흘 뒤에도 열흘 뒤에도」). 「그다음 달」과 「두 달 뒤부터 사흘 뒤」는 앞 거리에서 센다.
    private func besides(_ step: Step, _ at: Origin, _ between: String) -> Bool {
        at.mark != nil && !step.onward && (corrects(at, between) || !acts(between) && !startsHere(between))
    }

    /// 셀 자리 뒤에 날을 모르는 다른 일이 있는가 — 「한참 뒤에 취직했다 · 추석에 청혼했다」 · 생년을 모르는 나이의 일. 날로 세지 않으면 「며칠 뒤」는 없는 것과 같다.
    private func drifts(_ step: Step, _ at: Origin, _ between: String, _ context: SpokenReading.Context) -> Bool {
        let later = { (r: Range<String.Index>) in at.event || self.acts(String(between[..<r.lowerBound])) }
        let days = step.total.map { $0.unit < .month } ?? true
        if (days ? [p.vagueStep, p.yearlyDay, p.vagueDays] : [p.vagueStep, p.yearlyDay]).contains(where: { Rx.all(between, $0).contains(where: later) }) { return true }
        guard context.birth == nil, Rx.has(between, p.lifeSign), case .ask(.needsBirth, _, _, let r)? = lifeRead(Rx.strip(between), raw: between, context) else { return false }
        let age = SpanReader.unstripped(between, r, in: Rx.strip(between))
        return later(age) && !belongsToNoun(String(between[age.upperBound...]))
    }

    /// 일어난 일의 거리인데도 앞의 때 그대로인가 — 「N 만에」는 앞 마디의 일에서 세지만, 때와 같은 마디면(「3월에 3년 만에 고향에 갔다」) 그 때의 일이고 다시 만난 일이면 지난번부터 센 길이다.
    ///   센 때가 옛일을 꾸미면(「결혼하고 한 달 뒤에 갔던 곳에 가서 두 달 뒤에」) 그 센 답 그대로다.
    private func staysSaid(_ step: Step, _ at: Origin, _ between: String, _ rest: Substring) -> Bool {
        if step.again, !at.event && !acts(between) || reunites(rest) { return true }
        return at.mark != nil && Rx.has(between, p.pastPlace)
    }

    /// 때와 거리 사이에 일이 있는가 — 풀이말 · 이름씨를 꾸미는 말(「2087년에 빌린 돈을 4년 만에」) · 쉼표나 마침표로 맺은 이름씨(「3월 입학. 3년 만에」).
    private func acts(_ between: String) -> Bool {
        let said = SpanReader.afterParticle(between).map(String.init)
        return closes(in: said.joined(separator: " ")) || said.indices.contains { k in Rx.has(said[k], p.clauseEnd) || Rx.has(said[k], p.openVerb) || adnominal(said, k, timed: true) != nil }
    }
    /// 셀 자리를 말하지 않은 지난 일의 거리인가(「차를 샀는데 일주일 뒤에 팔았다」 · 「그 사흘 전에 만났다」) — 지금에서 세면 그 일의 날이 아니다.
    ///   제 때를 지닌 지금 꼴의 마디(「일주일 뒤가 시험인데 공부를 안 했다」)와 옮긴 끝(「한 달 뒤로 미뤘다」)은 지금에서 센 앞날이고, 「결혼부터 두 달 뒤에」는 그 사건의 날을 묻는다.
    private func strays(_ step: Step, _ head: Substring, _ rest: Substring) -> Bool {
        guard step.total != nil, !step.calendar, !step.again, ![p.movedTo, p.ownDay].contains(where: { Rx.has(String(rest.prefix(12)), $0) }), ![p.eventFrom, p.stepNow].contains(where: { Rx.has(String(head.suffix(SpanReader.near)), $0) }),
              linkedTail(rest) == .past, saysPast(after: rest), aside(rest) == nil else { return false }
        let first = SpanReader.afterParticle(tail(rest).text).map { $0.trimmingCharacters(in: .punctuationCharacters) }.first { closes($0) || Rx.has($0, p.ownTense) }
        return first.map { SpanReader.pastPredicate($0) || !Rx.has($0, p.ownTense) } ?? true
    }
    /// 거리가 날을 말하지 않은 일에 걸렸는가(「합격하면 3일 뒤에 · 방학하고 일주일 뒤에」) — 그 날을 모른다.
    private func waits(_ step: Step, _ head: Substring) -> Bool { !step.calendar && [p.ifNow, p.planDone].contains { Rx.has(String(head.suffix(SpanReader.near)), $0) } }
    /// 걸음과 그 뒤에 선 작은 때(「그해 여름 · 이듬해 5월 · 그 주 금요일」)의 끝.
    private func narrowEnd(_ s: String, _ step: Step) -> String.Index {
        let after = String(s[step.spot.upperBound...].prefix(16)), unit = step.total?.unit ?? .day
        let found = (unit == .week ? [p.stepWeekday] : unit == .day ? [] : [p.stepDay, p.stepNarrow]).lazy.compactMap { Rx.first(after, $0) }.first
        return found.map { s.index(step.spot.upperBound, offsetBy: after.distance(from: after.startIndex, to: $0.range.upperBound)) } ?? step.spot.upperBound
    }
    /// 셀 자리나 거리가 「A부터 B까지」의 구간에 드는가 — 하루 안의 구간(「아침부터 저녁까지」)은 그 날이다.
    private func inRange(_ s: String, _ at: Origin, _ between: String, _ rest: Substring) -> Bool {
        if opensRange(between) { return !Rx.has(Rx.strip(between), p.withinDay) && (Rx.holds(between, words.until) || Rx.has(String(rest.prefix(SpanReader.tailReach)), p.stepUntil)) }
        return Rx.strip(between).hasPrefix(words.until) && Rx.holds(String(s[..<at.piece.lowerBound].suffix(SpanReader.originReach)), words.from)
    }

    // ── 답
    /// 그 자리에서 센 답 · 셀 자리 · 낸 글 · 토막의 끝 — 뒤에 선 달 · 계절(「3년 뒤 5월」 · 「이듬해 봄」)로 좁히고, 고른 두 때(「3월이나 두 달 뒤」 · 「사흘 뒤인가 열흘 뒤」)는 둘을 함께 낸다. 세지 못하면 nil.
    private func reading(_ s: String, _ step: Step, _ at: Origin, _ total: Total, now: Date) -> (answer: Counted.Answer, base: Base, phrase: String, end: String.Index)? {
        let end = step.spot.upperBound, phrase = at.phrase + Rx.strip(String(s[step.spot])), between = String(s[at.piece.upperBound..<step.spot.lowerBound])
        var from = at.base
        if !besides(step, at, between) {
            switch at.answer {
            case .span(let reached)?: from = Base(key: from.key, days: [], said: reached)
            case .ask?: return at.answer.map { ($0, from, phrase, end) }
            case nil: break
            }
        }
        if step.calendar { from = from.opened(total.unit) }
        guard let found = outruns(from, s[end...], now: now) ? .ask(.conflict, nil, []) : answer(from, total, phrase: phrase, now: now) else { return nil }
        if step.again, case .ask = found { return nil }
        var (answer, more) = narrowed(found, total, s[end...], now: now)
        if isChoice(between, after: at.phrase), let former = at.answer ?? at.base.said.map({ .span($0) }) {
            guard case .span(let a) = former, case .span(let b) = answer else { return nil }
            answer = either(a, b, phrase: phrase)
        }
        return (answer, from, phrase + Rx.strip(String(s[end...].prefix(more))), s.index(end, offsetBy: more))
    }

    /// 고름으로 이은 두 때 — 맞닿으면 합친 구간(흐림) · 떨어지면 그 둘을 묻는다.
    private func either(_ a: S, _ b: S, phrase: String) -> Counted.Answer {
        guard var both = SpanReader.joint(a, b) else { return .ask(.conflict, nil, [a, b].map(finish)) }
        both.phrase = phrase
        return .span(both)
    }
}
