import Foundation
import SpokenBase

// 이름씨에 딸린 때 — 「1990년에 지은 집」의 1990년은 그 집의 때이지 이 글의 일이 일어난 때가 아니다.
//   사건의 때가 따로 선 글에서만 가린다 — 앞의 때 · 사건에서 센 토막이 있거나, 지금에서 센 거리(「3년 전에 … 팔았다」)가 풀이말에 걸렸다. 하나뿐인 때는 그대로 읽는다.
//   날을 낼 수 없는 앞 거리(「며칠 전에 … 팔았다」 · 「판 지 두 해 됐다」)도 사건의 때다 — 이름씨의 때를 대신 내지 않고 묻는다.
//   앞에 말한 때에서 세는 차례(`CountedSaid.swift`)도 그 때가 꾸미는 때인지 여기에 묻는다.

extension SpanReader {
    /// 이름씨에 딸린 말한 때를 가린 글.
    func hidingNounTimes(_ s: String, now: Date, context: SpokenReading.Context) -> String {
        let marked = { (c: Character) in c.unicodeScalars.contains(where: SpanReader.isMark) }
        var chars = Array(s), stands = chars.contains(where: marked), hide: [Range<Int>] = []
        guard stands || words.may("fromNow", s) && Rx.has(s, p.fromNow) || Rx.has(s, p.agoUnread) else { return s }
        let all = sentences(s), own = all.filter { chars[$0].contains(where: marked) }
        // 센 토막이 없는 문장은 때를 말한 짧은 것 몇만 본다 — 문장마다 때를 뽑으면 긴 글을 읽는 시간이 는다
        let rest = all.lazy.filter { $0.count <= SpanReader.originReach * 2 && !chars[$0].contains(where: marked) && Rx.has(String(chars[$0]), self.p.timeSign) }.prefix(SpanReader.most * 2)
        for sentence in own + rest {
            let found = nounTimes(Array(chars[sentence]), now: now, context: context)
            hide += found.spots.map { ($0.lowerBound + sentence.lowerBound)..<($0.upperBound + sentence.lowerBound) }
            stands = stands || found.stands
        }
        for r in stands ? hide : [] { for i in r where chars[i] != " " { chars[i] = Character(SpanReader.gap) } }
        return String(chars)
    }

    /// 문장 하나에서 이름씨에 딸린 때들의 자리 · 지금에서 센 거리가 풀이말에 걸렸는가.
    ///   뒤의 때부터 본다 — 때가 둘 겹쳐 꾸며도(「2010년 대학 때 만난 친구」) 둘 다 그 이름씨의 때다.
    ///   목적어 덩이의 때(「2080년 노래를」)는 사건의 때가 같은 마디에 따로 섰거나 뒤에 풀이말이 없을 때만이다(「올해 새 배를 샀다」의 올해는 산 때다).
    func nounTimes(_ sentence: [Character], now: Date, context: SpokenReading.Context) -> (spots: [Range<Int>], stands: Bool) {
        let marked = { (c: Character) in c.unicodeScalars.contains(where: SpanReader.isMark) }, counts = sentence.contains(where: marked)
        // 때를 뽑는 손은 자리표 글자를 때로 읽는다 — 가름 글자로 덮고 뽑는다
        let body = String(sentence.map { marked($0) ? Character(SpanReader.gap) : $0 })
        let times = mentions(SpanReader.blanked(SpanReader.splitSino(body, p), p.vagueUnit), now: now, context: context)
        var chars = sentence, spots: [Range<Int>] = [], inner: (time: S, at: Int)?
        let closed = { (r: Range<Int>) in String(sentence[r]).split(separator: " ").contains { closes($0) } }
        let isAgo = { (m: Mention) in !counts && !m.life && Rx.has(SpanReader.text(body, m.parts), p.fromNow) }
        // 거리가 꾸미는지는 다음 때 앞까지의 말로 가른다 — 「얼마 전에 2080년에 지은 집을 팔았다」의 「지은」은 2080년의 것이다
        let free = { (end: Int) in
            let after = String(sentence[end..<min(end + SpanReader.tailReach, times.map(\.lo).filter { $0 >= end }.min() ?? sentence.count)])
            return !belongsToNoun(after) && !Rx.has(after, p.agoThing)
        }
        let unread = SpanReader.ends(body, Rx.all(body, p.agoUnread)).filter(free)
        let agos = unread + times.filter(isAgo).map(\.hi).filter(free)
        // 앞 거리와 이 때 사이가 잇거나 고르거나 고쳐 말하는 낱말뿐이면 이 때는 이름씨의 때가 아니다(「3년 전, 그리고 그저께 책을 샀다」 · 「3년 전 아니 그저께 …」).
        //   수로 적은 해 · 연대나 「의」가 붙은 때는 이어 말해도 뒤의 이름씨의 것이다(「3년 전, 2080년 노래를」 · 「며칠 전, 2080년의 달력을」).
        //   생년 · 기준 사건으로 읽는 때는 이어 말한 것만으로는 풀지 않는다(「며칠 전, 고등학교 때 사진을」) — 고치거나 골라 말하면 푼다.
        let paired = { (between: String, life: Bool) in
            !life && Rx.has(between, p.joinedToAgo) || Rx.has(between, p.correctedToAgo) || Rx.groups(between, p.choiceBetween)?.contains { !$0.isEmpty } ?? false
        }
        let shares = { (m: Mention, nouns: Bool) in
            let before = agos.filter { $0 <= m.lo && !closed($0..<m.lo) }
            return !before.isEmpty && (nouns || !before.contains { paired(String(sentence[$0..<m.lo]), m.life) })
        }
        var stands = !unread.isEmpty
        for time in times.sorted(by: { ($0.mask.last?.upperBound ?? 0) > ($1.mask.last?.upperBound ?? 0) }) {
            guard let start = time.mask.first?.lowerBound, let end = time.mask.last?.upperBound else { continue }
            let after = String(chars[end...]), ago = isAgo(time) && !Rx.has(after, p.agoThing)
            // 사건 마디(「이사하고」)와 일이 일어난 자리를 꾸민 때(「어제 열린 대회에서 우승했다」)는 이름씨에 딸린 때가 아니다
            if !counts, time.life && closes(SpanReader.text(body, time.mask)) || agos.isEmpty && modifier(after).map(isPlace) ?? false { continue }
            // 안쪽 때가 꾸민 이름씨 앞의 거리는 풀이말의 것이다(「3년 전에 [2080년에 지은] 집을 팔았다」)
            let outer = ago && inner.map { x in end <= x.at && !belongsToNoun(String(chars[end..<x.at])) && time.s.map { !SpanReader.meet($0, x.time) } ?? false } ?? false
            let nouns = Rx.has(after, p.ofNoun) || Rx.has(SpanReader.text(body, time.mask), p.numberedYear)
            let phrase = Rx.has(after, p.modifiesObject) && (counts || !closed(end..<sentence.count) || shares(time, nouns))
            guard !outer, phrase || belongsToNoun(after) else {
                // 앞날로 센 거리는 뒤가 지난 일이면 그 일의 때가 아니다
                stands = stands || ago && solid(time, body) && (direction == .future || time.s.map { $0.from <= d(now) } ?? false || !saysPast(after: after[...]))
                continue
            }
            if let s = time.s { inner = (s, start) }
            spots += time.mask
            for r in time.mask { for i in r where chars[i] != " " { chars[i] = Character(SpanReader.gap) } }
        }
        return (spots, stands)
    }

    /// 때 뒤의 말 `after` 가 그 때로 이름씨를 꾸미는가(「1990년에 지은 집으로」 · 「2088년부터 다니던 회사」 · 「2071년산 와인」).
    func belongsToNoun(_ after: String) -> Bool {
        let said = SpanReader.afterParticle(after).filter { w in w.contains { String($0) != SpanReader.gap } }
        return Rx.has(after, p.madeIn) || Rx.has(after, p.nounTime) && (modifiesNoun(said, closed: false) || modifier(after) != nil)
    }
    /// 때 뒤의 말 `after` 가 그 때로 다른 이름씨를 꾸미는가 — 꾸미지 않으면 nil · 꾸미면 그 이름씨 뒤에 때를 말하지 않은 다른 일이 있는가.
    ///   지금 꼴(「3월에 다니는 회사를 그만뒀다」)과 뒤의 일이 일어난 자리(「3월에 열린 대회에서 이겼다」)를 꾸민 때 · 앞선 일을 되돌린 때(「3월에 잃어버린 우산을 찾았다」)는 뒤의 일의 때이기도 하다.
    ///   하지 않은 일(「2077년에 쓴 편지를 부치지 못하고」)은 다른 일이 아니다.
    func describesNoun(_ after: String) -> Bool? {
        guard let m = modifier(after), m.kind != .going, !undoes(m.said, m.k), !isPlace(m) else { return nil }
        return Rx.replacing(m.said[(m.k + 2)...].joined(separator: " "), p.undone, with: "").split(separator: " ").contains { closes($0) }
    }
    /// 꾸민 이름씨가 뒤의 일이 일어난 자리인가 — 간 곳에서 한 일은 간 때의 일이다(「3월에 간 바닷가에서 만났다」 ⟂ 「1990년에 지은 집에서 만났다」).
    private func isPlace(_ m: (said: [String], k: Int, kind: Adnominal)) -> Bool {
        let noun = nounEnd(m.said, m.k)
        return Rx.has(noun, p.occasionAt) || Rx.has(m.said[m.k], p.visitWord) && Rx.has(noun, p.whereTail)
    }
    /// 때에 걸린 첫 꾸밈말 — 낱말들 · 그 번호 · 꼴. 지금 꼴(「사는」)은 때 바로 뒤에 섰을 때만 그 때에 걸린다(「6년 전에 옆집 사는 분이 …」).
    ///   오래 한 일 · 옛일(「3월에 10년 다닌 회사를 · 예전에 산 옷을 …」)은 그 때에 일어난 일이 아니다 — 그 때는 뒤의 일의 것이다(「2080년부터 10년 다닌 회사」의 때는 꾸밈말의 것이다).
    private func modifier(_ after: String) -> (said: [String], k: Int, kind: Adnominal)? {
        let said = SpanReader.afterParticle(after).map { $0.trimmingCharacters(in: .punctuationCharacters) }
        for k in said.indices {
            if let kind = adnominal(said, k, timed: true), kind != .going || k == 0 {
                return !after.hasPrefix(words.from) && Rx.has(said[..<k].joined(separator: " "), p.ownWhen) ? nil : (said, k, kind)
            }
            if closes(said[k]) { return nil }
        }
        return nil
    }
}
