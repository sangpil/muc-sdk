import Foundation
import SpokenBase

// 돈을 받은 사람 — 일 앞에서 가까운 낱말부터 받는 이를 찾는다(「조카한테 · 언니 손에 · 거래처에 · 엄마가 조카 용돈 …」).

extension DoerReader {
    /// 받은 사람 — 말하지 않았으면 nil.
    func receiver(of d: Deed, until end: Int) -> Who? {
        let from = text.word(d.at).range.upperBound
        // 이은 말 뒤의 받는 이는 다음 일의 것이다(「줬고 조카한테 …」 · 「갚았고 저녁엔 내가 지훈이한테 …」)
        let isTied = Rx.has(text.after(d.range.upperBound), p.linked) || Rx.has(text.word(d.at).text, p.tiedWord)
        // 「나한테 줬고 엄마가 5만 원을 보냈어, 동생에게」 — 문장 끝으로 뺀 받는 이는 마지막에 말한 일의 것이다. 다음 금액 앞에 선 것(「5만 원 줬어, 동생한테도 3만 원 줬고」)은 그 금액의 것이다
        if [.give, .repay, .lend].contains(d.act), from < end, !isTied, end >= text.c.count || Sentence.ends(text.c, end), let last = Rx.groups(text[from..<end], p.lastWhom)?.first {
            return Rx.has(last, p.me) ? .me : receiver(near: d.at) ?? .other
        }
        if let who = receiver(before: d.at) { return who }
        // 「줬어 조카한테」
        guard from < end, !isTied else { return nil }
        let to = text[from..<end].split { !Hangul.isWord($0) }.lazy.map(String.init).first { Rx.has($0, p.toWhom) }
        return to.map { Rx.has($0, p.me) ? .me : .other }
    }

    /// 그 일과 같은 마디에서 댄 받는 이(「형이 나한테 3만 원 줬어, 동생한테도」의 나) — 대지 않았거나 꾸미는 말에 딸린 나이면(「나한테 있던 3만 원」) nil.
    private func receiver(near i: Int) -> Who? {
        var isHand = false, next = ""
        for w in text.wordsBefore(i) {
            if isHand, PeopleReader.personWord(w.text, text.words.people) != nil { return .other }
            isHand = Rx.has(w.text, p.inHand)
            if Rx.has(w.text, p.me) { return [p.relative, p.heldByMe].contains { Rx.has(next, $0) } ? nil : .me }
            if Rx.has(w.text, p.toWhom) { return .other }
            if closes(w.text) { return nil }
            next = w.text
        }
        return nil
    }

    func receiver(before i: Int) -> Who? {
        var isHand = false, hasDoer = false
        let before = text.wordsBefore(i)
        for (k, w) in before.enumerated() {
            // 「조카 손에 만 원 쥐여 줬다 · 이모 계좌로 보냈다」
            if isHand, Rx.has(w.text, p.ownHand) { return .me }
            if isHand, PeopleReader.personWord(w.text, text.words.people) != nil { return .other }
            isHand = Rx.has(w.text, p.inHand)
            if Rx.has(w.text, p.me) || k + 1 < before.count && isWithMe(w.text, after: before[k + 1].text) { return .me }
            // 「형이 거래처에 3만 원 보냈다」 — 「친정에 놓아 드리라고 언니가 보냈다」의 친정은 다른 마디의 곳이다
            if Rx.has(w.text, p.toWhom) || Rx.has(w.text, p.fromWhom) || !hasDoer && Rx.has(w.text, p.toPlace) || isCrowd(w.text) { return .other }
            hasDoer = hasDoer || PeopleReader.subjectWord(w.text, text.words.people) != nil
            if deeds.said(in: w.range).isEmpty, closes(w.text) { break }
        }
        return isMoneyOwned(before: i) ? .other : nil
    }

    /// 나도 받은 사람인가(「할아버지가 나랑 동생한테 만 원씩 주셨다 · 우리 셋한테」).
    private func isWithMe(_ word: String, after front: String) -> Bool { Rx.has(word, p.toWhom) && Rx.has(front, p.withMe) || Rx.has(front, p.us) && Rx.has(word, p.usAll) }

    /// 임자 뒤에 토씨 없이 선 받는 이가 있나(「엄마가 조카 용돈 3만 원 줬다」) — 금액에 딸린 돈 이름의 주인이다.
    private func isMoneyOwned(before i: Int) -> Bool {
        let people = text.words.people
        var next = "", later = "", isOwned = false
        for w in text.wordsBefore(i) {
            // 「삼촌이 나랑 형 용돈 5만 원씩 줬다」 — 나도 받았다
            if isOwned, Rx.has(w.text, p.withMe) { return false }
            if isOwned, Rx.has(w.text, p.meDoer) || PeopleReader.subjectWord(w.text, people) != nil { return true }
            // 「엄마가 친구 선물값 3만 원 줬다」의 친구는 선물을 받을 사람이다
            let isSum = Rx.has(next + " ", p.moneyLead) && !Rx.has(next, p.giftCost) && later.first.map { Rx.has(String($0), p.numberTail) } ?? false
            if isSum, PeopleReader.personWord(w.text, people) != nil { isOwned = true } else if closes(w.text) { return false }
            (later, next) = (next, w.text)
        }
        return false
    }

    /// 토씨 없이 선 받는 이들인가(「할아버지가 손주들 만 원씩 주셨다」).
    private func isCrowd(_ word: String) -> Bool { word.hasSuffix(text.words.people.plural) && PeopleReader.personWord(String(word.dropLast()), text.words.people) != nil }
}
