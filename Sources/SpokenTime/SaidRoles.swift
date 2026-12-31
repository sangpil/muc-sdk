import Foundation
import SpokenBase

// 때가 맡은 일 — 문장에 선 때마다 무엇의 때인지 먼저 정한다(고르는 손은 `SaidChoice.swift`).
//   뒤의 때부터 본다. 때 뒤의 낱말을 차례로 걸어 처음 만나는 꾸밈말 · 옮긴 말 · 풀이말이 그 때가 걸린 말이다. 안쪽 때가 이미 걸린 꾸밈말과 옮긴 말은
//   건너뛴다(「오늘 [어제 남은] 밥을 먹었다」의 오늘은 「먹었다」의 때다) — 두 때가 겹치면 함께 걸린다(「2010년 대학 때 만난 친구」).
//   풀이말을 만나지 못하면 문장의 끝 낱말이 풀이말이다 — 모르는 풀이말 때문에 때를 가리지 않는다. 가리는 근거는 꾸밈말을 알아본 것뿐이다.
//   「엔 · 에는 · 은 · 는 · 도 · 쉼표」가 붙은 때는 으뜸 마디의 것이라 꾸밈말과 옮긴 말을 지나간다.

extension SpanReader {
    /// 때가 맡은 일 — 풀이말의 일이 일어난 때 · 이름씨에 딸린 때(꾸밈말의 꼴) · 옮긴 말이나 하려는 일의 때 · 견주거나 말에 오른 때.
    enum Duty { case deed, noun(Adnominal?), told, aside }
    /// 걸린 풀이말이 말하는 때 — 지난 일 · 앞일 · 계획 · 지금 꼴 · 말끝으로 모른다(「… 청소」).
    enum Tense { case past, ahead, planned, present, open }

    /// 때 하나와 그 맡은 일.
    struct Stand {
        var time: Mention
        var duty = Duty.deed
        /// 걸린 낱말의 번호 — 낱말에 걸리지 않으면(「작년의 · 어제처럼」) -1.
        var verb = -1
        /// 풀이말의 때로 또렷한 정도 — 3 토씨가 붙었거나 바로 뒤가 풀이말 · 2 이름씨 앞에 선 날 낱말 · 1 토씨 없이 이름씨 앞 · 0 때가 적힌 것이나 「그」 앞(「작년 사진 · 3년 전 그 가게」).
        var clear = 3
        var tense = Tense.open
        /// 걸린 말이 뒤의 일과 함께 일어난 일인가(「청소하다가 · 걸으면서 · 밥 먹을 때」).
        var beside = false
        /// 들은 지난 일인가(「지었대요」) · 하지 못한 일인가(「못 갔다 · 가지 않았다」).
        var heard = false, isUndone = false
        /// 꾸민 이름씨가 글의 화제인가(「어제 본 영화는」).
        var isTopic = false
        /// 다른 때와 이어 말했는가(「재작년 그리고 올해」).
        var paired = false
        /// 때가 스스로 풀이말인가(「생일이 어제였는데 · 작년일 거야」) · 「부터」가 붙어 그때 시작한 일인가(「어제 저녁부터」).
        var isPredicate = false, isSince = false
        /// 풀이말의 말끝에 매이지 않는 때인가 — 앞날이어도 지난 풀이말과 어긋나지 않는다(`isFree`).
        var isFree = false
        /// 풀이말이 그 때에 일어난 일을 말하는가(「내일 결혼했다 · 지난주에 이사할 거다」) — 때가 이것뿐인데 말끝과 어긋나면 묻는다(`isThen`).
        var isThen = false
        /// 이 때에 딸린 해 없는 작은 때(「두 해 뒤 여름」의 여름 · 「5년 전에, 3월에」의 3월) — 이 때 안의 것이다.
        var inner: Mention?
        /// 사건의 날(기록) — 때를 딸린 달로 옮겨 놓은 것만.
        var recorded: D?
        /// 이 때의 자리 — 딸린 때까지.
        var mask: [Range<Int>] { time.mask + (inner?.mask ?? []) }

        var isDeed: Bool { if case .deed = duty { true } else { false } }
        var isNoun: Bool { if case .noun = duty { true } else { false } }
        var isAside: Bool { if case .aside = duty { true } else { false } }
        var isTold: Bool { if case .told = duty { true } else { false } }
        var isComing: Bool { if case .noun(.coming) = duty { true } else { false } }
        var isDone: Bool { if case .noun(.done) = duty { true } else { false } }
    }

    /// 문장 하나의 낱말들 — 가린 토막만인 낱말은 뺀다.
    struct Clause {
        let chars: [Character]
        let own: Range<Int>
        let spots: [Range<Int>]
        /// 문장 부호를 뗀 낱말.
        let said: [String]
        /// 때가 든 낱말의 번호 · 그 가운데 온전히 때인 낱말(「스무 살 때 · 사흘 뒤」)의 번호 — 풀이말로 보지 않는다. 사건 말(「결혼하고」)은 풀이말이기도 하다.
        let timed: Set<Int>, whole: Set<Int>

        init(_ chars: [Character], _ own: Range<Int>, times: [Mention]) {
            var spots: [Range<Int>] = [], at = own.lowerBound
            while let start = chars[at..<own.upperBound].firstIndex(where: { $0 != " " }) {
                let end = chars[start..<own.upperBound].firstIndex(of: " ") ?? own.upperBound
                if chars[start..<end].contains(where: SpanReader.isSaid) { spots.append(start..<end) }
                at = end
            }
            self.chars = chars
            self.own = own
            self.spots = spots
            said = spots.map { String(chars[$0]).trimmingCharacters(in: .punctuationCharacters) }
            timed = Set(spots.indices.filter { i in times.contains { $0.mask.contains { $0.overlaps(spots[i]) } } })
            whole = Set(spots.indices.filter { i in times.contains { !$0.isEvent && $0.mask.contains { $0.lowerBound <= spots[i].lowerBound && spots[i].upperBound <= $0.upperBound } } })
        }
        /// 낱말 `k` 가 때 `m` 의 낱말인가.
        func covers(_ m: Mention, _ k: Int) -> Bool { spots.indices.contains(k) && m.mask.contains { $0.overlaps(spots[k]) } }
        var last: Int { said.count - 1 }
        func text(_ r: Range<Int>) -> String { String(chars[r.clamped(to: own)]) }
        func after(_ m: Mention) -> String { text(min(m.mask.last!.upperBound, own.upperBound)..<own.upperBound) }
        /// 때 `a` 와 그 뒤에 끝나는 때 `b` 사이의 글 — `b` 가 `a` 를 사이에 둔 흩어진 때면(「작년 [토요일에] 친구와 5월에」) `a` 뒤에 선 토막까지다.
        func between(_ a: Mention, _ b: Mention) -> String { b.parts.first { $0.lowerBound >= a.hi }.map { text(a.hi..<$0.lowerBound) } ?? "" }
        func word(_ k: Int) -> String { said.indices.contains(k) ? said[k] : "" }
    }

    /// 문장 하나의 때들이 맡은 일(나온 차례).
    func stands(_ times: [Mention], in c: Clause) -> [Stand] {
        var out: [Stand] = []
        for m in times.sorted(by: { $0.mask.last!.upperBound > $1.mask.last!.upperBound }) {
            var x = stand(m, in: c, inner: out)
            if let next = out.first, m.hi <= next.time.lo {
                // 셈한 때와 맞닿은 밝힌 해가 어긋나면(「고3 때 2071년에 옮겼다」) 말한 해다
                if m.life, !m.isCounted, next.isDeed, isTold(next.time), apart(m, next.time) ?? false, Rx.has(c.text(m.mask.last!.upperBound..<next.time.lo), p.closeTime) { continue }
                if let lead = leads(m, next, in: c) {
                    var time = m
                    // 사건에 딸린 달은 그 뒤로 처음 오는 달이다
                    if lead == .whole, m.isEvent, let s = m.s, let b = next.time.s, let only = placements(b, in: s).first { (time.s, time.merged) = (only, true) }
                    x = Stand(time: time, duty: next.duty, verb: next.verb, clear: next.clear, inner: lead == .whole ? next.time : nil, recorded: time.merged ? m.s?.from : nil)
                    out.removeFirst()
                } else if joins(c.text(m.hi..<next.time.lo), c.after(next.time)) {
                    // 이은 두 때는 같은 말에 함께 걸린다
                    (out[0].clear, out[0].paired) = (3, true)
                    x = Stand(time: m, duty: next.duty, verb: next.verb, paired: true)
                }
            }
            // 사건 말이 이 때의 풀이말인데 기록의 날과 어긋나면(「2085년에 결혼하고 5월에 이사했다」) 밝힌 때가 그 일의 때다 — 사건에 딸렸던 달은 남는다
            let verb = x.verb
            if x.isDeed, !m.isEvent, let s = m.s, let i = out.firstIndex(where: { x in x.time.isEvent && !x.time.isCounted && c.covers(x.time, verb) && (x.recorded ?? x.time.s?.from).map { $0 < s.from || $0 > s.to } ?? false }) {
                let event = out.remove(at: i)
                if let small = event.inner { out.insert(Stand(time: small, verb: event.verb, tense: event.tense), at: i) }
            }
            if !x.isTold { x.tense = tense(x, in: c) }
            let word = c.word(x.verb)
            x.beside = x.isDeed && (Rx.has(word, p.besideLink) || Rx.has(c.word(x.verb + 1), p.whenNext)) && !c.after(m).hasPrefix(words.from)
            x.heard = x.isDeed && Rx.has(word, p.heardPast) && SpanReader.pastPredicate(word)
            // 「밤새 안 자고 조립했다」의 때는 뒤에 다른 때가 없으면 이어 한 일의 때다
            let goesOn = x.verb < c.last && Rx.has(word, p.goesOn) && !SpanReader.pastPredicate(word) && !out.contains { $0.isDeed && $0.verb > x.verb }
            x.isUndone = x.isDeed && !goesOn && Rx.has(c.word(x.verb - 1) + " " + word, p.notDone)
            x.isTopic = x.isDone && x.verb >= 0 && Rx.has(nounEnd(c.said, x.verb), p.topicEnd)
            x.isSince = rest(m, in: c).tail.hasPrefix(words.from)
            x.isFree = isFree(x, in: c)
            x.isThen = isThen(x, in: c)
            out.insert(x, at: 0)
        }
        return out.filter { day in !day.time.isWeekday || !out.contains { yields(day, to: $0, in: c) } }
    }
    /// 요일 `day` 가 다른 때 `x` 에 지는가 — 그 요일은 따로 견줄 일의 때가 아니다.
    private func yields(_ day: Stand, to x: Stand, in c: Clause) -> Bool {
        let isFirst = x.time.lo < day.time.lo
        // 큰 때 뒤에서 요일끼리 견주면(「작년에 평일엔 일하고 주말엔 공부했다」) 뒤의 요일도 그 때 안의 날이다
        if isFirst, x.isDeed, x.time.needsBirth || x.time.s.map({ $0.to >= $0.from.adding(.day, 6) }) ?? false, Rx.has(c.between(x.time, day.time), p.weekPart) { return true }
        // 날 낱말과 그날이 아닌 요일은 한 일의 때일 수 없다 — 요일이 날 낱말에 바로 붙었거나(「어제 토요일에 시험이라 공부했다」) 앞에 따로 섰으면(「토요일에 병원 예약을 어제 했다」) 요일은 다른 말의 때다.
        //   요일에 벌어졌다고밖에 읽을 수 없는 일(「어제 토요일에 배를 탔다」) · 사이에 다른 말이 낀 「어제 사진을 토요일에 봤다」 · 날 낱말 뒤에 꾸밈말일지 모르는 말이 선 「토요일에 동무랑 오늘 볶은 콩을 먹자」는 모른다
        guard x.isDeed, day.isDeed, x.verb == day.verb, !x.paired, isToward(x), isOther(x.time, day.time) ?? false else { return false }
        let start = rest(x.time, in: c).start, next = rest(day.time, in: c).start
        let mayModify = { (from: Int) in c.said[min(from, x.verb)..<x.verb].dropLast().contains { self.ending($0) != nil } }
        guard isFirst else { return !c.covers(x.time, next) && !mayModify(start) }
        return c.covers(day.time, start) && !(day.tense == .past && day.isThen && day.verb == c.last && !mayModify(next))
    }

    /// 뒤의 때를 거느린 꼴 — `whole` 큰 때에 이어 말한 해 없는 작은 때(「80년대 어느 5월 · 30년 전 여름」) · `start` 구간의 처음(「3월 2일 (금) — 3월 5일 · 3월에서 5월 사이」)이나 그 날(「100일 전 오늘」).
    private enum Lead { case whole, start }
    /// 뒤의 때가 앞의 때에 딸린 것이면 그 꼴.
    private func leads(_ m: Mention, _ x: Stand, in c: Clause) -> Lead? {
        let next = x.time, between = c.text(m.hi..<next.lo)
        // 「5월 3일~8일 전에」의 뒤는 구간의 끝이 아니라 거리다
        let range = Rx.has(between, p.rangeMark) && !c.text(next.lo..<next.hi).hasSuffix(words.before)
        if range || Rx.has(between, p.rangeBetween) && Rx.has(c.after(next), p.rangeAfter) { return .start }
        guard let b = next.s else { return nil }
        if let a = m.s, !m.life, a.from == a.to, !isDayWord(m), Rx.strip(between).isEmpty, words.dayOffset.contains(where: { $0.value == 0 && $0.word == Rx.strip(b.phrase) }) { return .start }
        guard Rx.has(between, p.innerTime) else { return nil }
        if next.life, !next.isEvent, !next.isCounted, isTold(m), apart(m, next) ?? false { return .start }
        // 토씨 없이 이름씨 앞에 선 달(「사흘 뒤 5월 행사를」)은 그 이름씨의 때다
        return x.clear > 1 && encloses(m, b) ? .whole : nil
    }
    /// 날 낱말이 읽는 방향이나 제 풀이말의 말끝과 맞는가 — 「어제」는 지난 일을 읽거나 「… 했다」면, 「내일」은 앞일을 읽거나 「… 할 거다」면 맞는다.
    private func isToward(_ x: Stand) -> Bool {
        guard let day = words.dayOffset.first(where: { $0.word == Rx.strip(x.time.s?.phrase ?? "") })?.value else { return false }
        return day == 0 || (day < 0 ? direction == .past || x.tense == .past : direction == .future || x.tense != .past)
    }
    /// 해를 밝혀 말한 때(「2085년 · 작년」)인가 — 지금에서 센 해(「3년 전」)는 아니다.
    func isTold(_ m: Mention) -> Bool {
        guard !m.life, let s = m.s, !s.bare, !s.decade else { return false }
        return s.rule.hasPrefix("absolute") || Rx.has(s.phrase, "^(?:" + p.yearWords + ")")
    }
    /// 해 없이 말한 때 `b` 가 `m` 안의 때인가 — 생년을 모르는 나이의 때도 그 안이다.
    func encloses(_ m: Mention, _ b: S) -> Bool { b.bare && (m.s.map { !$0.bare && !$0.bound && !placements(b, in: $0).isEmpty } ?? m.needsBirth) }
    /// 해 없이 말한 때 `b` 를 `a` 안에 놓은 것들(해마다 하나) — 한 해 안의 큰 때가 흐려도(「두 달 뒤에, 정확히 5월 1일에」) 해는 또렷하다. 해와 달을 함께 센 거리(「1년 반 전, 5월에」)는 그것이 닿는 해 안이다.
    func placements(_ b: S, in big: S) -> [S] {
        var a = big
        if Rx.has(a.phrase, p.yearAndMonths) { (a.from, a.to) = (D(a.from.y, 1, 1), D(a.to.y, 12, 31)) }
        return (a.from.y...a.to.y).compactMap { y in
            var x = b
            (x.from, x.to) = (b.from.adding(.year, y - b.from.y), b.to.adding(.year, y - b.from.y))
            (x.rule, x.soft, x.bare, x.phrase, x.parts) = (String(a.rule.prefix { $0 != "+" }), b.soft || a.soft && a.to >= a.from.adding(.month, 6), false, a.phrase + b.phrase, a.parts + b.parts)
            return a.from <= x.from && x.to <= a.to ? x : nil
        }
    }
    /// 두 때 사이가 잇거나 고르는 말뿐인가(「3년 전 봄, 그리고 작년 · 열흘 전에 한 번, 어제 한 번 · 3월에도 5월에도」).
    private func joins(_ between: String, _ after: String) -> Bool {
        let past = { (s: String) in Rx.first(s, self.p.timeRest).map { String(s[$0.range.upperBound...]) } ?? s }
        let rest = past(between)
        return Rx.has(rest, p.joinedOnly) && (Rx.has(rest, p.joinMark) || Rx.has(rest, p.tooTime) && Rx.has(past(after), p.tooTime))
    }

    /// 때 뒤의 말(때에 딸린 「저녁 · 초」는 지난다)과 그 첫 낱말의 번호 — 앞의 때를 「그날」로 되받으면(「작년 오늘, 그날처럼 어제 갔다」) 되받은 말 뒤다.
    private func rest(_ m: Mention, in c: Clause) -> (tail: String, start: Int) {
        let after = c.after(m), said = Rx.first(after, p.timeRest)?.range.upperBound ?? after.startIndex, rest = Rx.next(after, p.takenUp, from: said)?.range.upperBound ?? said
        let from = m.mask.last!.upperBound + after.distance(from: after.startIndex, to: rest)
        return (String(after[rest...]), c.spots.firstIndex { $0.lowerBound >= from } ?? c.spots.count)
    }
    /// 때 하나가 맡은 일 — `inner` = 그보다 뒤에 선 때들.
    private func stand(_ m: Mention, in c: Clause, inner: [Stand]) -> Stand {
        let (tail, start) = rest(m, in: c)
        if Rx.has(tail, p.ofNoun) || Rx.has(tail, p.madeIn) { return Stand(time: m, duty: .noun(Rx.has(tail, p.madeIn) ? .done : nil)) }
        if Rx.has(tail, p.likeTime) || Rx.has(tail, p.topicTime) || Rx.has(tail, p.asSaid) && !isDayWord(m) { return Stand(time: m, duty: .aside) }
        // 풀이말이 된 때(「생일이 어제였는데 · 잔치가 모레라는 말을」)
        let glue = tail.prefix { $0 != " " }.trimmingCharacters(in: .punctuationCharacters)
        if Rx.has(tail, p.timeIs) || glue.count > 1 && (closes(glue) || Rx.has(glue, p.nounIs)) { return Stand(time: m, verb: start - 1, isPredicate: true) }
        // 이음꼴의 사건 말(「결혼하고 · 이사한 뒤」)은 제 풀이말의 때다
        if m.isEvent, let own = [start - 1, start - 2].first(where: { c.covers(m, $0) && breaks(c.said, $0) }) { return Stand(time: m, verb: own) }
        // 때가 적힌 것이나 「그」 앞에 선 때다 — 날 낱말은 이런 말 앞에서도 풀이말의 때로 흔하다(「어제 사진을 봤다 · 어제 그 가게에서 샀다」)
        let owned = (Rx.has(tail, p.agoThing) || Rx.has(tail, p.thatThing)) && !isDayWord(m)
        var x = held(m, in: c, from: start, tail: tail, inner: inner, owned: owned)
        if x.isDeed, owned { x.clear = 0 }
        // 일이 일어난 자리를 꾸민 때(「어제 열린 대회에서 우승했다」)는 그 일의 때이기도 하다 — 그 일에 다른 때가 걸렸거나 다시 간 자리(「작년에 간 식당에서 또」)면 그것에 진다
        if x.isDeed, x.clear > 1, !Rx.has(tail, p.mainTime), let place = (start..<max(start, x.verb)).first(where: { k in modifies(c.said, k, from: start, since: false).map { isPlace((c.said, k, $0)) } ?? false }) {
            x.clear = c.said[place..<x.verb].contains { Rx.has($0, p.againWord) } ? 0 : 1
        }
        // 잡아 둔 일의 때(「12월 여행은 벌써 예약했다」)는 예약한 때가 아니라 그 일의 때다
        if x.isDeed, x.clear < 2, start <= x.verb, Rx.has(c.said[start...x.verb].joined(separator: " "), p.bookedWord) { x.duty = .noun(.coming) }
        return x
    }
    /// 풀이말의 말끝에 매이지 않는 때인가 — 제 때를 지닌 지금 꼴의 마디(「다음 주에 면접이 있어서 · 내일 시험인데 · 잔치가 모레라고」) · 옮긴 끝(「다음 달로 미뤘다」) ·
    ///   앞에 시작해 지금 하는 일(「작년부터 배운다」) · 바람(「내일 갔으면 좋겠다」) · 지금이 든 때(「이번 주말에 등산했다」).
    private func isFree(_ x: Stand, in c: Clause) -> Bool {
        let after = c.after(x.time), word = c.word(x.verb)
        if Rx.has(word, p.ownTense) || x.isPredicate, !SpanReader.pastPredicate(word) { return true }
        if Rx.has(after, p.movedTo) || x.time.s.map({ s in !s.same && words.weekOffset.contains { $0.value == 0 && s.phrase.hasPrefix($0.key) } }) ?? false { return true }
        if x.verb < c.last, Rx.has(word, p.ifPast), !saysPast(after: c.text(c.spots[x.verb].upperBound..<c.own.upperBound)[...]) { return true }
        return x.tense == .present && x.isSince
    }
    /// 풀이말이 그 때에 일어난 일을 말하는가 — 앞날의 일도 지난 말끝으로 말한다(「다음 주에 휴가를 냈다 · 시험이 다음 주였다 · 내일은 온다고 들었다 · 다음 주부터 출근하게 됐다」). 그래서 지난 풀이말은 그 날 벌어졌다고밖에
    ///   읽을 수 없는 것(「결혼했다 · 추웠다 · 비가 왔다」)이 때 바로 뒤나 이름씨와 어찌말 뒤에 섰을 때만이다 — 까닭 · 꾸밈말 · 옮긴 말이 끼면(「다음 주에 시험이라 공부했다 · 일찍 일어나게 일찍 잤다」) 그 때는 그 말의 것이고, 때가 임자말이면(「다음 주가 더 좋았다」) 고른 때다. 모르는 말은 말한 그대로 둔다.
    ///   앞일의 말끝은 이미 시작해 이어 갈 일(「어제부터 사흘 동안 청소해야 한다 · 지난주부터 걸어 다닐 거다」)만 아니다 — 「어제부터 아파서 병원에 가야 한다」의 어제는 아픈 때다.
    private func isThen(_ x: Stand, in c: Clause) -> Bool {
        guard !x.isFree else { return false }
        // 견주거나(「작년만큼만 열리면 좋겠다」) 말에 올린 때(「작년을 잊지 않을 거다」)는 앞으로 할 일의 때가 아니다 — 지난 말끝이면 그 때를 말한 것이다(「시험이 다음 주 같았다 · 다음 주를 비워 뒀다」)
        guard x.isDeed else { return x.tense == .ahead || x.tense == .present && Rx.has(rest(x.time, in: c).tail, p.likeTime) }
        guard x.verb >= 0, x.tense != .present else { return false }
        let end = c.spots[x.verb].upperBound, at = min(x.time.mask.last!.upperBound, end), near = c.text(at..<end)
        if x.tense == .ahead { return !x.isSince || x.verb < c.last && !Rx.has(c.word(x.verb + 1), p.whenNext) && Rx.has(near, p.ownState) }
        // 글의 끝 풀이말이 지난 일이 아니면(「내일은 많이 먹었으니까 굶을 거야 · 다음 주에 갔다 올게」) 앞날의 때는 그 풀이말의 것일 수 있다
        if x.verb < c.last, spoken(c.text(end..<max(end, c.own.upperBound))[...]) != .past { return false }
        // 「갔다 왔으면 좋겠다 · 왔다 갔다 한대」의 갔다는 뒤에 잇는 말이다 — 「갔다 왔다」로 끝난 글만 일어난 일이다
        let next = c.word(x.verb + 1)
        if Rx.has(c.word(x.verb) + " " + next, p.goAndCome), x.verb + 1 < c.last || !Rx.has(next, p.happened) { return false }
        let (tail, start) = rest(x.time, in: c)
        guard !Rx.has(tail, p.asSubject), let deed = Rx.first(near, p.happened)?.range.lowerBound else { return false }
        let head = at + near.distance(from: near.startIndex, to: deed)
        return !c.said.indices.contains { k in k >= start && c.spots[k].upperBound <= head && !c.timed.contains(k) && !isPlain(c.said, k) }
    }
    /// 낱말 `k` 가 때와 풀이말 사이를 가르지 않는 말인가 — 토씨 붙은 이름씨(「산에」) · 어찌말(「일찍」) · 이음꼴이나 꾸밈말로 읽힐 수 없는 이름씨(「밥 먹었다」)다. 「-게」는 아는 어찌말(「늦게」)만이다.
    private func isPlain(_ said: [String], _ k: Int) -> Bool {
        if Rx.has(said[k], p.adverbWord) { return !Rx.has(said[k], p.soThat) }
        return adnominal(said, k) == nil && (Rx.has(said[k], p.plainPart) || Rx.has(said[k], p.bareNoun) && ![4, 8].contains(SpanReader.coda(said[k][...])))
    }
    /// 낱말 `k` 가 묻거나 정할 일인가(「뭐 할지 정했다 · 누가 오는지 물었다」) — 「가지 않았다」는 아니다.
    private func wonders(_ said: [String], _ k: Int) -> Bool {
        guard k + 1 < said.count else { return false }
        let pair = said[k] + " " + said[k + 1]
        guard let stem = Rx.first(pair, p.whetherEnd).map({ pair[..<$0.range.lowerBound] }) else { return false }
        return SpanReader.coda(stem) == 8 || Rx.has(String(stem), p.whetherStem)
    }
    /// 때 뒤의 낱말(`start` 부터)을 걸어 그 때가 걸린 말을 찾은 것.
    private func held(_ m: Mention, in c: Clause, from start: Int, tail: String, inner: [Stand], owned: Bool) -> Stand {
        let main = Rx.has(tail, p.mainTime), bare = tail.isEmpty || tail.hasPrefix(" ")
        var passed: (kind: Adnominal, at: Int)?
        for k in start..<max(start, c.said.count) {
            // 안쪽 때가 걸린 말은 건너뛴다 — 그 때와 겹치면 함께 걸리고, 때가 적힌 것의 때(「작년 사진을 어제 친구를 만나 줬다」)와 맞닿은 때(「십 년 전에 어제 샀는데」)는 그 풀이말을 지나가지 않는다
            if let x = inner.first(where: { $0.verb == k && (!$0.isDeed || k < c.last) }) {
                let stays = !main && x.isDeed && (owned || c.covers(x.time, start) || mayModify(c, from: start, to: x.time))
                // 겹치는지 모르는 때는 맞닿았을 때만(「2010년 대학 때 만난」) 함께 걸린다 — 홀로 선 요일은 그 풀이말의 때와 늘 함께다(「작년 토요일에 친구와 5월에 만났고」)
                if (main || m.isCounted) && !x.isDeed || !stays && apart(m, x.time) ?? !(m.isWeekday && x.isDeed || Rx.strip(c.between(m, x.time)).isEmpty) { continue }
                return Stand(time: m, duty: x.duty, verb: k, clear: x.isDeed && bare ? clearness(m, c, start, k) : 3)
            }
            guard !c.timed.contains(k) else {
                guard !c.whole.contains(k), breaks(c.said, k) else { continue }
                return heldByTime(m, k, in: c, inner: inner)
            }
            // 「3년 전, 그 뒤 작년에」 — 앞의 일은 거기서 끝났다
            if Rx.has(c.said[k] + " " + c.word(k + 1), p.thenWord) { return Stand(time: m, verb: k) }
            // 「팔려고 해 · 팔려고 한 집」은 뒤의 하다가 풀이말이거나 꾸밈말이다
            if Rx.has(c.said[k], p.planLink), Rx.has(c.word(k + 1), p.doesNext) { continue }
            // 「5년 전, 그러니까 3월에」의 그러니까는 때를 다시 말하는 말이다
            if Rx.has(c.said[k], p.restateWord) { continue }
            // 「작년에(도) 그랬듯이」의 때는 견주는 때다 — 「작년엔 늘 그랬듯이」는 뒤의 풀이말에 걸린다
            if k < c.last, Rx.has(c.said[k], p.asBefore), SpanReader.pastPredicate(c.said[k]), !main || Rx.has(tail, p.tooTime) { return Stand(time: m, duty: .aside, verb: k) }
            if m.isWeekday, isToBeDone(c, k) { return Stand(time: m, duty: .told, verb: k) }
            if let kind = modifies(c.said, k, from: start, since: tail.hasPrefix(words.from)) {
                if main { passed = passed ?? (kind, k) }
                if main || isPlace((c.said, k, kind)) { continue }
                // 요일을 바로 꾸민 때(「작년 눈 오던 토요일에 만났다」)는 그 요일과 한 때다
                if let x = inner.first(where: { $0.time.isWeekday && $0.isDeed && c.covers($0.time, k + 1) }) { return Stand(time: m, verb: x.verb) }
                return Stand(time: m, duty: [c.word(k + 1), nounEnd(c.said, k)].contains { Rx.has($0, p.thanEnd) } ? .aside : .noun(kind), verb: k)
            }
            if tells(c.said, k) {
                if main { continue }
                return Stand(time: m, duty: .told, verb: k)
            }
            if breaks(c.said, k) { return Stand(time: m, verb: k, clear: bare ? clearness(m, c, start, k) : 3) }
        }
        return heldLast(m, in: c, from: start, bare: bare, passed: passed)
    }
    /// 때의 낱말 `k` 가 풀이말일 때(「세 살짜리 꼬마였을 때 · 결혼하고」) 앞의 때가 맡은 일 — 그 때와 겹치면 함께 걸린다. 달을 거느린 사건(「2081년에 [결혼하고 5월에] 이사했다」)은 앞의 일이다.
    private func heldByTime(_ m: Mention, _ k: Int, in c: Clause, inner: [Stand]) -> Stand {
        let own = inner.first { c.covers($0.time, k) && $0.inner == nil && !(apart(m, $0.time) ?? true) }
        return own.map { Stand(time: m, duty: $0.duty, verb: $0.verb) } ?? Stand(time: m, verb: k)
    }
    /// 낱말 `k` 가 할지 말지 · 해야 할 일 · 옮긴 말인가(「토요일에 뭐 할지 정했다 · 금요일까지 내야 하는 보고서를 썼다 · 일요일엔 온다고 했다」) — 앞의 요일은 그 일의 것이고 글의 일의 때가 아니다.
    private func isToBeDone(_ c: Clause, _ k: Int) -> Bool {
        wonders(c.said, k) || tells(c.said, k) || Rx.has(c.said[k] + " " + c.word(k + 1), p.mustBe)
    }
    /// 글 끝까지 걸릴 말을 못 찾은 때가 맡은 일 — `passed` = 으뜸 마디의 때가 지나온 첫 꾸밈말.
    private func heldLast(_ m: Mention, in c: Clause, from start: Int, bare: Bool, passed: (kind: Adnominal, at: Int)?) -> Stand {
        // 꾸민 이름씨로 끝난 글(「3년 전에도 갔던 곳이다」)에는 지나갈 풀이말이 없다
        if let passed, Rx.has(c.word(c.last), p.nounEnds), !c.said[(passed.at + 1)..<c.last].contains(where: { Rx.has($0, p.withParticle) }) { return Stand(time: m, duty: .noun(passed.kind), verb: passed.at) }
        // 풀이말 뒤에 덧붙인 목적어(「처음 들었어, 2080년 노래를」)의 때는 그 풀이말에 걸린 이름씨의 때다
        if bare, Rx.has(c.word(c.last), p.objectEnd), let verb = (0..<start).last(where: { breaks(c.said, $0) }) { return Stand(time: m, verb: verb, clear: 1) }
        return Stand(time: m, verb: c.last, clear: bare ? clearness(m, c, start, c.last) : 3)
    }

    /// 때 뒤(`start`)와 안쪽 때 `x` 사이에 꾸밈말일지 모르는 말이 섰는가(「3월에 [모르는 말]한 하자 8월에 고쳐주고 갔다」) — 그러면 그 때는 안쪽 때의 이음꼴을 지나 뒤의 풀이말에 걸리지 않는다.
    private func mayModify(_ c: Clause, from start: Int, to x: Mention) -> Bool {
        (start..<c.said.count).prefix { !c.covers(x, $0) }.contains { k in
            !Rx.has(c.said[k], p.withParticle) && !Rx.has(c.word(k + 1), p.notThing) && ending(c.said[k]) == .done
        }
    }
    /// 두 때가 겹치지 않는가 — 날을 모르는 때가 끼면 nil.
    func apart(_ a: Mention, _ b: Mention) -> Bool? { a.s.flatMap { x in b.s.map { !SpanReader.meet(x, $0) } } }

    /// 토씨 없이 선 때가 낱말 `k` 의 때로 또렷한 정도.
    private func clearness(_ m: Mention, _ c: Clause, _ start: Int, _ k: Int) -> Int {
        guard start < k, !c.timed.contains(start), !Rx.has(c.said[start], p.adverbWord) else { return 3 }
        let phrase = (start..<k).prefix { !c.timed.contains($0) }, end = phrase.first { Rx.has(c.said[$0], p.withParticle) }
        // 때가 선 자리(「지난주 회의에서」)와 이름씨 + 하다(「지난달 이사를 했다」)는 풀이말의 때다
        if let end {
            let done = Rx.has(c.said[end] + " " + c.word(end + 1), p.deedDone)
            // 요일은 그 요일의 자리(「토요일 결혼식에 입고 갔다」)와 바로 뒤의 일(「토요일 모임을 했다」)만이다 — 「주말 농장을 한다」의 주말은 이름의 앞말이다
            if m.isWeekday { if case .week(_, days: 1)? = m.turn, Rx.has(c.said[end], p.atTail) || start == end && done { return 3 } }
            else if Rx.has(c.said[end], p.occasionAt) || done { return 3 }
        }
        return isDayWord(m) ? 2 : 1
    }
    /// 날 낱말(「어제 · 오늘 · 모레」)인가 — 본디 어찌말이라 이름씨 앞에 서도 풀이말의 때로 읽는다.
    func isDayWord(_ m: Mention) -> Bool {
        guard !m.life, let s = m.s, s.from == s.to else { return false }
        let said = Rx.strip(s.phrase)
        return words.dayOffset.contains { $0.word == said }
    }

    /// 낱말 `k` 가 옮긴 말이나 하려는 일인가 — 그 말을 한 때의 느낌(「보고 싶다고 전화가 왔다」)은 아니다.
    private func tells(_ said: [String], _ k: Int) -> Bool {
        let word = said[k], next = k + 1 < said.count ? said[k + 1] : ""
        if !next.isEmpty, Rx.has(word, p.planLink) { return true }
        return told(word, next, past: SpanReader.pastPredicate(word)) && !feels(said[max(0, k - 2)...k].joined(separator: " "))
    }
    /// 낱말 `k` 에서 마디가 끝나는가 — 풀이말 · 이음꼴 · 「본 뒤 · 갈 때」. 토씨 없는 이음(「예약해 · 심어」) 바로 뒤가 풀이말이면 한 풀이말이다(「예약해 놨다」).
    private func breaks(_ said: [String], _ k: Int) -> Bool {
        guard k + 1 < said.count else { return false }
        let word = said[k], next = said[k + 1]
        // 「토요일하고 일요일에」의 하고는 토씨다
        if Rx.has(word, p.weekAnd) { return false }
        if closes(word) || Rx.has(word, p.nounIs) || Rx.has(word, p.openLink) { return true }
        // 「-ㄹ」 뒤는 「때 · 무렵」뿐이다(「일을 다음 주에」의 다음은 마디를 맺지 않는다). 「3년 동안」의 년은 풀이말이 아니다
        if Rx.has(next, p.clauseNext), !Rx.has(word, p.spanNoun), let kind = ending(word), kind != .coming || Rx.has(next, p.whenNext) { return true }
        return Rx.has(word, p.openVerb) && !Rx.has(word + " " + next, p.sunWord) && !closes(next) && k + 2 < said.count
    }

    /// 걸린 풀이말이 말하는 때 — 이음꼴에 지난 꼴이 없으면(「심어서 · 심고」) 뒤의 풀이말을 따른다.
    private func tense(_ x: Stand, in c: Clause) -> Tense {
        let own = c.own, from = min(x.time.mask.last!.upperBound, own.upperBound)
        let cut = x.verb < c.last && x.verb >= 0 ? max(from, c.spots[x.verb].upperBound) : own.upperBound
        let near = c.text(from..<cut), rest = c.text(cut..<own.upperBound)
        for s in [near, rest] where !s.isEmpty { if let said = spoken(s[...]) { return said } }
        return endsPresent((rest.isEmpty ? near : rest)[...]) ? .present : .open
    }
    private func spoken(_ s: Substring) -> Tense? {
        switch linkedTail(s) {
        case .planned: .planned
        case .ahead: .ahead
        case .unsure: .present
        case .past: saysPast(after: s) ? .past : nil
        }
    }
}
