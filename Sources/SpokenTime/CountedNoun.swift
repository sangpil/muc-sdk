import Foundation
import SpokenBase

// 이름씨에 딸린 때 — 「1990년에 지은 집」의 1990년은 그 집의 때이지 이 글의 일이 일어난 때가 아니다.
//   앞에 말한 때에서 세는 차례(`CountedSaid.swift`)가 그 때가 꾸미는 때인지 여기에 묻는다. 한 문장에 선 때들의 맡은 일은 `SaidRoles.swift` 가 정한다.

extension SpanReader {
    /// 글에 선 이름씨에 딸린 때들의 자리.
    func nounTimes(_ text: String, now: Date, context: SpokenReading.Context) -> [Range<Int>] {
        let times = mentions(SpanReader.blanked(SpanReader.splitSino(text, p), p.vagueUnit), now: now, context: context), chars = Array(text)
        return sentences(text).flatMap { own in
            let ms = times.filter { own.contains($0.mask.last!.lowerBound) }
            return ms.isEmpty ? [] : stands(ms, in: Clause(chars, own, times: ms)).filter(\.isNoun).flatMap(\.mask)
        }
    }

    /// 때 뒤의 말 `after` 가 그 때로 이름씨를 꾸미는가(「1990년에 지은 집으로」 · 「2088년부터 다니던 회사」 · 「2071년산 와인」).
    func belongsToNoun(_ after: String) -> Bool {
        guard !Rx.has(after, p.madeIn) else { return true }
        guard Rx.has(after, p.nounTime) else { return false }
        let said = SpanReader.afterParticle(after).map(String.init)
        return modifier(after) != nil || said.indices.first { closes(said[$0]) || usedTo(said, $0) }.map { usedTo(said, $0) } ?? false
    }
    /// 낱말 `k` 가 「-던」으로 뒤의 이름씨를 꾸미는가(「살던 집」) — 그 때부터 하던 일이라 셀 자리는 아니어도 그 때의 것이다.
    func usedTo(_ said: [String], _ k: Int) -> Bool {
        guard k + 1 < said.count, Rx.has(said[k], p.backModifier) else { return false }
        return Rx.has(said[k + 1], p.thingNoun) || !Rx.has(said[k + 1], p.notThing) && !Rx.has(said[k + 1], p.adverbWord) && !closes(said[k + 1])
    }
    /// 때 뒤의 말 `after` 가 그 때로 다른 이름씨를 꾸미는가 — 꾸미지 않으면 nil · 꾸미면 그 이름씨 뒤에 때를 말하지 않은 다른 일이 있는가.
    ///   지금 꼴(「3월에 다니는 회사를 그만뒀다」)과 뒤의 일이 일어난 자리(「3월에 열린 대회에서 이겼다」)를 꾸민 때 · 앞선 일을 되돌린 때(「3월에 잃어버린 우산을 찾았다」)는 뒤의 일의 때이기도 하다.
    ///   하지 않은 일(「2077년에 쓴 편지를 부치지 못하고」)은 다른 일이 아니다.
    func describesNoun(_ after: String) -> Bool? {
        guard let m = modifier(after), m.kind != .going, !undoes(m.said, m.k), !isPlace(m) else { return nil }
        return Rx.replacing(m.said[(m.k + 2)...].joined(separator: " "), p.undone, with: "").split(separator: " ").contains { closes($0) }
    }
    /// 꾸민 이름씨가 뒤의 일이 일어난 자리인가 — 간 곳에서 한 일은 간 때의 일이다(「3월에 간 바닷가에서 만났다」 ⟂ 「1990년에 지은 집에서 만났다」).
    func isPlace(_ m: (said: [String], k: Int, kind: Adnominal)) -> Bool {
        let noun = nounEnd(m.said, m.k)
        return Rx.has(noun, p.occasionAt) || Rx.has(m.said[m.k], p.visitWord) && Rx.has(noun, p.whereTail)
    }
    /// 때가 이름씨의 날을 말했는가(「마감이 [9월 30일]이었는데 · [지난 목요일]이 마감이었는데」) — 그 날에 일어난 일을 말한 것이 아니다. 때가 풀이말이거나 그 임자일 때만이다(「3월에는 방학이라서」의 3월은 그 일이 있던 때다).
    func namesDay(_ after: String) -> Bool {
        let said = after.split(separator: " ").map { $0.trimmingCharacters(in: .punctuationCharacters) }
        guard let k = said.firstIndex(where: { closes($0) || Rx.has($0, p.nounIs) }), Rx.has(said[k], p.nounIs) else { return false }
        return k == 0 && !after.hasPrefix(" ") || Rx.has(after, p.asSubject)
    }
    /// 때에 걸린 첫 꾸밈말 — 낱말들 · 그 번호 · 꼴. 셀 자리를 볼 때의 것이라 그 때부터 하던 일(「3월에 쓰던 차를 팔았다」)과 「…한 게 아니라」는 꾸밈말로 치지 않는다(`modifies` 는 친다).
    func modifier(_ after: String) -> (said: [String], k: Int, kind: Adnominal)? {
        let said = SpanReader.afterParticle(after).map { $0.trimmingCharacters(in: .punctuationCharacters) }
        for k in said.indices {
            if let kind = linked(adnominal(said, k, timed: true), said, k, from: 0, since: after.hasPrefix(words.from)) { return (said, k, kind) }
            if closes(said[k]) { return nil }
        }
        return nil
    }
    /// 낱말 `k` 가 때 뒤에서 이름씨를 꾸미면 그 꼴 — `from` = 때 뒤의 첫 낱말 · `since` = 「부터」가 붙은 때.
    func modifies(_ said: [String], _ k: Int, from: Int, since: Bool) -> Adnominal? {
        guard k + 1 < said.count else { return nil }
        let word = said[k], next = said[k + 1]
        if Rx.has(word, p.gluedThing) || k > from && Rx.has(said[k - 1] + " " + word, p.haltedWord) { return .done }
        if Rx.has(word, p.notWord), k + 2 < said.count, !Rx.has(said[k + 2], p.notThing), let kind = negated(said, k, from: from) { return kind }
        if Rx.has(next, p.thingNoun), k + 2 < said.count, let kind = ending(word) { return kind }
        return linked(usedTo(said, k) ? .done : adnominal(said, k, timed: true), said, k, from: from, since: since)
    }
    /// 꾸밈말의 꼴 `kind` 가 앞의 때에 걸렸으면 그 꼴 — 지금 꼴(「사는」)은 때 바로 뒤에 섰을 때만이고(「6년 전에 옆집 사는 분이 …」), 오래 한 일 · 옛일(「3월에 10년 다닌 회사를 · 예전에 산 옷을」)은 그 때의 일이 아니다(「2080년부터 10년 다닌 회사」는 그 때의 것이다).
    private func linked(_ kind: Adnominal?, _ said: [String], _ k: Int, from: Int, since: Bool) -> Adnominal? {
        guard let kind, kind != .going || k == from else { return nil }
        return !since && Rx.has(said[max(from, k - SpanReader.most)..<k].joined(separator: " "), p.ownWhen) ? nil : kind
    }
    /// 「안 · 못」 뒤의 낱말이 꾸밈꼴이면 그 꼴 — 토씨 없는 이름씨 뒤의 「안」은 안쪽일 수도 있어(「방 안 사진 정리를 했다」 ⟂ 「이모 안 가본 길을 갔다」) 꾸밈말로 아는 낱말만 본다. 때 바로 뒤의 「안 사실을」은 알게 된 것이다.
    private func negated(_ said: [String], _ k: Int, from: Int) -> Adnominal? {
        if let kind = adnominal(said, k + 1, timed: true) { return kind }
        guard k == from || Rx.has(said[k - 1], p.withParticle) && !Rx.has(said[k + 1], p.objectEnd) else { return nil }
        return ending(said[k + 1])
    }
    /// 꾸밈꼴의 말끝(「-ㄴ · -던 · -ㄹ · -는」).
    func ending(_ word: String) -> Adnominal? {
        if Rx.has(word, p.presentModifier) { return .going }
        return switch SpanReader.coda(word[...]) { case 4: .done; case 8: .coming; default: Rx.has(word, p.backModifier) ? .done : nil }
    }
}
