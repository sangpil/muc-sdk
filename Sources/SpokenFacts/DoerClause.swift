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
        guard let at = before.indices.first(where: { isInnerMe($0, of: before) || outerDoer($0, of: before, act) != nil }),
              var end = before[..<at].indices.last(where: { endsClause(before[$0].text) || $0 == at - 1 && isNow(before[$0].text) }) else { return nil }
        let clause = before[end..<at], isMyNews = clause.contains { Rx.has($0.text, p.reasonDay) }
        // 「친구들까지 내가 사 줘서」 — 그 일을 받은 사람이다(「엄마만 내 생일이라 냈다」는 낸 사람이다)
        let front = before.indices.dropFirst(at + 1).prefix(Self.outerWords).first { outerDoer($0, of: before, act) != nil && (isMyNews || !Rx.has(before[$0].text, p.onlyHim)) || isBarrier(before[$0]) }
        guard let front else { return nil }
        guard isInnerMe(at, of: before) else { return isOuterMe(before[front].text, over: clause, front > at + 1 ? before[front - 1].text : nil) ? Inner(words: end..<at + 1, doer: .me) : nil }
        guard let who = outerDoer(front, of: before, act) else { return nil }
        // 「친구가 내가 먹고 싶은 케이크 …」 — 이은 말 뒤의 꾸밈말까지 한 마디다
        if end > 0, Rx.has(before[end - 1].text, p.auxiliary) { end -= 1 }
        let later = before[..<end]
        // 「이모가 내 생일이라 준 5만 원으로」 — 바깥 임자는 뒤에 온 꾸밈말의 것이다
        if isNoun(before[end].text) || later.contains(where: { isNoun($0.text) && endsClause($0.text) }) { return Inner(words: end..<at + 1, doer: nil) }
        // 「아빠도 내가 모시고 가서 10만 원 냈다 · 회사에서 내가 사서 냈다」 — 「이 · 가」 없이 선 사람과 자리는 까닭을 옮겨 말했을 때만 준 사람이다
        if !isMyNews, !Rx.has(before[front].text, p.subjectTail), !isStated(clause, act) { return nil }
        // 「엄마가 내가 돈 없다고 해서 · 동생이 내가 아파서 약 사다 줘서」 — 그 사람의 말을 듣거나 덕을 보고 내가 줬는지 갈린다
        return Inner(words: end..<at + 1, doer: isAskedOutside(before[..<at]) || later.contains { isHeard($0) || Rx.has($0.text, p.favored) } ? .unclear : who)
    }

    /// 남이 임자인 낀 마디 너머의 나인가 — 「나는」은 그 마디가 까닭일 때만이다(「나는 엄마가 바빠서 보냈다」). 「나는 엄마가 생일이라고 줬어」의 나는 받은 사람이다.
    /// `next` 는 나와 그 마디 사이에 선 말이다 — 「내가 아는 형이 힘내라고」의 나는 그 사람을 꾸미는 말의 임자고(「내가 작은 누나가」는 아니다), 「내가 보기엔 엄마가 바빠서」의 나는 말하는 나다.
    private func isOuterMe(_ word: String, over clause: ArraySlice<SpokenWord>, _ next: String?) -> Bool {
        if let next, Rx.has(next, p.myView) || Rx.has(next, p.adorns) && ![p.neutralWord, p.innerMod].contains(where: { Rx.has(next, $0) }) { return false }
        return Rx.has(word, p.meAsDoer) || Rx.has(word, p.meDoer) && clause.contains { Rx.has($0.text, p.sinceEnd) && !hasCome($0) }
    }

    /// 남이 건네며 댄 까닭인가(「내가 취직했다고」) — 「내가 산다고」는 내가 치르며 한 말이다.
    private func isStated(_ clause: ArraySlice<SpokenWord>, _ act: Act) -> Bool {
        [.give, .repay, .lend].contains(act) && clause.contains { Rx.has($0.text, p.quotedFor) }
    }

    /// 달라고 한 이가 바깥 임자인가(「동생이 내가 월급 받았다고 용돈 달라고 해서」) — 나의 말이면(「엄마가 내가 용돈 달라고 해서」) 아니다.
    private func isAskedOutside(_ later: ArraySlice<SpokenWord>) -> Bool {
        guard let mine = later.lastIndex(where: { Rx.has($0.text, p.saidEnd) }), !Rx.has(later[mine].text, p.asks) else { return false }
        return later[..<mine].contains { Rx.has($0.text, p.asks) }
    }

    /// 지금 꼴로 뒤의 이름씨를 꾸미는 말인가(「내가 아는 식당에서」의 아는) — 때를 이르는 말(「오늘은」)은 아니다.
    private func isNow(_ word: String) -> Bool { Rx.has(word, p.nowMod) && !Rx.has(word, p.neutralWord) }

    /// 임자와 풀이말 사이에 서도 그 임자의 일인 말인가 — 금액 · 어찌말이거나 산 물건의 이름이다(「지수가 케이크 3만 원에 샀다」).
    func isPayerGap(_ w: SpokenWord) -> Bool {
        text.words.adverbs.contains(w.text) || [p.payerGap, p.goodsWord].contains { Rx.has(w.text, $0) }
            || !closes(w.text) && ![p.saidEnd, p.adorns, p.relative, p.doingMod].contains { Rx.has(w.text, $0) } && Goods(w.text, words: text.words) != nil
    }

    /// 뒤의 이름씨를 꾸미는 사람의 일인가(「하는 식당에서 · 먹을 간식」) — 때를 꾸미거나(「가는 길에 · 볼 때」) 금액 앞에 선 것은 아니다.
    func isDoing(_ word: String, before noun: String) -> Bool { Rx.has(word, p.doingMod) && !noun.isEmpty && ![p.whenNoun, p.moneyWord].contains { Rx.has(noun, $0) } }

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

    /// 걷기의 `k` 번째 낱말이 바깥 임자로 선 남이면 그 답 — 낱말이기도 한 이름(「지수가」)도 여기서는 사람이다.
    /// 토씨 없이 부른 이름은 바로 뒤에 내가 설 때만이다(「도현이 내 생일이라고」 — 「도현이 것까지 내가 계산해서」의 도현이는 뒷말의 주인이고, 「도현이 내가 취직했다고」는 받은 사람일 수도 있다).
    private func outerDoer(_ k: Int, of before: [SpokenWord], _ act: Act) -> Who? {
        let word = before[k].text
        // 「회사에서 내 생일이라 3만 원 냈다」 — 치른 일의 「회사에서」는 내가 있던 자리다
        if Rx.has(word, p.placeWord), ![.give, .repay, .lend].contains(act) { return nil }
        if isBareName(word) { return k == 0 || !isInnerMe(k - 1, of: before) ? nil : Rx.has(before[k - 1].text, p.meDoer) ? .unclear : .other }
        return Rx.groups(word, p.subjectTail).map { isName($0[0]) } ?? false ? .other : named(word, act)
    }

    /// 「이」를 붙여 부른 이름에 토씨가 없나(「하준이 신발 사 줬다」) — 임자인지 뒷말의 주인인지 갈린다.
    func isBareName(_ word: String) -> Bool {
        let name = PeopleReader.called(word, text.words.people)
        return name != word && name.count == 2 && PeopleReader.isGivenName(name, text.words.people)
    }

    /// 바깥 임자를 찾는 눈이 넘지 못하는 낱말 — 다른 마디의 끝 · 사람의 일로 꾸민 말(「형이 아는 식당에서 · 형이 먹을 치킨」) · 금액 · 받는 이 · 쉼표 앞이다.
    private func isBarrier(_ w: SpokenWord) -> Bool {
        w.comma || endsClause(w.text) || isNow(w.text) || [p.meDoer, p.toWhom, p.moneyWord, p.doingMod].contains { Rx.has(w.text, $0) }
    }

    private func endsClause(_ word: String) -> Bool { [p.closes, p.relative].contains { Rx.has(word, $0) } }

    /// 이름씨를 꾸미는 말로 끝났나(「부탁한 · 싶은」).
    private func isNoun(_ word: String) -> Bool { isAdnominal(word) && !Rx.has(word, p.butEnd) }
}
