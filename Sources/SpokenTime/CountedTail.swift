import Foundation
import SpokenBase

// 센 거리 뒤의 마디 — 그 거리가 이 글에서 일어난 일의 때인가를 뒤의 말꼬리로 가른다.
//   일어난 일(「두 달 뒤에 이사했다」)이면 앞의 때에서 세고 · 앞일(「이사할 거야」)이면 지금에서 센다.
//   이름씨를 꾸미는 말(「두 달 뒤에 있을 시험」) · 하지 않은 일(「갈 걸 그랬어」) · 옮긴 말과 계획(「온다고 했어 · 가기로 했어」)의 거리는
//   이 글의 일이 일어난 때가 아니다 — 앞에 말한 때가 있으면 그 때 그대로다(`aside`).

extension SpanReader {
    /// 지난 꼴로 이은 앞 사건 뒤의 마디 — 지난 일 · 앞일 · 계획과 옮긴 말 · 지금 꼴이라 둘로 읽히는 말.
    enum LinkedTail: Sendable { case past, ahead, planned, unsure }
    /// 거리가 이 글에서 일어난 일의 때가 아닌 까닭 — 이름씨를 꾸민다 · 하지 않은 일이거나 몰랐던 일이다 · 옮긴 말이나 계획이다.
    enum Aside: Sendable { case noun, unreal, told }

    /// 뒤 마디를 보는 글자 수 — 거리 뒤의 마디를 넉넉히 덮는다. 센 토막마다 남은 글을 다 훑으면 읽는 시간이 글 길이의 제곱이 된다.
    static let tailReach = 160

    /// 거리 뒤의 글 — 그 문장 안 · `tailReach` 까지 · `whole` = 문장의 끝까지 보았다.
    func tail(_ rest: Substring) -> (text: String, whole: Bool) {
        let near = String(rest.prefix(SpanReader.tailReach))
        guard let close = Rx.first(near, p.sentenceEnd) else { return (near, rest.dropFirst(SpanReader.tailReach).isEmpty) }
        return (String(near[..<close.range.lowerBound]), true)
    }

    /// 센 거리 뒤의 글이 무엇을 말하는가. 지난 풀이말이 앞일 말보다 먼저면 지난 일이고, 뒤에 오면(「하려고 했어」) 계획이다.
    ///   「…기로」는 그 앞에 지난 풀이말이 없을 때만 계획이다(「이사했고 집은 팔기로 했어」의 이사는 지난 일) · 이름씨를 꾸미는 「…기로 한」은 보지 않는다.
    ///   앞일 말도 지난 풀이말도 없이 「…해 · 한다」로 끝나면 둘로 읽힌다. 그 밖(명사 끝 · 「…함」)은 지난 일이다.
    ///   이름씨를 꾸미는 지난 꼴(「살았던 집」)은 끝난 일로 치지 않는다.
    func linkedTail(_ rest: Substring) -> LinkedTail {
        let (s, whole) = tail(rest)
        if let u = Rx.first(s, p.unsureTail), !happened(s[..<u.range.lowerBound]) { return .planned }
        // 「거 · 게 · 수」는 앞 글자의 받침이 ㄹ 일 때만 앞일 말이다(「할 거야」 · 「갈게」) — 앞이 풀이말의 꼴이 아니면 예사 이름씨 · 어찌말일 수 있다(「차를 참 싸게」 · 「딸 생각에」)
        let afterRieul = Rx.all(s, p.futureAfterRieul).first { r in
            guard let before = s[..<r.lowerBound].split(separator: " ").last, SpanReader.coda(before) == 8 else { return false }
            let rest = String(s[r.lowerBound...])
            return Rx.has(String(before), p.comingWord) ? !Rx.has(before + " " + rest, p.haveThing) : !Rx.has(rest, p.plainMark)
        }
        guard let mark = [Rx.first(s, p.futureTail)?.range, afterRieul].compactMap({ $0?.lowerBound }).min() else {
            return whole && Rx.has(s, p.presentTail) && !happened(s[...]) ? .unsure : .past
        }
        if happened(s[..<mark]) { return .past }
        return happened(s[mark...]) ? .planned : .ahead
    }

    /// 지난 풀이말이 있는가 — 이름씨를 꾸미는 「…던」은 빼고 본다.
    private func happened(_ part: Substring) -> Bool {
        Rx.replacing(String(part), p.adnominalPast, with: "").split(separator: " ").contains { SpanReader.pastPredicate($0.trimmingCharacters(in: .punctuationCharacters)) }
    }

    /// 거리 뒤의 마디에 지난 풀이말이 있는가.
    func saysPast(after rest: Substring) -> Bool { happened(tail(rest).text[...]) }

    /// 때 뒤의 첫 풀이말이 지난 꼴인가.
    func saysPast(_ after: String) -> Bool {
        SpanReader.afterParticle(after).first { closes($0) }.map { SpanReader.pastPredicate($0.trimmingCharacters(in: .punctuationCharacters)) } ?? false
    }
    /// 거리 뒤가 지난 일인가 — 이름씨로 맺은 일(「두 달 뒤 출국」)도 든다.
    func done(_ rest: Substring) -> Bool { saysPast(after: rest) || linkedTail(rest) == .past && !endsPresent(rest) && Rx.strip(tail(rest).text).count > 1 }
    /// 거리 뒤의 마디가 다시 만난 일인가 — 처음 만난 일(「지금 아내를 만났다」) · 치르고 얻은 일(「시험을 봤다」)은 아니다.
    func reunites(_ rest: Substring) -> Bool {
        let s = tail(rest).text
        return Rx.has(s, p.reunion) && !Rx.has(s, p.firstMeeting)
    }
    /// 거리 바로 뒤에 고름 말로 이은 거리가 서는가.
    func leadsChoice(_ rest: Substring) -> Bool {
        let near = String(rest.prefix(32))
        return Rx.next(near, p.stepAfter, from: near.startIndex).map { isChoice(String(near[..<$0.range.lowerBound])) } ?? false
    }

    /// 지난 풀이말이 없이 지금 꼴의 풀이말로 끝나는가(「먹는다 · 걷고 싶습니다」) — 이름씨(「첫 휴가 · 제대」) · 「…함」으로 끝난 글은 아니다.
    func endsPresent(_ rest: Substring) -> Bool {
        let s = tail(rest).text
        return Rx.has(s, p.presentEnd) && !Rx.has(s, p.nounLast) && !happened(s[...])
    }

    /// 이름씨를 꾸미는 말의 꼴 — 앞일(「태어날」) · 이미 일어난 일(「태어난」) · 지금 꼴(「나오는」).
    enum Adnominal { case coming, done, going }

    /// 낱말 `k` 가 바로 뒤의 이름씨를 꾸미면 그 꼴 — 뒤가 매인 이름씨 · 곳과 때의 이름씨(「산 아래」) · 어찌말 · 풀이말(「다릴 다쳤다」의 「다릴」은 목적어다)이거나
    ///   두루 쓰는 이름씨가 있고 없음을 말하면(「볼 일이 생겼다 · 갈 곳이 없었다」) 아니다.
    ///   이름씨와 글자가 같은 말(「살 · 산 · 줄」)은 앞이 수면(「세 살 딸」) 꾸밈말이 아니다.
    ///   `timed` = 때를 말한 말 뒤 — 거리 뒤에서는 풀이말의 때와 갈리지 않는 지난 꾸밈말(「작년에 모은 돈」)까지 본다.
    func adnominal(_ said: [String], _ k: Int, timed: Bool = false) -> Adnominal? {
        guard k + 1 < said.count, !Rx.has(said[k + 1], p.notThing), !Rx.has(said[k + 1], p.adverbWord) else { return nil }
        let word = said[k], next = said[k + 1], pair = word + " " + next
        if closes(next) && !Rx.has(next, p.nounIs) || Rx.has(said[k...].prefix(4).joined(separator: " "), p.haveThing) { return nil }
        if Rx.has(word, p.twinWord), Rx.has(next, p.verbTail) || k > 0 && Rx.has(said[k - 1], p.numberOnly) { return nil }
        // 목적어가 잇달아 서면 앞의 것은 꾸밈말이다(「닿을 섬을」)
        if Rx.has(word, p.comingWord) || Rx.has(said[k...].prefix(3).joined(separator: " "), p.comingObject) { return .coming }
        if Rx.has(word, p.doneWord) || timed && (Rx.has(word, p.timedWord) || Rx.has(pair, p.timedPair) || k > 0 && Rx.has(said[k - 1] + " " + word, p.decidedWord)) { return .done }
        return Rx.has(word, p.goingWord) ? .going : nil
    }

    /// 꾸밈말 `k` 뒤의 풀이말이 앞선 일을 되돌리거나 끝맺는 일인가(「잃어버린 우산을 찾았다 · 빌린 돈을 갚았다」) — 꾸밈말은 그 앞에 있은 일이다.
    func undoes(_ said: [String], _ k: Int) -> Bool {
        let rest = said[(k + 1)...], end = rest.firstIndex { closes($0) } ?? rest.endIndex - 1
        return end >= rest.startIndex && Rx.has(rest[...end].joined(separator: " "), p.undoing)
    }

    /// 꾸밈말이 앞 마디 `before` 에서 이미 말한 일을 되받는가 — 「책을 빌렸는데 두 달 뒤에 빌린 책을 잃어버렸다」.
    private func echoes(_ word: String, _ before: String) -> Bool {
        guard let own = SpanReader.stems(word).first else { return false }
        return before.split(separator: " ").contains { SpanReader.pastPredicate(String($0)) && SpanReader.stems(String($0)).contains(own) }
    }
    /// 지난 꼴의 말에서 낸 줄기 — 「빌렸는데 · 빌린」 → 「빌리」. 줄어든 홀소리는 푼 것과 그대로인 것 둘을 내고, 끝의 ㄹ 받침은 뺀다(「만들었 · 만든」).
    static func stems(_ word: String) -> [String] {
        let all = word.trimmingCharacters(in: .punctuationCharacters).unicodeScalars.map { $0.value }
        let past = all.firstIndex { Hangul.final(Character(UnicodeScalar($0)!)) == 20 }
        guard let at = past ?? all.indices.last, (0xAC00...0xD7A3).contains(all[at]) else { return [] }
        let (first, vowel) = ((all[at] - 0xAC00) / 588, (all[at] - 0xAC00) % 588 / 28)
        // 「-았 · -었 · -은」은 줄기 뒤에 붙은 글자다
        let added = at > 0 && first == 11 && (past != nil ? [0, 4, 6] : [18]).contains(vowel)
        let head = all[..<(added ? at - 1 : at)], last = added ? all[at - 1] : all[at]
        guard (0xAC00...0xD7A3).contains(last) else { return [] }
        let final = (last - 0xAC00) % 28, bare = last - (added && final != 8 ? 0 : final)
        // ㅕ · ㅘ · ㅝ · ㅙ 와 「했 · 썼」
        let full: [UInt32: UInt32] = [6: 20, 9: 8, 14: 13, 10: 11, 4: 18]
        let opened = added || past == nil ? nil : (first == 18 && vowel == 1 ? 0 : full[vowel]).map { bare - vowel * 28 + $0 * 28 }
        return ([bare] + [opened].compactMap { $0 }).map { x in String(String.UnicodeScalarView((head + [x]).compactMap(UnicodeScalar.init))) }
    }

    /// 꾸밈말 `k` 가 꾸민 이름씨 덩이의 끝 — 조사가 붙은 첫 낱말이다(「열린 전국 대회에서」의 「대회에서」) · 없으면 빈 글.
    func nounEnd(_ said: [String], _ k: Int) -> String { said[(k + 1)...].prefix(3).first { Rx.has($0, p.withParticle) } ?? "" }

    /// 거리가 이 글에서 일어난 일의 때가 아니면 그 까닭 — 거리 뒤의 낱말을 차례로 보아 먼저 갈리는 것을 따른다. 일어난 일 · 앞일이면 nil.
    ///   꾸밈말은 거리에 걸리는 것만이다 — 이음 풀이말(「이사하고 …」) 뒤의 꾸밈말은 다른 마디의 것이고, 이미 일어난 꾸밈말(「태어난」)은 사이에 목적어 · 부사어가 없을 때,
    ///   앞에 놓인 일의 지금 꼴(「나오는」 · 「문 닫는」)은 바로 뒤에 섰을 때만 본다(「서울에서 온 친구를 만났다」의 거리는 만난 때다).
    ///   이미 일어난 꾸밈말이 뒤의 일이 일어난 자리면(「두 달 뒤에 열린 대회에서 이겼다」) 그 일의 때이기도 하고, 앞 마디 `before` 의 일을 되받거나 뒤가 그 일을 되돌리면 거리는 뒤의 일의 것이다.
    ///   말이 온 일(「두 달 뒤에 전화가 와서 다시 오라는 말을 들었다」)과 이은 일 뒤의 뉘우침(「두 달 뒤에 결혼하고 나서 더 늦게 할 걸 그랬다고 후회했다」)은 거리가 앞의 일에 걸린다.
    func aside(_ rest: Substring, before: String = "") -> Aside? {
        let s = tail(rest).text
        if Rx.has(s, p.ofNoun) { return .noun }
        let said = SpanReader.afterParticle(s).map { $0.trimmingCharacters(in: .punctuationCharacters) }.filter { !$0.isEmpty }
        var open = true, near = true   // 이음 풀이말이 아직 없다 · 목적어 · 부사어가 아직 없다
        for (i, word) in said.enumerated() {
            let next = i + 1 < said.count ? said[i + 1] : "", past = SpanReader.pastPredicate(word), coming = SpanReader.coda(word[...]) == 8
            if i > 0, Rx.has(said[i - 1] + " " + word, p.wordCame) { break }
            if unreal(word, next, said[(i + 1)...].prefix(4).joined(separator: " "), past: past, coming: coming) || Rx.has(said[i...].prefix(3).joined(separator: " "), p.unthought) {
                if !open, Rx.has(s, p.regretTold) { break }
                return .unreal
            }
            if told(word, next, past: past) && !feels(said[max(0, i - 2)...i].joined(separator: " ")) || (i < 3 && open && Rx.has(said[max(0, i - 1)...i].joined(separator: " "), p.scheduled) && !Rx.has(next, p.callsNext)) { return .told }
            if past, !Rx.has(word + " " + next, p.adnominalPast) { break }
            if Rx.has(word, p.comingWord) || Rx.has(word, p.presentModifier), Rx.has(next, p.asPlanned) { return .told }
            if coming, Rx.has(next, p.thingAs) { return .told }
            if open, i < 2, !next.isEmpty, !Rx.has(next, p.notThing), !Rx.has(said[i...].prefix(4).joined(separator: " "), p.haveThing), Rx.has(said[...i].joined(separator: " "), p.dueWord) || Rx.has(word + " " + next, p.duePair), !Rx.has(said[(i + 1)...].joined(separator: " "), p.changed) { return .noun }
            if open, let kind = adnominal(said, i), kind == .coming || kind == .done && near && !Rx.has(nounEnd(said, i), p.whereTail) && !undoes(said, i) && !echoes(word, before) { return .noun }
            open = open && !Rx.has(word, p.chainPredicate)
            near = near && !Rx.has(word, p.objectWord)
        }
        return linkedTail(rest) == .planned ? .told : nil
    }

    /// 앞의 때(`from` 에서 끝남)가 곧 센 거리(`to` 에서 끝남)의 날인가 — 「내일은 개업한 지 1년 되는 날이다」의 1년은 말하지 않은 개업한 날에서 센 것이다.
    func namesTheDay(_ s: String, from: String.Index, to: String.Index) -> Bool {
        from < to && Rx.has(String(s[from..<to].suffix(SpanReader.tailReach)) + s[to...].prefix(8), p.thatDay)
    }

    /// 하지 않은 일 · 몰랐던 일 — 「갈 걸 (그랬다)」 · 「올 줄 몰랐다」 · 「갔으면 · 갔더라면 · 갔어야」 · 「가고 싶었다」.
    private func unreal(_ word: String, _ next: String, _ rest: String, past: Bool, coming: Bool) -> Bool {
        if coming, Rx.has(rest, p.unknownNext) { return true }
        // 「해야 할 걸 끝냈다」의 「걸」은 것을이다
        let object = { (w: Substring) in SpanReader.pastPredicate(String(w)) && !Rx.has(String(w), p.regretWord) }
        if coming, Rx.has(next, p.regretNext), !rest.split(separator: " ").dropFirst().prefix(1).contains(where: object) { return true }
        if let r = Rx.first(word, p.regretEnd)?.range, SpanReader.coda(word[..<r.lowerBound]) == 8 { return true }
        return past && Rx.has(word, p.supposed) || Rx.has(word + " " + next, p.wished)
    }

    /// 옮긴 말이 그 말을 한 때의 느낌 · 모습인가(「고맙다고 전화가 왔다 · 보고 싶다는 연락 · 옷이 작다고 · 암이라는 진단」) — 거리는 그 말을 한 때다.
    ///   움직씨의 지금 꼴(「간다고」)과 잡아 둔 일(「시험이라고 · 생일이래」)은 앞일이다.
    func feels(_ said: String) -> Bool {
        if Rx.has(said, p.feltNow) || Rx.has(said, p.toldNoun) && !Rx.has(said, p.toldPlan) { return true }
        guard let state = Rx.first(said, p.toldState) else { return false }
        return ![4, 20].contains(SpanReader.coda(said[..<state.range.lowerBound]))
    }

    /// 옮긴 말(「온다고 · 가자고 · 된대 · 생일이래 · 온다는 소식」) — 옮긴 것이 지난 일이면(「이사했다고」) 그 일은 일어났다 · 「엄마라고 부르다」는 옮긴 말이 아니다.
    func told(_ word: String, _ next: String, past: Bool) -> Bool {
        if next.isEmpty, Rx.has(word, p.toldLast) { return true }
        // 「온대 · 온다는」은 앞 글자의 받침이 ㄴ 일 때만 옮긴 말이다 · 「대」로 끝나면 글의 끝에서만이다(「인대 수술」)
        let short = [p.toldShort, p.toldNow].lazy.compactMap { Rx.first(word, $0)?.range }.first { r in
            SpanReader.coda(word[..<r.lowerBound]) == 4 && (next.isEmpty || word[r].count > 1)
        }
        let of = Rx.first(word + " " + next, p.toldOf).map { String((word + " " + next)[..<$0.range.lowerBound]) }
        guard let head = Rx.first(word, p.toldEnd).map({ String(word[..<$0.range.lowerBound]) }) ?? short.map({ String(word[..<$0.lowerBound]) }) ?? of,
              !Rx.has(next, p.callsNext) else { return false }
        return !past || !SpanReader.pastPredicate(head)
    }
}
