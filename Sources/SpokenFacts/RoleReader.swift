import Foundation
import SpokenBase

/// 금액이 글에서 맡은 뜻.
enum Role {
    /// 깎은 몫(「만 원 깎아서」) · 얹은 몫(「만 원 더 주고」).
    case cut, extra
    /// 제 몫(「내 몫은 3만 원」 · 「셋이 2만 원씩」) · 벌여 말한 것을 합한 값(「합쳐서 5만 원」).
    case share, total
    /// 치른 값(「3만 원에 샀다」) · 값표나 부르는 값(「정가 5만 원인데」).
    case paid, asked
    /// 치르거나 받은 돈이 아니라 곁에 둔 돈(「예산 30만 원」 · 「12만 원 남았는데」).
    case aside
    /// 돈이 움직이지 않은 몫 — 다른 값과 견준 차이(「작년보다 5만 원 올라서」)나 받지 못한 할인(「5천 원 할인 못 받고」).
    case unmoved
    /// 뜻을 따로 말하지 않은 금액.
    case plain
}

/// 금액마다 한 번만 짓는 앞뒤의 글과 맡은 뜻 — 여러 손이 거듭 묻는다.
private final class Kept {
    var after: [Int: String] = [:], lead: [Int: String] = [:], role: [Int: Role] = [:]
}

/// 금액마다 앞뒤의 말에서 맡은 뜻을 읽는 손.
struct RoleReader {
    /// 함께 한 일이라고 말했는지 거슬러 보는 금액의 수.
    private static let back = 3
    /// 합한 값인지 거슬러 더해 보는 금액의 수.
    static let addends = 8

    let text: MoneyText
    let said: [Told]
    private let kept = Kept()
    var p: FactWords.Patterns { text.p }

    init(text: MoneyText, said: [Told]) { (self.text, self.said) = (text, said) }

    /// `k` 번째 금액 뒤의 글 — 다음 금액 너머까지 · 다음 금액 앞까지.
    func after(_ k: Int) -> String {
        if let known = kept.after[k] { return known }
        let out = text.after(said[k].amount.range.upperBound)
        kept.after[k] = out
        return out
    }

    func tail(_ k: Int) -> String {
        let rest = said[k].rest
        return text[rest.lowerBound..<min(rest.upperBound, rest.lowerBound + MoneyText.reach)]
    }

    /// `k` 번째 금액 앞의 글 — 앞 금액이나 문장의 처음부터.
    func lead(_ k: Int) -> String {
        if let known = kept.lead[k] { return known }
        let out = text.lead(to: said[k].amount.range.lowerBound, from: k == 0 ? 0 : said[k - 1].amount.range.upperBound)
        kept.lead[k] = out
        return out
    }

    /// `k` 번째 금액이 맡은 뜻.
    func role(_ k: Int) -> Role {
        if let known = kept.role[k] { return known }
        let out = read(k, after(k), lead(k))
        kept.role[k] = out
        return out
    }

    private func read(_ k: Int, _ after: String, _ lead: String) -> Role {
        if Rx.has(lead, p.versus), Rx.has(after, p.differs) { return .unmoved }
        if isCut(k, after, lead) { return isMissed(k, after) ? .unmoved : .cut }
        if Rx.has(after, p.uncut) || isShift(k, after) { return .unmoved }
        // 「1인당 5천 원 추가」 — 몫을 말했으면 얹은 값도 제 몫이다
        if Rx.has(lead, p.shareLead) { return .share }
        if Rx.has(after, p.extra) { return .extra }
        if isShare(k, after, lead) { return .share }
        if Rx.has(lead, p.budgetLead) { return .aside }
        if Rx.has(lead, p.totalLead) && !Rx.has(after, p.leftover) && !isNewTopic(k, lead) || isSum(k) || isSetPrice(k) { return .total }
        if Rx.has(after, p.tag) { return .asked }
        if Rx.has(after, p.balance) || Rx.has(after, p.freed) || k > 0 && Rx.has(after, p.rebate) || isBought(k) { return .aside }
        if Rx.has(after, p.landed) || Rx.has(lead, p.paidLead) || Rx.has(lead, p.arrow) { return .paid }
        if isAsked(k) { return .asked }
        return Rx.has(after, p.paid) ? .paid : .plain
    }

    // ── 몫

    /// 깎은 몫인가 — 「쿠폰으로 3만 원 결제」의 3만 원은 치른 값이고, 「상품권 5만 원 받았다」의 5만 원은 받은 값이다(「할인 5천 원 받았다」는 깎은 몫이다).
    private func isCut(_ k: Int, _ after: String, _ lead: String) -> Bool {
        if isChange(k) || isRestated(k) || k > 0 && Rx.has(after, p.couponTail) { return true }
        if Rx.has(after, p.cut), !isDrawn(k, after, lead) { return !isBeforeCut(k) }
        // 「5만 원에서 5천 원 빠져서 · 월급 200만 원에서 9만 원 떼이고」 — 앞 금액에서 빠진 몫이다
        if k > 0, Rx.has(after, p.dropped) && isFrom(k - 1) || Rx.has(after, p.withheld) && (isFrom(k - 1) || Rx.has(self.lead(k - 1), p.incomeNoun)) { return true }
        // 「3만 4천 원 나온 거 4천 원은 됐다고 하셨다」
        if k > 0, Rx.has(after, p.waived), isAsked(k - 1) { return true }
        guard Rx.has(lead, p.cutLead), ![p.paid, p.tag, p.spent, p.paying].contains(where: { Rx.has(after, $0) }) else { return false }
        if Rx.has(lead, p.saleLead) { return true }
        // 「백화점 상품권 5만 원」 — 다른 금액이 없고 썼다고 말하지 않았으면 그것의 값이다
        return !Rx.has(after, p.gifted) && (said.count > 1 || Rx.has(after, p.redeemed))
    }

    /// 담아 둔 곳에서 꺼낸 돈인가(「통장에서 10만 원 뺐다 · 서랍에서 3만 원 빼서」) — 값에서 뺀 것(「정가에서 5천 원 빼서」)과 빼 준 것(「카페에서 5백 원 빼 줬다」)은 깎은 몫이다.
    private func isDrawn(_ k: Int, _ after: String, _ lead: String) -> Bool { Rx.has(lead, p.drawLead) || Rx.has(lead, p.placeLead) && Rx.has(after, p.pulled) && !(k > 0 && isPriced(k - 1)) }

    /// 치르고 거슬러 받은 돈인가(「5만 원 내고 만 원 거슬러 받았다 · 거스름돈 2만 원」) — 치른 값에서 빠진다.
    func isChange(_ k: Int) -> Bool { k > 0 && (Rx.has(after(k), p.change) || Rx.has(lead(k), p.changeLead)) }

    /// 앞 금액의 몫을 비율로 다시 말했나(「3만 원인데 3천 원, 10% 할인」).
    private func isRestated(_ k: Int) -> Bool {
        guard k > 0, let all = said[k - 1].amount.value, let part = said[k].amount.value, let off = off(k), off > 0 else { return false }
        return (all * off).rounded() == part
    }

    /// 그 몫에 더 얹어 깎았다고 말했나(「만 원 깎고 10% 더」).
    func isMore(_ k: Int) -> Bool { Rx.has(tail(k), p.more) }

    /// 남이 임자로 바로 앞에 섰나(「형이 4만 원 보태서」).
    func isByOther(_ k: Int) -> Bool { words(lead(k)).last.map { PeopleReader.subject($0, text.words.people) != nil } ?? false }

    /// 부른 값을 나와 남이 나눈 몫인가(「밥값 6만 원 내가 2만 원 형이 4만 원」).
    func isDivided(_ k: Int, _ at: Int) -> Bool {
        guard at == k - 1, k + 1 < said.count, said[at].goesOn, said[k].goesOn, isMeAlone(k) else { return false }
        guard let all = said[at].amount.value, let own = said[k].amount.value, let rest = said[k + 1].amount.value else { return false }
        return own + rest == all
    }

    /// 뒤에 선 할인의 이름이 다음 금액의 것인가(「5만 원 적립금 5천 원 빼고 · 2만 원 쿠폰 모아서 5천 원 깎였다」) — 「5천 원 할인 4만 5천 원」의 할인은 앞 금액의 것이다.
    private func isBeforeCut(_ k: Int) -> Bool {
        guard k + 1 < said.count, said[k].goesOn, let all = said[k].amount.value, let off = said[k + 1].amount.value, off < all else { return false }
        let rest = text[said[k].rest]
        return Rx.has(rest, p.cutNoun) || Rx.has(rest, p.cutBy) && Rx.has(after(k + 1), p.cut)
    }

    /// 받지 못한 할인인가 — 못 받았다고 말했거나(「5천 원 할인 못 받고 · 쿠폰 깜빡해서」), 깎아 달라고만 했다(「2만 원 깎아 달라고 했는데 · 2만 원만 깎아 달라니까 만 원 깎아 주셨다」).
    private func isMissed(_ k: Int, _ after: String) -> Bool {
        if Rx.has(tail(k), p.missed) || Rx.has(lead(k), p.cutLead) && Rx.has(after, p.unused) { return true }
        return Rx.has(after, p.plea) && (k + 1 < said.count && Rx.has(self.after(k + 1), p.cut) || !Rx.has(tail(k), p.granted))
    }

    /// 뒤에 말한 값이 오르거나 내린 몫인가(「5만 원이나 올라 98만 원 됐다」).
    private func isShift(_ k: Int, _ after: String) -> Bool {
        guard k + 1 < said.count, said[k].goesOn, Rx.has(after, p.shifted), let by = said[k].amount.value, let now = said[k + 1].amount.value else { return false }
        return by < now
    }

    /// 깎아 말한 비율(「20% 할인받아」 → 0.2 · 「반값에」 → 0.5 · 「10% 할인받고 5% 더」 → 0.145) — 말하지 않았거나 받지 못했으면 0, 하나로 읽히지 않으면 nil(「10~20% 할인 · 하나만 20% 할인」).
    func off(_ k: Int) -> Double? { off(in: text[said[k].rest]) }

    /// 값표 앞에서 말한 비율(「20% 싸게 샀다 원래 6만 원」 → 0.2).
    func offBefore(_ k: Int) -> Double? { Rx.has(lead(k), p.tagLead) ? off(in: lead(k)) : 0 }

    private func off(in rest: String) -> Double? {
        let cuts = Rx.all(rest, p.percent)
        guard let first = Rx.first(rest, p.half)?.range ?? cuts.first, !Rx.has(String(rest[first.lowerBound...]), p.missed) else { return 0 }
        guard Rx.has(String(rest[first]), p.percent) else { return 0.5 }
        var kept = 1.0
        for cut in cuts {
            if Rx.has(String(rest[..<cut.lowerBound]), p.percentRange) { return nil }
            let off = Rx.groups(String(rest[cut]), p.percent)?.first { !$0.isEmpty }.flatMap { NumeralStack(Array($0)[...])?.value ?? Double($0) }
            kept *= 1 - min(off ?? 0, 100) / 100
        }
        return 1 - kept
    }

    /// 제 몫인가 — 나눈 뒤의 값이거나(「셋이 나누니까 3천 원」), 여럿이 저마다 낸 값이거나(「셋이 2만 원씩」), 함께 치른 일에서 나를 따로 말했다(「셋이 샀는데 나는 4만 원 냈다」).
    /// 받는 이나 물건이 여럿인 값(「엄마랑 아빠한테 10만 원씩 · 만 원씩 두 개」)은 아니다.
    private func isShare(_ k: Int, _ after: String, _ lead: String) -> Bool {
        if k > 0, Rx.has(lead, p.splitLead) || said[k - 1].goesOn && isQuotient(k) { return true }
        if Rx.has(after, p.each) { return isTogether(k) && times(k) == nil && PieceReader(text[said[k].rest], words: text.words).read() == .none }
        return k > 0 && Rx.has(lead, p.meLead) && (Rx.has(after, p.burden) || isTogether(k) || Rx.has(self.lead(k - 1), p.totalLead))
    }

    /// 합한 값 뒤에서 제 몫만 말했나(「인당 2만 원 총 8만 원이라 친구한테 내 몫 보냈다」).
    func isOwnShare(_ k: Int) -> Bool { Rx.has(tail(k), p.ownShare) }

    /// 몫이라고 바로 곁에서 말했나(「15만 원 + 3만 원 다섯이서 나눠서 인당 3만 6천 원 · 아랫집에서 10만 원 보태 줘서 우리는 30만 원 부담」).
    func isSplit(_ k: Int) -> Bool { [p.split, p.shareLead].contains { Rx.has(lead(k), $0) } || Rx.has(after(k), p.burden) }

    /// 여럿이 함께 한 일이라고 말했나 — 앞 문장에서는 나눴다고 말한 것만 본다.
    func isTogether(_ k: Int) -> Bool {
        var isSame = true
        for j in stride(from: k, through: max(0, k - Self.back), by: -1) {
            if j < k { isSame = isSame && said[j].goesOn }
            if Rx.has(lead(j), p.split) || isSame && Rx.has(lead(j), p.group) { return true }
        }
        return false
    }

    /// 앞에서 말한 금액들을 합한 값인가 — 저마다의 값에 수를 곱했거나(「조카 다섯 만 원씩 5만 원」), 바로 앞의 금액 둘 이상을 더했다(「출장비 2만 원 부품값 5만 원 해서 7만 원」).
    func isSum(_ k: Int) -> Bool {
        guard k > 0, let all = said[k].amount.value, let one = said[k - 1].amount.value, one > 0 else { return false }
        if said[k - 1].goesOn, Rx.has(text[said[k - 1].rest], p.eachOnly) { return all > one && (all / one).rounded() * one == all }
        // 「아메리카노 4500원 두 잔 9천 원 냈다」
        if said[k - 1].goesOn, let n = bareCount(k - 1), one * Double(n) == all { return true }
        // 「빵 2천 원 샌드위치 5천 원」 — 제 물건을 말한 금액은 합한 값이 아니다
        let isTold = Rx.has(lead(k), p.totalLead)
        guard isTold || words(text[said[k - 1].rest.lowerBound..<said[k].amount.range.lowerBound]).allSatisfy(isNeutral) else { return false }
        var sum = one
        guard isAddend(k - 1), isTold || said[k - 1].goesOn else { return false }
        for j in stride(from: k - 2, through: max(0, k - Self.addends), by: -1) {
            guard isAddend(j), isTold || said[j].goesOn, let v = said[j].amount.value else { return false }
            sum += v
            if sum >= all { return sum == all }
        }
        return false
    }

    /// 앞의 금액들과 다른 일을 새로 꺼낸 합인가(「점심 8천 원 냈다. 이번 달 식비 총 30만 원이다」) — 「오늘은 총 5만 원」은 앞의 것까지 더한 말이다.
    private func isNewTopic(_ k: Int, _ lead: String) -> Bool {
        guard k > 0 else { return false }
        return words(lead).contains { !isNeutral($0) && (Rx.has($0, p.topic) || !said[k - 1].goesOn && Rx.has($0 + " ", p.costLead)) } && !isSum(k)
    }

    /// 앞에서 셈한 값을 다시 말한 금액일 수 있나 — 딴 돈의 이름이 앞에 서지 않고 같은 문장에 이어졌거나 치른 값이라고 말했다.
    func isSame(_ k: Int) -> Bool { said[k].span.lowerBound == said[k].amount.range.lowerBound && (said[k - 1].goesOn || role(k) == .paid) }

    /// 다른 데서 있던 일이라고 말했나(「딴 가게에서 2만 원 할인받았다」).
    func isElsewhere(_ k: Int) -> Bool { Rx.has(lead(k), p.elsewhere) }

    /// 남이 낸 몫 뒤에 나머지를 내가 냈다고 말했나(「친구가 2만 원 내고 나머지는 내가 냈다」).
    func isRemainder(_ k: Int) -> Bool { Rx.has(tail(k), p.remainder) }

    /// 여럿을 묶은 값인가(「한 장 만 원 세 장 2만 5천 원 · 1박 8만 원 2박 15만 원」) — 하나의 값을 앞에서 말했다.
    private func isSetPrice(_ k: Int) -> Bool {
        guard k > 0, said[k - 1].goesOn else { return false }
        return Rx.has(lead(k), p.setLead) && Rx.has(lead(k - 1), p.eachLead) || again(k - 1, lead(k), p.roundsLead) != nil
    }

    /// 되판 값 앞에서 말한 산 값인가(「30만 원 주고 산 자전거 20만 원에 팔았다」).
    private func isBought(_ k: Int) -> Bool { k + 1 < said.count && said[k].goesOn && Rx.has(after(k), p.bought) && Rx.has(self.after(k + 1), p.sold) }

    /// 벌여 놓기만 한 금액인가(「축의금 10만 원에 화환 7만 원까지 해서」) — 사고판 값(「3만 원짜리를 2만 원에 팔았고 5만 원 썼다」)은 더하지 않는다.
    private func isAddend(_ k: Int) -> Bool { ![p.tag, p.landed].contains { Rx.has(after(k), $0) } && !Rx.has(text[said[k].rest], p.settled) }

    /// 앞 금액을 말한 사람 수로 나눈 값인가(「총 13만 2천 원 6명이라 2만 2천 원」).
    private func isQuotient(_ k: Int) -> Bool {
        guard let all = said[k - 1].amount.value, let one = said[k].amount.value, one > 0, all > one, !isEach(k), !Rx.has(lead(k), p.costLead) else { return false }
        let from = said[k - 1].span.lowerBound, near = text.lead(to: from, from: 0) + text[from..<said[k].amount.range.lowerBound]
        return Rx.all(near, p.heads).contains { r in
            guard let n = Rx.groups(String(near[r]), p.head)?.first else { return false }
            return (NumberWords.shared.native(Rx.strip(n)) ?? Int(n)).map { Double($0) * one == all } ?? false
        }
    }

    // ── 값표

    /// 치른 값이 뒤에 따로 설 수 있는 금액인가 — 값표 · 부르거나 들은 값 · 모두에게 나온 값.
    func isAsked(_ k: Int) -> Bool {
        let after = after(k)
        return isPriced(k) || [p.stated, p.billed, p.among].contains { Rx.has(after, $0) } || isQuote(k) || isSwapped(k) || Rx.has(tail(k), p.split) || isBareTag(k)
    }

    /// 파는 쪽이 부르는 값인 것이 뚜렷한가(「3만 원짜리 · 5만 원 달라길래 · 정가 9만 원」).
    func isPriced(_ k: Int) -> Bool { [p.tag, p.asked, p.heard].contains { Rx.has(after(k), $0) } || Rx.has(lead(k), p.tagLead) }

    /// 쓰고 남은 돈(「통장에 12만 원 남았다 · 5만 원 있어서」)이나 치르지 않은 값(「배달비 3천 원 무료」)인가 — 움직인 돈이 아니다.
    func isBalance(_ k: Int) -> Bool { Rx.has(after(k), p.remains) || Rx.has(after(k), p.freed) }

    /// 물건 앞에 맨몸으로 선 값표인가(「12만 원 코트 7만 원에 샀다」) — 제 물건을 먼저 말한 금액(「점심 8천 원 커피 4천 원에」)은 아니다.
    func isBareTag(_ k: Int) -> Bool {
        guard k + 1 < said.count, said[k].goesOn, said[k].span.lowerBound == said[k].amount.range.lowerBound, Rx.has(after(k + 1), p.paid) else { return false }
        let gap = tail(k)
        return Rx.has(gap, p.thing) && !Rx.has(gap, p.verbal) && words(lead(k)).last.map(isNeutral) ?? true
    }

    /// 들어온 돈이 아닌 제 이름을 가진 금액인가(「저녁 3만 원 · 택시비 3만 원」).
    func isNamed(_ k: Int) -> Bool { words(lead(k)).last.map { !isNeutral($0) && !Rx.has($0 + " ", p.moneyLead) || Rx.has($0 + " ", p.costLead) } ?? false }

    /// `k` 번째 금액의 이름을 다시 말한 글인가(「자전거 5만 원. 내가 자전거를 샀다」).
    func isAbout(_ k: Int, _ s: String) -> Bool { words(lead(k)).last.map(s.contains) ?? false }

    /// 딴 비용의 이름을 앞에 둔 금액인가(「주차비 5천 원」).
    func isCost(_ k: Int) -> Bool { Rx.has(lead(k), p.costLead) }

    /// 바로 뒤에서 다른 값으로 바뀐 금액인가(「12만 원을 10만 원만 받으셨다」) · 그 일부만 움직였나(「2천만 원 빌려준 거 절반 천만 원 돌려받았다」).
    func isSwapped(_ k: Int) -> Bool { said[k].goesOn && [p.swapped, p.portion].contains { Rx.has(tail(k), $0) } }

    /// 값을 맞추어 거래가 섰나(「18만 원 불렀는데 15만 원에 거래」).
    func isStruck(_ k: Int) -> Bool { Rx.has(after(k), p.struck) }

    /// 상대가 부른 값인가(「9만 원 달라는 거 · 30만 원 부르길래」) — 내가 살 값이다.
    func isCalled(_ k: Int) -> Bool { Rx.has(after(k), p.called) }

    /// 깎거나 바뀐 값의 처음인가(「5만 원에서 만 원 깎아」).
    func isFrom(_ k: Int) -> Bool { Rx.has(after(k), p.from) }

    /// 값을 까닭으로 말했나(「17만 원이라 안 갔다」).
    func isStated(_ k: Int) -> Bool { Rx.has(after(k), p.stated) }

    /// 전해 들은 값인가(「30만 원이래 · 4천 원이나 한대」).
    func isTold(_ k: Int) -> Bool { Rx.has(after(k), p.heard) }

    /// 값만 말한 금액인가 — 들은 값(「30만 원이라더라 · 견적 …」)이거나 팔려고 내놓은 값(「30만 원에 판매 중」)이거나 값을 풀이한 말이다(「정가는 50만 원이야」). 내 돈이 움직인 말이 없으면 내 돈이 아니다.
    func isHeard(_ k: Int) -> Bool { isTold(k) || Rx.has(after(k), p.onSale) || Rx.has(lead(k), p.heardLead) || isQuote(k) || Rx.has(lead(k), p.priceLead) && Rx.has(after(k), p.priceIs) }

    /// 받아 본 견적인가(「견적 40만 원 받았는데」) — 돈을 받은 것이 아니다.
    func isQuote(_ k: Int) -> Bool { Rx.has(lead(k), p.quoteLead) || Rx.has(after(k), p.quoteTail) }

    /// 값을 매긴 단위(「한 잔에 5천 원 · 권당 만 원」) — 말하지 않았으면 nil.
    func unit(_ k: Int) -> String? { Rx.groups(lead(k), p.eachLead)?.first { !$0.isEmpty } }

    /// 단위로 센 물건의 이름(「커피 한 잔에 5천 원」의 커피) — 말하지 않았으면 nil.
    func thing(_ k: Int) -> String? { Rx.first(lead(k), p.eachLead).flatMap { words(String(lead(k)[..<$0.range.lowerBound])).last } }

    /// 값을 말한 뒤에 더 산 것이 있나(「세 망 만 원 두 망 더 샀다」).
    func isAddedTo(_ k: Int) -> Bool { Rx.has(lead(k), p.countedLead) && Rx.has(after(k), p.andMore) }

    /// 물건 하나의 값인가(「…짜리 · 3천 원씩 · 개당 만 원」).
    func isEach(_ k: Int) -> Bool { Rx.has(after(k), p.tag) || Rx.has(after(k), p.each) || Rx.has(lead(k), p.eachLead) }

    /// 샀다고 말했어도 깎을 수 있는 값인가 — 물건의 값이다(「3만 원짜리 · 5만 원어치 샀는데 3천 원 깎아 줬다」).
    func isGoods(_ k: Int) -> Bool { isEach(k) || Rx.has(after(k), p.worth) }

    /// 저마다의 값을 곱할 수 — 받은 사람(「셋한테 만 원씩」 · 「민수랑 지현이한테 만 원씩」) · 물건(「세 장 만 원씩」) · 번(「만 원씩 두 번」).
    func times(_ k: Int) -> Int? {
        let after = after(k), lead = lead(k)
        guard Rx.has(after, p.each) || Rx.has(lead, p.eachLead) else { return nil }
        // 「양가 부모님께 30만 원씩」 — 두 집이다
        if Rx.has(lead, p.bothHomes) { return 2 }
        let said = Rx.groups(after, p.handedAfter) ?? Rx.groups(after, p.turns) ?? Rx.groups(lead, p.handed) ?? Rx.groups(lead, p.piecesLead)
        // 「조카들 세뱃돈 2만 원씩 세 명」 — 받은 사람의 수다(「만 원씩 세 명이 냈다」는 낸 사람이다)
        let heads = words(lead).last.map { Rx.has($0, p.giftNoun) } ?? false ? Rx.groups(after, p.headsAfter) : nil
        guard let n = (said ?? heads)?.first(where: { !$0.isEmpty }).flatMap({ NumberWords.shared.native(Rx.strip($0)) ?? Int($0) }) else {
            let row = PeopleReader(lead, words: text.words)
            return row.handed() ?? row.owners().flatMap { $0.isJoined ? nil : $0.n }
        }
        // 「친구 3명에게 만 원씩 세 번 보냈다」 — 사람의 수에 번을 거듭한다
        guard let heads = Rx.groups(lead, p.handed)?.first(where: { !$0.isEmpty }), let turns = Rx.groups(after, p.turns)?.first else { return n }
        return (NumberWords.shared.native(Rx.strip(heads)) ?? Int(heads) ?? 1) * (NumberWords.shared.native(Rx.strip(turns)) ?? Int(turns) ?? 1)
    }

    /// 저마다의 값을 받는 이들인지 함께 준 이가 낀 것인지 갈리나(「엄마랑 아빠 용돈 10만 원씩 드렸다 · 언니랑 엄마 용돈 10만 원씩 드렸다」).
    func isEitherWay(_ k: Int) -> Bool { Rx.has(after(k), p.each) && PeopleReader(lead(k), words: text.words).owners()?.isJoined ?? false }

    /// 저마다의 값을 준 사람의 수(「할머니 할아버지가 5만 원씩 줬다」) — 혼자 줬으면 nil.
    func givers(_ k: Int) -> Int? { Rx.has(after(k), p.each) ? PeopleReader(lead(k), words: text.words).givers() : nil }

    /// 하나의 값을 말하고 바로 뒤에서 같은 단위로 센 수(「양파 한 망 5천 원 두 망 · 1인분 4천 원 3인분 · 1회 만 5천 원 여덟 번」).
    func rounds(_ k: Int) -> Int? { again(k, after(k), p.rounds) }

    /// 값 바로 뒤에 맨몸으로 센 수(「아메리카노 4500원 두 잔 · 1인 만 2천 원 4명」) — 하나의 값인지 모두의 값인지 말하지 않았다. 하나이거나 세지 않았으면 nil.
    func bareCount(_ k: Int) -> Int? {
        guard !isEach(k), text[said[k].amount.range].hasSuffix(text.words.won) else { return nil }
        let heads = Rx.has(lead(k), p.perHead) ? Rx.groups(after(k), p.headCount) : nil
        guard let n = (heads ?? (rounds(k) == nil ? Rx.groups(after(k), p.bareCount) : nil))?.first else { return nil }
        return (NumberWords.shared.native(Rx.strip(n)) ?? Int(n)).flatMap { $0 > 1 ? $0 : nil }
    }

    /// `rest` 가 `k` 번째 금액의 단위를 다시 센 수 — 다른 단위이면 nil.
    private func again(_ k: Int, _ rest: String, _ pattern: String) -> Int? {
        guard let one = Rx.groups(lead(k), p.onceLead)?.first, let g = Rx.groups(rest, pattern), g.count > 1, g[1] == one || Rx.has(one + " " + g[1], p.sameUnit) else { return nil }
        return NumberWords.shared.native(Rx.strip(g[0])) ?? Int(g[0])
    }

    /// 내가 임자인 금액인가(「나는 5만 원 · 택시비 만 원은 내가」).
    func isMe(_ k: Int) -> Bool { Rx.has(lead(k), p.meLead) || Rx.has(after(k), p.meAfter) }

    /// 나를 임자로 세우고 바로 말한 금액인가(「룸메이트가 반 내고 나는 5만 원」).
    func isMeAlone(_ k: Int) -> Bool { Rx.has(lead(k), p.meAlone) || Rx.has(after(k), p.meAfter) }

    /// 나와 견주어 말한 남의 금액인가(「형 3만 원 나 2만 원 냈다 · 언니가 만 원 나는 6천 원 냈다」의 앞 금액) — 제 풀이말이 바로 섰으면(「언니가 3만 원 줬고 나는 …」) 그 말이 가른다.
    func isOthers(_ k: Int) -> Bool {
        k + 1 < said.count && said[k].goesOn && isMeAlone(k + 1) && !Rx.has(tail(k), p.verbal) && words(lead(k)).last.map { PeopleReader.isPerson($0, text.words.people) } ?? false
    }

    // ── 낱말 하나

    /// 물건의 이름이 아닌 말인가 — 때 · 곳 · 값을 이르는 말 · 이은 말 · 사람.
    func isNeutral(_ word: String) -> Bool { Rx.has(word, p.neutral) || PeopleReader.isPerson(word, text.words.people) }

    func words(_ s: String) -> [String] { s.split { !Hangul.isWord($0) }.map(String.init) }
}
