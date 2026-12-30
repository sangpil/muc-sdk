import Foundation
import SpokenBase

// 셀 자리 — 거리 앞의 글에서 가장 가까운 때를 찾는다: 말한 때(해 · 달 · 날) · 기록의 사건 · 이미 센 토막 · 생년으로 아는 때(나이 · 학년 · 학교의 처음과 끝).
//   어느 자리에서 셀지는 `CountedSaid.swift` 의 차례가 정하고, 이 파일은 때를 찾기만 한다.

extension SpanReader {
    /// 셀 자리 하나 — 재는 곳(그 답을 이미 알면 `answer`) · 그 때를 말한 토막 · 낸 글 · 이미 센 토막의 번호.
    struct Origin {
        let base: Base
        var answer: Counted.Answer?
        let piece: Range<String.Index>
        let phrase: String
        var mark: Int?
        /// 토막이 사건으로 끝났는가 — 그 때에 일어난 일을 말했다.
        var event = false
        /// 지금에서 센 거리인가 — 세지 않고 지나온 거리다.
        var ahead = false

        /// 날도 때도 모르는 사건인가.
        var unknown: Bool { event && answer == nil && base.days.isEmpty && base.said == nil }
        /// 셀 자리의 구간 — 이미 센 토막은 그 답 · 말한 때.
        var span: S? { if case .span(let x)? = answer { x } else { base.said } }
        /// 셀 자리의 첫 날.
        var first: D? { if case .span(let x)? = answer { x.from } else { base.days.first ?? base.said?.from } }
    }
    /// 글에서 본 것 — 셀 자리 · 말한 때들의 자리 · 가장 가까운 앞 일의 날을 모르는가.
    struct Sighting {
        var origin: Origin?
        var times: [Range<String.Index>] = []
        var lost = false
    }

    /// 한 번에 보는 글자 수 — 거리마다 앞 글을 다 훑으면 읽는 시간이 글 길이의 제곱이 된다(이미 본 데는 다시 보지 않고 찾은 것을 들고 간다).
    static let originReach = 240

    /// 글 `r` 에서 가장 뒤에 말한 셀 자리 — 뒤에서부터 `originReach` 글자쯤씩 문장의 처음에서 끊어 본다(때가 잘리지 않는다). `known` = 이 글 앞에서 안 때.
    func lastOrigin(_ s: String, _ r: Range<String.Index>, after known: S?, now: Date, context: SpokenReading.Context) -> Sighting? {
        var end = r.upperBound, bare: [Range<String.Index>] = [], found: Sighting?
        let look = { (piece: Range<String.Index>, known: S?) in sight(s[piece], touching: piece.upperBound == r.upperBound, after: known, now: now, context: context) }
        while found == nil, end > r.lowerBound {
            let far = s.index(end, offsetBy: -SpanReader.originReach, limitedBy: r.lowerBound) ?? r.lowerBound
            // 문장이 아주 길면 낱말의 처음에서 끊는다(「재작년」이 「작년」으로 잘리지 않는다)
            let start = far == r.lowerBound ? far : sentenceStart(s, before: far, from: r.lowerBound) ?? s[r.lowerBound..<far].suffix(SpanReader.originReach).lastIndex(of: " ") ?? far
            // 해 없는 때의 해는 더 앞에 있다
            if let seen = look(start..<end, known) { if start > r.lowerBound, seen.origin?.base.said?.bare == true { bare.append(start..<end) } else { found = seen } }
            end = start
        }
        // 앞에서 찾은 해를 뒤의 토막에 차례로 잇는다
        for piece in bare.reversed() { found = look(piece, found?.origin?.span ?? known) }
        return found
    }
    /// 자리 `i` 가 든 문장의 처음(`lower` 보다 앞은 보지 않는다) — 앞의 `originReach` 글자 안에 없으면 nil.
    func sentenceStart(_ s: String, before i: String.Index, from lower: String.Index) -> String.Index? {
        let near = s[lower..<i].suffix(SpanReader.originReach), text = String(near)
        return Rx.all(text, p.sentenceEnd).last.map { s.index(near.startIndex, offsetBy: text.distance(from: text.startIndex, to: $0.upperBound)) } ?? (near.startIndex == lower ? lower : nil)
    }

    /// 한 번에 보는 토막 — 글 · 글자들 · 글자 번호를 원래 글의 자리로 옮기는 손.
    private struct Window {
        let text: String, chars: [Character]
        private let near: Substring
        init(_ near: Substring) { (text, chars, self.near) = (String(near), Array(near), near) }
        func index(_ i: Int) -> String.Index { near.index(near.startIndex, offsetBy: i) }
        func piece(_ r: Range<Int>) -> Range<String.Index> { index(r.lowerBound)..<index(r.upperBound) }
        /// 토막 뒤의 글.
        func after(_ piece: Range<String.Index>) -> String { String(near[piece.upperBound...]) }
    }

    /// 토막 하나에서 본 것 — 때 · 기록의 사건 · 이미 센 토막 가운데 가장 가까운 것 · 하나도 없으면 생년으로 읽는 때(나이 · 학년). `touching` = 토막의 끝에 거리가 선다.
    private func sight(_ near: Substring, touching: Bool, after known: S?, now: Date, context: SpokenReading.Context) -> Sighting? {
        guard near.contains(where: SpanReader.isSaid) else { return nil }
        // 거리에 맞닿은 「A보다」의 A 는 견주는 때가 아니라 셀 자리다
        let w = Window(near), body = touching ? Rx.replacing(w.text, p.comparedBase, with: "  ") : w.text, said = saidTimes(body, now: now, after: known), times = said.map { w.piece($0.parts.first!.lowerBound..<$0.parts.last!.upperBound) }
        let mark = w.chars.lastIndex { $0.unicodeScalars.contains(where: SpanReader.isMark) }
        if let found = eventSight(w, said.last, times, mark: mark, touching: touching, context) { return found }
        // 날을 내지 못한 토막(남의 사건에서 센 거리)이면 가장 가까운 앞 일의 날을 모른다
        if let mark, mark >= said.last?.parts.last?.upperBound ?? 0 { return origin(w, mark: mark).map { Sighting(origin: $0, times: times) } ?? Sighting(times: times, lost: true) }
        if let last = said.last, let piece = times.last {
            if let done = near[piece.upperBound...].split(separator: " ").first(where: { closes($0) }), let later = laterLife(w, from: done.endIndex, than: last, context) {
                return Sighting(origin: later, times: times + [later.piece])
            }
            return Sighting(origin: Origin(base: Base(key: nil, days: [], said: last), piece: piece, phrase: last.phrase), times: times)
        }
        return (lifeOrigin(w, events: true, context)?.origin ?? askedOrigin(near, context)).map { Sighting(origin: $0, times: [$0.piece]) }
    }

    /// 말한 때 `last` · 센 토막 `mark` 뒤에 기록의 사건이나 학교의 처음 · 끝이 섰을 때 본 것 — 그 때가 사건에 맞닿았으면 그 때 안의 날, 아니면 그 사건의 날이다. 날을 모르고 다른 때가 있으면 nil.
    private func eventSight(_ w: Window, _ last: S?, _ times: [Range<String.Index>], mark: Int?, touching: Bool, _ context: SpokenReading.Context) -> Sighting? {
        let saidEnd = last?.parts.last?.upperBound ?? 0
        guard let e = lastEvent(w.text, after: max(saidEnd, mark.map { $0 + 1 } ?? 0), touching: touching, context) else { return nil }
        // 센 토막의 일이면(「… 열네 달 뒤에 결혼했다. 두 달 뒤에」) 그 때의 날이다 — 그 뒤에 다른 일이 있으면 아니다
        if let mark, e.school == nil, !passes(w.text.dropFirst(e.end)), let at = origin(w, mark: mark),
           let same = joined(at, Origin(base: base(e.event, said: nil, context), piece: w.piece(e.at..<e.end), phrase: Rx.strip(String(w.chars[e.at..<e.end])), event: true), between: w.text.dropFirst(mark + 1).prefix(e.at - mark - 1)) {
            return Sighting(origin: same, times: times)
        }
        let tight = last.flatMap { x in saidEnd <= e.at && Rx.has(String(w.chars[saidEnd..<e.at]), p.countedTight) ? x : nil }
        let life = tight == nil && e.school == nil && mark == nil ? lifeTime(String(w.chars[..<e.at]), context) : nil
        let own = tight ?? e.school?.time ?? life?.time, found = base(e.event, said: own, context)
        // 생년을 모르면 학교의 처음과 끝도 모른다 — 생년을 묻는다
        let ask = e.school != nil && own == nil ? Counted.Answer.ask(.needsBirth, nil, []) : nil, known = own != nil || ask != nil || !found.days.isEmpty
        guard known || last == nil && mark == nil else { return nil }
        // 그 사건의 때를 모르면 그보다 앞에 말한 나이 · 학년에서 센다
        if !known, let before = lifeOrigin(w, events: false, context)?.origin { return Sighting(origin: before, times: [before.piece]) }
        if let later = laterLife(w, from: w.index(e.end), than: own ?? found.days.first.map { S(from: $0, to: $0, rule: "", soft: false, phrase: "") }, context) {
            return Sighting(origin: later, times: times + [later.piece])
        }
        let start = tight?.parts.first?.lowerBound ?? life?.at ?? e.at
        return Sighting(origin: Origin(base: found, answer: ask, piece: w.piece(start..<e.end), phrase: Rx.strip(String(w.chars[start..<e.end])), event: true), times: times)
    }

    /// 이미 센 토막이 글자 `mark` 에 섰을 때의 셀 자리 — 날을 내지 못한 토막이면 nil.
    private func origin(_ w: Window, mark: Int) -> Origin? {
        guard let i = w.chars[mark].unicodeScalars.first.map({ Int($0.value - SpanReader.markBase) }), counted.indices.contains(i) else { return nil }
        return Origin(base: counted[i].from, answer: counted[i].answer, piece: w.piece(mark..<mark + 1), phrase: counted[i].phrase, mark: i)
    }
    /// 앞의 때 `at` 의 일을 말한 사건 `new` 까지 든 셀 자리(`between` = 둘 사이의 글) — 날을 모르는 사건은 그 때의 일이고(「… 두 달 뒤에 취직했다. 한 달 뒤에」의 취직은 센 그 달에 있었다),
    ///   센 때에 맞닿은 기록의 사건(「이듬해에 결혼하고」)은 그 때 안의 날이면 그 날이고, 열린 채 이어진 사건의 기록이 그 때보다 이르면 그 때의 일이다. 다른 때의 일이면 nil.
    func joined(_ at: Origin, _ new: Origin, between: some StringProtocol) -> Origin? {
        var same = at
        same.event = true
        if new.unknown { return same }
        guard new.event, new.answer == nil, new.base.said == nil, at.mark != nil, let time = at.span else { return nil }
        if isEarlier(new.base.days, than: time, between: Substring(between)) { return same }
        guard Rx.has(String(between), p.countedTight) else { return nil }
        let days = new.base.days.filter { inside($0, time) }
        return days.isEmpty ? same : Origin(base: Base(key: new.base.key, days: days, said: nil), piece: at.piece.lowerBound..<new.piece.upperBound, phrase: at.phrase + new.phrase, event: true)
    }

    /// 생년으로 읽는 때(`events` 이면 기록으로 읽는 때도) 가운데 가장 가까운 것.
    private func lifeOrigin(_ w: Window, events: Bool, _ context: SpokenReading.Context) -> (origin: Origin, time: S)? {
        lifeTimes(w.text, context, events: events).last.map { x in
            (Origin(base: Base(key: nil, days: [], said: x.time), piece: w.piece(x.at.lowerBound..<x.at.upperBound), phrase: x.time.phrase), x.time)
        }
    }
    /// `time` 의 일이 끝난 자리 `end` 뒤에 말한 나이 · 학년 — 더 가깝다(「2060년 3월에 소풍을 갔다. 고3 때 기타를 배웠다」) · 같은 때를 거듭 말한 것이면 `time` 이 또렷하고, 이름씨를 꾸미면(「스무 살에 헤어진 친구」) 그 이름씨의 때다.
    private func laterLife(_ w: Window, from end: String.Index, than time: S?, _ context: SpokenReading.Context) -> Origin? {
        guard let x = lifeOrigin(w, events: false, context), x.origin.piece.lowerBound >= end, time.map({ !SpanReader.meet($0, x.time) }) ?? true, !belongsToNoun(w.after(x.origin.piece)) else { return nil }
        return x.origin
    }

    /// 생년이나 기록을 물어야 아는 때(「고등학교 때」)에서 센 것은 그 물음을 잇는다.
    private func askedOrigin(_ near: Substring, _ context: SpokenReading.Context) -> Origin? {
        let text = String(near), t = Rx.strip(text)
        guard case .ask(let why, let key, _, let r)? = lifeRead(t, raw: text, context) else { return nil }
        let own = SpanReader.offsets(text, SpanReader.unstripped(text, r, in: t))
        let piece = near.index(near.startIndex, offsetBy: own.lowerBound)..<near.index(near.startIndex, offsetBy: own.upperBound)
        return Origin(base: Base(key: key, days: [], said: nil), answer: .ask(why, key, []), piece: piece, phrase: String(t[r]))
    }

    /// 사건 앞의 글 `s` 에 그 사건의 때로 볼 말한 때(해 · 달 · 날 · 나이 · 학년)가 있는가.
    ///   이름씨를 꾸미는 때(「작년에 타던 차를 팔고」) · 구간을 여는 때(「2080년부터」) · 고쳐 말한 때(「어제, 아니」)는 아니다.
    ///   앞 문장의 때(「3월에 제주도에 놀러 갔다. 결혼하고 두 달 뒤에」)도 사건의 때가 아니다(`own` = 사건의 때인가) — 그 때에서 간 걸음(「… 이사했다. 이듬해에 결혼하고」)이면 안다.
    ///   그 때가 센 거리면(「… 두 달 뒤에 결혼하고 한 달 뒤에」) 그 거리를 셀 때가 앞에 있는지 본다 — 이름씨를 꾸미는 때(「3월에 만난 친구와 두 달 뒤에 결혼하고」)도 셀 자리고, 없으면 지금에서 센 앞날이다.
    func saysTime(before s: Substring, now: Date, _ context: SpokenReading.Context, own: Bool = true) -> Bool {
        let window = s.suffix(SpanReader.originReach)
        var near = Array(window)
        guard near.contains(where: SpanReader.isSaid) else { return false }
        if own { for r in nounTimes(String(near), now: now, context: context) { for i in r where near[i] != " " { near[i] = Character(SpanReader.gap) } } }
        let text = String(near), said = saidTimes(text, now: now).last, life = lifeTimes(text, context, events: false).last?.at.upperBound ?? 0
        let end = max(said?.parts.last?.upperBound ?? 0, life), between = String(near[end...])
        if end == 0 || own && Rx.has(between, p.sentenceEnd) && !steps(between[...]) { return false }
        if end > life, let said, Rx.has(said.phrase, p.stepAfter), let at = said.parts.first?.lowerBound {
            return saysTime(before: window[..<window.index(window.startIndex, offsetBy: at)], now: now, context, own: false)
        }
        return !Rx.strip(between).hasPrefix(words.from) && !Rx.has(between, p.correctedNext)
    }

    /// 사건 하나로 끝난 마디 — 사건 · 생년으로 아는 학교의 때 · 처음과 끝 자리.
    typealias Closed = (event: (key: String?, again: Bool, end: Bool, at: Int)?, school: (time: S?, at: Int)?, at: Int, end: Int)

    /// 글자 자리 `after` 뒤에서 가장 뒤에 말한 기록의 사건 — 풀이말이 끝난 자리(`touching` 이면 글의 끝도)마다 그 앞 말이 사건으로 끝나는지 본다.
    func lastEvent(_ text: String, after: Int, touching: Bool = false, _ context: SpokenReading.Context = .empty) -> Closed? {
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
    /// 때와 거리 사이가 「부터」와 그 둘레의 말(시각 · 「약 · 다시」)뿐인가.
    func startsHere(_ between: String) -> Bool {
        let t = Rx.strip(between)
        return Rx.first(t, p.startLead).map { Rx.has(String(t[..<$0.range.lowerBound]), p.startTail) } ?? false
    }
    /// 때에 「부터」가 붙었는가(「3월 5일 아침부터」) — 다른 낱말의 「부터」(「처음부터」)는 아니다.
    func opensRange(_ between: String) -> Bool {
        let t = Rx.strip(between)
        return Rx.first(t, words.from).map { Rx.has(String(t[..<$0.range.lowerBound]), p.startTail) } ?? false
    }
    /// 풀이말로 끝난 낱말인가 — 지난 꼴이거나 이음 꼴이다.
    func closes(_ word: some StringProtocol) -> Bool {
        let bare = word.trimmingCharacters(in: .punctuationCharacters)
        return SpanReader.pastPredicate(bare) || Rx.has(bare, p.chainPredicate)
    }
    /// 글에 풀이말이 있는가 — 글 끝의 「(배를) 사고 · (그림을) 보고」는 이름씨와 글자가 같아도 목적어 뒤면 풀이말이다.
    func closes(in s: some StringProtocol) -> Bool {
        s.split(separator: " ").contains { closes($0) } || Rx.has(s.suffix(SpanReader.near).trimmingCharacters(in: .whitespaces), p.deedEdge)
    }
    /// 끝 낱말의 말꼬리를 이음 꼴로 바꾼 글(「식을 올렸다 · 이사했어요」 → 「식을 올렸고 · 이사했고」 · 「이사함」 → 「이사」) — 사건의 꼴은 이음 꼴로 적혀 있다.
    private func relinked(_ s: Substring) -> String {
        let bare = s.trimmingCharacters(in: .punctuationCharacters), last = bare.split(separator: " ").last ?? ""
        // 붙여 쓴 두 풀이말(「갔다왔다」)은 뒤의 것이고, 겹친 지난 꼴(「이사했었다」)은 그 처음이다
        let past = { (i: Substring.Index) in SpanReader.pastPredicate(String(last[i])) }
        guard let k = last.indices.last(where: { i in past(i) && (i == last.startIndex || !past(last.index(before: i))) }) else { return Rx.replacing(bare, p.closedNoun, with: "") }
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
}
