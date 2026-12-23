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
    /// 이어 보는 두 토막이 겹치는 글자 수 — 토막의 끝에 걸친 때를 놓치지 않는다.
    private static let seam = 40

    /// 글 `r` 에서 가장 뒤에 말한 셀 자리 — 뒤에서부터 `originReach` 글자씩 본다.
    func lastOrigin(_ s: String, _ r: Range<String.Index>, now: Date, context: SpokenReading.Context) -> Sighting? {
        var end = r.upperBound
        while end > r.lowerBound {
            let start = s.index(end, offsetBy: -SpanReader.originReach, limitedBy: r.lowerBound) ?? r.lowerBound
            if let found = sight(s[start..<end], touching: end == r.upperBound, now: now, context: context) { return found }
            guard start > r.lowerBound else { return nil }
            end = s.index(start, offsetBy: SpanReader.seam)
        }
        return nil
    }

    /// 한 번에 보는 토막 — 글 · 글자들 · 글자 번호를 원래 글의 자리로 옮기는 손.
    private struct Window {
        let text: String, chars: [Character]
        private let near: Substring
        init(_ near: Substring) { (text, chars, self.near) = (String(near), Array(near), near) }
        func index(_ i: Int) -> String.Index { near.index(near.startIndex, offsetBy: i) }
        func piece(_ r: Range<Int>) -> Range<String.Index> { index(r.lowerBound)..<index(r.upperBound) }
    }

    /// 토막 하나에서 본 것 — 때 · 기록의 사건 · 이미 센 토막 가운데 가장 가까운 것 · 하나도 없으면 생년으로 읽는 때(나이 · 학년). `touching` = 토막의 끝에 거리가 선다.
    private func sight(_ near: Substring, touching: Bool, now: Date, context: SpokenReading.Context) -> Sighting? {
        guard near.contains(where: SpanReader.isSaid) else { return nil }
        let w = Window(near), said = saidTimes(w.text, now: now), times = said.map { w.piece($0.parts.first!.lowerBound..<$0.parts.last!.upperBound) }
        let mark = w.chars.lastIndex { $0.unicodeScalars.contains(where: SpanReader.isMark) }
        if let found = eventSight(w, said.last, times, mark: mark, touching: touching, context) { return found }
        if let mark, mark >= said.last?.parts.last?.upperBound ?? 0 {
            // 날을 내지 못한 토막(남의 사건에서 센 거리)이면 가장 가까운 앞 일의 날을 모른다
            guard let i = w.chars[mark].unicodeScalars.first.map({ Int($0.value - SpanReader.markBase) }), counted.indices.contains(i) else { return Sighting(times: times, lost: true) }
            return Sighting(origin: Origin(base: counted[i].from, answer: counted[i].answer, piece: w.piece(mark..<mark + 1), phrase: counted[i].phrase, mark: i), times: times)
        }
        if let last = said.last, let piece = times.last {
            if let done = near[piece.upperBound...].split(separator: " ").first(where: { closes($0) }), let later = laterLife(w, from: done.endIndex, than: last, context) {
                return Sighting(origin: later, times: times + [later.piece])
            }
            return Sighting(origin: Origin(base: Base(key: nil, days: [], said: last), piece: piece, phrase: last.phrase), times: times)
        }
        return (lifeOrigin(w, events: true, context)?.origin ?? askedOrigin(near, context)).map { Sighting(origin: $0, times: [$0.piece]) }
    }

    /// 말한 때 `last` 뒤에 기록의 사건이나 학교의 처음 · 끝이 섰을 때 본 것 — 그 때가 사건에 맞닿았으면 그 때 안의 날, 아니면 그 사건의 날이다. 날을 모르고 다른 때가 있으면 nil.
    private func eventSight(_ w: Window, _ last: S?, _ times: [Range<String.Index>], mark: Int?, touching: Bool, _ context: SpokenReading.Context) -> Sighting? {
        let saidEnd = last?.parts.last?.upperBound ?? 0
        guard let e = lastEvent(w.text, after: max(saidEnd, mark.map { $0 + 1 } ?? 0), touching: touching, context) else { return nil }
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

    /// 생년으로 읽는 때(`events` 이면 기록으로 읽는 때도) 가운데 가장 가까운 것.
    private func lifeOrigin(_ w: Window, events: Bool, _ context: SpokenReading.Context) -> (origin: Origin, time: S)? {
        lifeTimes(w.text, context, events: events).last.map { x in
            (Origin(base: Base(key: nil, days: [], said: x.time), piece: w.piece(x.at.lowerBound..<x.at.upperBound), phrase: x.time.phrase), x.time)
        }
    }
    /// `time` 의 일이 끝난 자리 `end` 뒤에 말한 나이 · 학년 — 더 가깝다(「2060년 3월에 소풍을 갔다. 고3 때 기타를 배웠다」) · 같은 때를 거듭 말한 것이면 `time` 이 또렷하다.
    private func laterLife(_ w: Window, from end: String.Index, than time: S?, _ context: SpokenReading.Context) -> Origin? {
        guard let x = lifeOrigin(w, events: false, context), x.origin.piece.lowerBound >= end, time.map({ !SpanReader.meet($0, x.time) }) ?? true else { return nil }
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
    ///   앞 문장의 때(「3월에 제주도에 놀러 갔다. 결혼하고 두 달 뒤에」)도 사건의 때가 아니다(`own` = 사건의 때인가).
    ///   그 때가 센 거리면(「… 두 달 뒤에 결혼하고 한 달 뒤에」) 그 거리를 셀 때가 앞에 있는지 본다 — 없으면 지금에서 센 앞날이다.
    func saysTime(before s: Substring, now: Date, _ context: SpokenReading.Context, own: Bool = true) -> Bool {
        let window = s.suffix(SpanReader.originReach)
        var near = Array(window)
        guard near.contains(where: SpanReader.isSaid) else { return false }
        for r in nounTimes(near, now: now, context: context).spots { for i in r where near[i] != " " { near[i] = Character(SpanReader.gap) } }
        let text = String(near), said = saidTimes(text, now: now).last, life = lifeTimes(text, context, events: false).last?.at.upperBound ?? 0
        let end = max(said?.parts.last?.upperBound ?? 0, life), between = String(near[end...])
        if end == 0 || own && Rx.has(between, p.sentenceEnd) { return false }
        if end > life, let said, Rx.has(said.phrase, p.stepAfter), let at = said.parts.first?.lowerBound {
            return saysTime(before: window[..<window.index(window.startIndex, offsetBy: at)], now: now, context, own: false)
        }
        return !Rx.strip(between).hasPrefix(words.from) && !Rx.has(between, p.correctedNext)
    }

    /// 글에 말한 때들(나온 차례) — 상한(「N년 안에」)과 낱말에 걸친 것은 때가 아니다 · 해 없는 때는 앞서 말한 해를 잇는다(그보다 앞이면 이듬해).
    func saidTimes(_ text: String, now: Date) -> [S] {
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
}
