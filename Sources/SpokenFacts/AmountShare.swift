import Foundation
import SpokenBase

/// 한 금액 가운데 내 몫 — 여럿의 값을 다 냈거나, 남과 나란히 샀거나, 똑같이 나눈 말에서 읽는다.
/// 금액이 하나이고 말의 꼴이 뚜렷할 때만 답하고, 아니면 다른 손의 답을 그대로 둔다.
extension RoleReader {
    /// 한 사람 값을 내가 몇 사람 몫까지 다 냈다고 말한 수(「인당 8천 원, 넷이 들어가면서 내가 다 냈어」) — 아니면 nil.
    func paidForAll(_ k: Int) -> Int? {
        guard said.count == 1, Rx.has(lead(k), p.perHead) else { return nil }
        let sentence = text[around(k)]
        guard Rx.has(sentence, p.paidByMeForAll), let n = heads(sentence), n > 1 else { return nil }
        return n
    }

    /// 한 사람 값을 내가 다 냈다면서 사람의 수를 둘 넘게 달리 말했나(「넷이 갔는데 두 명 것은 내가 다 냈어」) — 몇 사람 몫을 냈는지 갈린다.
    func isUnevenHeads(_ k: Int) -> Bool {
        let sentence = text[around(k)]
        guard said.count == 1, Rx.has(sentence, p.paidByMeForAll) else { return false }
        return Set(Rx.all(sentence, p.crowd).compactMap { Rx.groups(String(sentence[$0]), p.crowd)?.first { !$0.isEmpty }.flatMap(Self.count) }).count > 1
    }

    /// 남이 산 것과 나란히 말한 내 것(「누리가 두 장 사고 내가 한 장 샀어 · 나는 안 샀어」) — 그렇게 말하지 않았으면 nil.
    func mine(_ k: Int) -> PieceReader.Pieces.Mine? {
        if let known = kept.mine[k] { return known }
        let out = readMine(k)
        kept.mine[k] = .some(out)
        return out
    }

    private func readMine(_ k: Int) -> PieceReader.Pieces.Mine? {
        guard said.count == 1 else { return nil }
        let sentence = text[around(k)]
        // 「지수가 나 대신 6천 원 내 줬어」 — 내가 갚았다고 이어 말하거나(「내 줘서 바로 줬어」) 내 돈으로 냈으면(「내 카드로」) 내 돈이다
        if let paid = Rx.first(sentence, p.paidForMe), !Rx.has(sentence, p.myMoney), ![p.paidBack, p.backAfter].contains(where: { Rx.has(String(sentence[paid.range.upperBound...]), $0) }) { return .notBought }
        // 「누리가 두 잔 샀고 나는 안 샀어」 — 돈이 오간 말이 하나라도 있으면 이 금액이 그것일 수 있다
        if Rx.has(sentence, p.meNot), !Rx.has(sentence, p.anyMoved), isOthersPurchase(sentence) { return .notBought }
        guard let found = Rx.first(sentence, p.myCount), let n = found.g.dropFirst().first(where: { !$0.isEmpty }).flatMap(Self.count),
              !Rx.has(String(sentence[found.range.upperBound...]), p.handedOver), isOthersPurchase(String(sentence[..<found.range.lowerBound])) else { return nil }
        // 「커피 한 잔에 5천 원인데 … 나는 물 세 잔 샀어」 — 값을 매긴 것과 다른 것을 샀다
        if isApart(words(found.g[0]), from: pricedGoods(k)) { return .unclear }
        return .bought(n)
    }

    /// 사람을 임자로 세우고 산 것을 말했나(「누리가 두 장 · 형은 하나」) — 물건 이름(「영화표는 두 장」)은 아니다.
    private func isOthersPurchase(_ part: String) -> Bool {
        let people = text.words.people, named = Set(PeopleReader(part, words: text.words).read().names)
        return Rx.all(part, p.theirPurchase).contains { r in
            guard let who = Rx.groups(String(part[r]), p.theirPurchase)?.first else { return false }
            return people.kin.contains(who) || people.namesToo.contains(who) || named.contains(who)
        }
    }

    /// 금액에 바로 이어 똑같이 나눠 치렀다고 말한 값의 몫 — 둘이 나눴거나 나를 넣어 센 수를 말했으면 그 수, 둘보다 많을 수 있으면 `.unclear`, 나눈 말이 없으면 nil.
    /// 「나눠 냈다」는 나를 넣어 센 수를 말했을 때만 나눈다(「우리 셋이 9만 원 나눠 냈다」) — 「친구랑 나눠 냈다」는 말한 값 그대로다.
    /// 나눈 말이 금액 앞에 서거나(「더치페이로 2만 원 냈다」) 금액과의 사이에 딴 말이 끼면(「두 번에 반씩」) 나누지 않는다.
    func split(_ k: Int) -> PieceReader.Pieces.Share? {
        guard said.count == 1, !isEach(k), !Rx.has(lead(k), p.perHead) else { return nil }
        let whole = around(k), sentence = text[whole]
        let rest = text[said[k].amount.range.upperBound..<whole.upperBound]
        // 「나눠 냈는데 내가 좀 더 냄」 — 똑같이 나누지 않았으면 내 몫은 말하지 않았다
        if Rx.has(rest, p.unevenly), Rx.has(sentence, p.split) { return .unclear }
        let half = Rx.first(rest, p.halved), even = half ?? Rx.first(rest, p.evenly)
        guard let found = even ?? Rx.first(rest, p.shared), Rx.has(String(rest[..<found.range.lowerBound]), p.splitGap), !Rx.has(sentence, p.allMine) else { return nil }
        let ours = Headcount.ours(in: text[whole.lowerBound..<said[k].amount.range.upperBound] + rest[..<found.range.lowerBound], words: text.words)
        // 「나눠 냈는데 각자 낸 금액은 달랐어」 — 똑같이 나눈 것이 아니다
        if even == nil, ours == nil || Rx.has(rest, p.apartShares) { return nil }
        // 「반반 냈어야 했는데 내가 냈어」 — 나누지 않았다
        if Rx.has(String(rest[found.range.upperBound...]), p.unreal) { return nil }
        if let ours, half == nil || ours == 2 { return .among(ours) }
        // 「친구 두 명이 · 저 두 명이서 반씩 냈다」 — 나를 넣어 세었는지 갈린다(「우리 두 명이」는 둘이다)
        if let who = Rx.groups(sentence, p.theirPair)?.first, Rx.has(who, p.thosePair) || PeopleReader.personWord(who, text.words.people) != nil { return .unclear }
        // 「반」은 둘이 나눈 말이다 — 사람을 대지 않아도 둘이다
        let reader = PeopleReader(sentence, words: text.words), names = reader.read().names, others = names.count
        // 「엔빵해서 태오한테 보냄」 — 받는 이 하나만 댔으면 몇이 나눴는지 말하지 않았다 · 「커피랑 케이크」의 랑은 나눈 사람을 댄 말이 아니다
        let isShared = reader.said.contains { word in
            guard let base = Rx.groups(word.text, p.sharedWith)?.first else { return false }
            return base == text.words.people.mister || PeopleReader.personWord(base, text.words.people) != nil || names.contains(where: base.hasPrefix)
        }
        let isNamedSharer = others == 1 && (isShared || !reader.said.contains { Rx.has($0.text, p.toWhom) })
        let isPair = !Rx.has(sentence, p.moreThanTwo) && others <= 1 && (half != nil || isNamedSharer || heads(sentence) == 2)
        return isPair ? .among(2) : .unclear
    }

    /// 말한 사람의 수 — 「두 명과」는 나를 뺀 수다. 말하지 않았거나 셀 수 없이 크면 nil.
    private func heads(_ sentence: String) -> Int? {
        guard let n = Rx.groups(sentence, p.crowd)?.first(where: { !$0.isEmpty }).flatMap(Self.count), n < Self.mostHeads else { return nil }
        return Rx.has(sentence, p.crowdWith) ? n + 1 : n
    }

    private static var mostHeads: Int { 1000 }
}
