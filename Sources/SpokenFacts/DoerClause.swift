import Foundation
import SpokenBase

// 임자와 풀이말 사이에 낀 마디 — 임자 둘이 잇달아 서면 안쪽 것은 낀 마디의 임자고, 바깥 것이 풀이말의 임자다.

extension DoerReader {
    /// 나와 남이 잇달아 선 낀 마디(「삼촌이 내가 취직했다고 · 형이 내가 부탁한 · 엄마가 나한테 필요한 · 할머니가 내 생일이라 · 내가 엄마가 아파서」).
    struct Inner {
        /// 그 마디의 낱말들(걷기의 번호) — 풀이말의 임자를 찾을 때 통째로 지난다.
        let words: Range<Int>
        /// 까닭을 댄 마디이면 풀이말의 임자 — 꾸미는 말이면 nil 이고, 바깥 임자는 걷기가 읽는다.
        let doer: Who?
    }
    /// 낀 마디의 나를 넘어 바깥 임자를 찾는 낱말 수(「형이 어제 저녁에 내가 부탁한」).
    private static let outerWords = 3
    /// 내 일을 댄 말과 그 주인 사이의 낱말 수(「우리 큰아들 생일이라」).
    private static let newsWords = 2

    func inner(_ before: [SpokenWord], _ act: Act) -> Inner? {
        guard let at = before.indices.first(where: { isInnerMe($0, of: before) || outerDoer(before[$0], act) != nil }), var end = before[..<at].lastIndex(where: { endsClause($0.text) }) else { return nil }
        let front = before.dropFirst(at + 1).prefix(Self.outerWords).first { outerDoer($0, act) != nil || isBarrier($0) }
        guard isInnerMe(at, of: before) else { return front.map { Rx.has($0.text, p.meAsDoer) } ?? false ? Inner(words: end..<at + 1, doer: .me) : nil }
        guard let who = front.flatMap({ outerDoer($0, act) }) else { return nil }
        // 「친구가 내가 먹고 싶은 케이크 …」 — 이은 말 뒤의 꾸밈말까지 한 마디다
        if end > 0, Rx.has(before[end - 1].text, p.auxiliary) { end -= 1 }
        let later = before[..<end]
        // 「이모가 내 생일이라 준 5만 원으로」 — 바깥 임자는 뒤에 온 꾸밈말의 것이다
        if isNoun(before[end].text) || later.contains(where: { isNoun($0.text) && endsClause($0.text) }) { return Inner(words: end..<at + 1, doer: nil) }
        // 「엄마가 내가 돈 없다고 해서 · 동생이 내가 아파서 약 사다 줘서」 — 그 사람의 말을 듣거나 덕을 보고 내가 줬는지 갈린다
        return Inner(words: end..<at + 1, doer: later.contains { isHeard($0) || Rx.has($0.text, p.favored) } ? .unclear : who)
    }

    /// 다니러 온 말인가(「놀러 와서」) — 「케이크 사 와서 · 데리러 와서」는 그 사람의 덕을 본 까닭이다.
    func hasCome(_ w: SpokenWord) -> Bool { Rx.has(w.text, p.came) && !Rx.has(text.lead(to: w.range.upperBound, from: 0), p.cameFor) }

    /// 내가 듣거나 본 까닭에서 끝난 낱말인가(「급하다고 해서 · 필요하대서 · 조르길래」).
    func isHeard(_ w: SpokenWord) -> Bool { Rx.has(w.text, p.sawEnd) || Rx.has(text.lead(to: w.range.upperBound, from: 0), p.toldReason) }

    /// 낀 마디의 임자로 선 나인가 — 「내가」, 「나한테」에 「필요한」이 이어진 것, 「내 · 우리」에 내 일(「생일이라 · 이사했다고」)이 이어진 것이다.
    private func isInnerMe(_ k: Int, of before: [SpokenWord]) -> Bool {
        let w = before[k].text
        if Rx.has(w, p.meDoer) { return !Rx.has(text.after(before[k].range.lowerBound), p.forMe) }
        if Rx.has(w, p.me) { return k > 0 && Rx.has(before[k - 1].text, p.neededMod) }
        guard Rx.has(w, p.ownsNews), let day = before[max(0, k - Self.newsWords)..<k].lastIndex(where: { Rx.has($0.text, p.reasonDay) }) else { return false }
        return before[day + 1..<k].allSatisfy { isNewsOwner($0.text) || !Rx.has($0.text, p.particleEnd) }
    }

    /// 바깥 임자로 선 남이면 그 답 — 낱말이기도 한 이름(「지수가」)도 여기서는 사람이다.
    private func outerDoer(_ w: SpokenWord, _ act: Act) -> Who? {
        named(w.text, act) ?? (Rx.groups(w.text, p.subjectTail).map { isName($0[0]) } ?? false ? .other : nil)
    }

    /// 바깥 임자를 찾는 눈이 넘지 못하는 낱말 — 다른 마디의 끝 · 금액 · 받는 이 · 쉼표 앞이다.
    private func isBarrier(_ w: SpokenWord) -> Bool { w.comma || endsClause(w.text) || [p.meDoer, p.toWhom, p.moneyWord].contains { Rx.has(w.text, $0) } }

    private func endsClause(_ word: String) -> Bool { [p.closes, p.relative].contains { Rx.has(word, $0) } }

    /// 이름씨를 꾸미는 말로 끝났나(「부탁한 · 싶은」).
    private func isNoun(_ word: String) -> Bool { isAdnominal(word) && !Rx.has(word, p.butEnd) }
}
