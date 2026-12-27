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
    /// 때에 걸린 첫 꾸밈말 — 낱말들 · 그 번호 · 꼴. 지금 꼴(「사는」)은 때 바로 뒤에 섰을 때만 그 때에 걸린다(「6년 전에 옆집 사는 분이 …」).
    ///   오래 한 일 · 옛일(「3월에 10년 다닌 회사를 · 예전에 산 옷을 …」)은 그 때에 일어난 일이 아니다 — 그 때는 뒤의 일의 것이다(「2080년부터 10년 다닌 회사」의 때는 꾸밈말의 것이다).
    func modifier(_ after: String) -> (said: [String], k: Int, kind: Adnominal)? {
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
