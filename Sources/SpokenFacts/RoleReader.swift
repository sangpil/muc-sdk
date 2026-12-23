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
    /// 다른 값과 견준 차이(「작년보다 5만 원 올라서」) — 돈이 움직인 값이 아니다.
    case versus
    /// 뜻을 따로 말하지 않은 금액.
    case plain
}

/// 금액마다 앞뒤의 말에서 맡은 뜻을 읽는 손.
struct RoleReader {
    /// 함께 한 일이라고 말했는지 거슬러 보는 금액의 수.
    private static let back = 3
    /// 합한 값인지 거슬러 더해 보는 금액의 수.
    private static let addends = 8

    let text: MoneyText
    let said: [Told]
    private var p: FactWords.Patterns { text.p }

    /// `k` 번째 금액 뒤의 글 — 다음 금액 너머까지 · 다음 금액 앞까지.
    func after(_ k: Int) -> String { text.after(said[k].amount.range.upperBound) }
    private func tail(_ k: Int) -> String {
        let rest = said[k].rest
        return text[rest.lowerBound..<min(rest.upperBound, rest.lowerBound + MoneyText.reach)]
    }

    /// `k` 번째 금액 앞의 글 — 앞 금액이나 문장의 처음부터.
    private func lead(_ k: Int) -> String { text.lead(to: said[k].amount.range.lowerBound, from: k == 0 ? 0 : said[k - 1].amount.range.upperBound) }

    func role(_ k: Int) -> Role {
        let after = after(k), lead = lead(k)
        if Rx.has(lead, p.versus), Rx.has(after, p.differs) { return .versus }
        if isCut(k, after, lead) { return .cut }
        // 「1인당 5천 원 추가」 — 몫을 말했으면 얹은 값도 제 몫이다
        if Rx.has(lead, p.shareLead) { return .share }
        if Rx.has(after, p.extra) { return .extra }
        if isShare(k, after, lead) { return .share }
        if Rx.has(lead, p.totalLead) && !Rx.has(after, p.leftover) || isSum(k) || isSetPrice(k) { return .total }
        if Rx.has(after, p.tag) { return .asked }
        if Rx.has(after, p.balance) || Rx.has(lead, p.budgetLead) || k > 0 && Rx.has(after, p.rebate) || isBought(k) { return .aside }
        if Rx.has(after, p.landed) || Rx.has(lead, p.paidLead) || Rx.has(lead, p.arrow) { return .paid }
        if isAsked(k) { return .asked }
        return Rx.has(after, p.paid) ? .paid : .plain
    }

    // ── 몫

    /// 깎은 몫인가 — 「쿠폰으로 3만 원 결제」의 3만 원은 치른 값이고, 「상품권 5만 원 받았다」의 5만 원은 받은 값이다(「할인 5천 원 받았다」는 깎은 몫이다).
    private func isCut(_ k: Int, _ after: String, _ lead: String) -> Bool {
        if Rx.has(after, p.cut), !isDrawn(after, lead) { return !isBeforeCut(k) }
        // 「5만 원에서 5천 원 빠져서 · 월급 200만 원에서 9만 원 떼이고」 — 앞 금액에서 빠진 몫이다
        if k > 0, Rx.has(after, p.dropped) && isFrom(k - 1) || Rx.has(after, p.withheld) && (isFrom(k - 1) || Rx.has(self.lead(k - 1), p.incomeNoun)) { return true }
        // 「3만 4천 원 나온 거 4천 원은 됐다고 하셨다」
        if k > 0, Rx.has(after, p.waived), isAsked(k - 1) { return true }
        guard Rx.has(lead, p.cutLead), ![p.paid, p.tag, p.spent, p.paying].contains(where: { Rx.has(after, $0) }) else { return false }
        return Rx.has(lead, p.saleLead) || !Rx.has(after, p.gifted)
    }

    /// 담아 둔 곳에서 꺼낸 돈인가(「통장에서 10만 원 뺐다 · 서랍에서 3만 원 빼서」) — 값에서 뺀 것(「정가에서 5천 원 빼서」)과 빼 준 것(「카페에서 5백 원 빼 줬다」)은 깎은 몫이다.
    private func isDrawn(_ after: String, _ lead: String) -> Bool { Rx.has(lead, p.drawLead) || Rx.has(lead, p.placeLead) && Rx.has(after, p.pulled) }

    /// 뒤에 선 할인의 이름이 다음 금액의 것인가(「5만 원 적립금 5천 원 빼고」) — 「5천 원 할인 4만 5천 원」의 할인은 앞 금액의 것이다.
    private func isBeforeCut(_ k: Int) -> Bool {
        guard k + 1 < said.count, said[k].goesOn, Rx.has(text[said[k].rest], p.cutNoun), let all = said[k].amount.value, let off = said[k + 1].amount.value else { return false }
        return off < all
    }

    /// 깎아 달라고 말한 몫인가(「2만 원만 깎아 달라니까」).
    func isPlea(_ k: Int) -> Bool { Rx.has(after(k), p.plea) }

    /// 제 몫인가 — 나눈 뒤의 값이거나(「셋이 나누니까 3천 원」), 여럿이 저마다 낸 값이거나(「셋이 2만 원씩」), 함께 치른 일에서 나를 따로 말했다(「셋이 샀는데 나는 4만 원 냈다」).
    /// 받는 이나 물건이 여럿인 값(「엄마랑 아빠한테 10만 원씩 · 만 원씩 두 개」)은 아니다.
    private func isShare(_ k: Int, _ after: String, _ lead: String) -> Bool {
        if k > 0, Rx.has(lead, p.splitLead) || isQuotient(k) { return true }
        if Rx.has(after, p.each) { return isTogether(k) && times(k) == nil && PieceReader(text[said[k].rest], words: text.words).read() == .none }
        return k > 0 && Rx.has(lead, p.meLead) && (Rx.has(after, p.burden) || isTogether(k) || Rx.has(self.lead(k - 1), p.totalLead))
    }

    /// 몫이라고 바로 곁에서 말했나(「15만 원 + 3만 원 다섯이서 나눠서 인당 3만 6천 원 · 아랫집에서 10만 원 보태 줘서 우리는 30만 원 부담」).
    func isSplit(_ k: Int) -> Bool { Rx.has(lead(k), p.split) || Rx.has(after(k), p.burden) }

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
    private func isSum(_ k: Int) -> Bool {
        guard k > 0, let all = said[k].amount.value, let one = said[k - 1].amount.value, one > 0 else { return false }
        if Rx.has(text[said[k - 1].rest], p.eachOnly) { return all > one && (all / one).rounded() * one == all }
        var sum = one
        guard isAddend(k - 1) else { return false }
        for j in stride(from: k - 2, through: max(0, k - Self.addends), by: -1) {
            guard isAddend(j), let v = said[j].amount.value else { return false }
            sum += v
            if sum >= all { return sum == all }
        }
        return false
    }

    /// 여럿을 묶은 값인가(「한 장 만 원 세 장 2만 5천 원」) — 하나의 값을 앞에서 말했다.
    private func isSetPrice(_ k: Int) -> Bool { k > 0 && said[k - 1].goesOn && Rx.has(lead(k), p.setLead) && Rx.has(lead(k - 1), p.eachLead) }

    /// 되판 값 앞에서 말한 산 값인가(「30만 원 주고 산 자전거 20만 원에 팔았다」).
    private func isBought(_ k: Int) -> Bool { k + 1 < said.count && said[k].goesOn && Rx.has(after(k), p.bought) && Rx.has(self.after(k + 1), p.sold) }

    /// 벌여 놓기만 한 금액인가(「축의금 10만 원에 화환 7만 원까지 해서」) — 사고판 값(「3만 원짜리를 2만 원에 팔았고 5만 원 썼다」)은 더하지 않는다.
    private func isAddend(_ k: Int) -> Bool { ![p.tag, p.landed].contains { Rx.has(after(k), $0) } && !Rx.has(text[said[k].rest], p.settled) }

    /// 앞 금액을 말한 사람 수로 나눈 값인가(「총 13만 2천 원 6명이라 2만 2천 원」).
    private func isQuotient(_ k: Int) -> Bool {
        guard let all = said[k - 1].amount.value, let one = said[k].amount.value, one > 0, all > one, !isEach(k) else { return false }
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
    private func isPriced(_ k: Int) -> Bool { [p.tag, p.asked, p.heard].contains { Rx.has(after(k), $0) } || Rx.has(lead(k), p.tagLead) }

    /// 물건 앞에 맨몸으로 선 값표인가(「12만 원 코트 7만 원에 샀다」) — 제 물건을 먼저 말한 금액(「점심 8천 원 커피 4천 원에」)은 아니다.
    private func isBareTag(_ k: Int) -> Bool {
        guard k + 1 < said.count, said[k].goesOn, said[k].span.lowerBound == said[k].amount.range.lowerBound, Rx.has(after(k + 1), p.paid) else { return false }
        let gap = tail(k)
        return Rx.has(gap, p.thing) && !Rx.has(gap, p.verbal) && words(lead(k)).last.map(isNeutral) ?? true
    }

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

    /// 들은 값인가(「30만 원이라더라 · 견적 …」) — 내 돈이 움직인 말이 없으면 내 돈이 아니다.
    func isHeard(_ k: Int) -> Bool { isTold(k) || Rx.has(lead(k), p.heardLead) || isQuote(k) }

    /// 받아 본 견적인가(「견적 40만 원 받았는데」) — 돈을 받은 것이 아니다.
    func isQuote(_ k: Int) -> Bool { Rx.has(lead(k), p.quoteLead) || Rx.has(after(k), p.quoteTail) }

    /// 값을 매긴 단위(「한 잔에 5천 원 · 권당 만 원」) — 말하지 않았으면 nil.
    func unit(_ k: Int) -> String? { Rx.groups(lead(k), p.eachLead)?.first { !$0.isEmpty } }

    /// 물건 하나의 값인가(「…짜리 · 3천 원씩 · 개당 만 원」).
    func isEach(_ k: Int) -> Bool { Rx.has(after(k), p.tag) || Rx.has(after(k), p.each) || Rx.has(lead(k), p.eachLead) }

    /// 샀다고 말했어도 깎을 수 있는 값인가 — 물건의 값이다(「3만 원짜리 · 5만 원어치 샀는데 3천 원 깎아 줬다」).
    func isGoods(_ k: Int) -> Bool { isEach(k) || Rx.has(after(k), p.worth) }

    /// 저마다의 값을 곱할 수 — 받은 사람(「셋한테 만 원씩」 · 「민수랑 지현이한테 만 원씩」) · 물건(「세 장 만 원씩」) · 번(「만 원씩 두 번」).
    func times(_ k: Int) -> Int? {
        let after = after(k), lead = lead(k)
        guard Rx.has(after, p.each) || Rx.has(lead, p.eachLead) else { return nil }
        let said = Rx.groups(after, p.handedAfter) ?? Rx.groups(after, p.turns) ?? Rx.groups(lead, p.handed) ?? Rx.groups(lead, p.piecesLead)
        if let n = said?.first(where: { !$0.isEmpty }) { return NumberWords.shared.native(Rx.strip(n)) ?? Int(n) }
        return PeopleReader(lead, words: text.words).handed()
    }

    /// 내가 임자인 금액인가(「나는 5만 원 · 택시비 만 원은 내가」).
    func isMe(_ k: Int) -> Bool { Rx.has(lead(k), p.meLead) || Rx.has(after(k), p.meAfter) }

    /// 나를 임자로 세우고 바로 말한 금액인가(「룸메이트가 반 내고 나는 5만 원」).
    func isMeAlone(_ k: Int) -> Bool { Rx.has(lead(k), p.meAlone) || Rx.has(after(k), p.meAfter) }

    // ── 두 금액 사이

    /// `k` 번째 금액이 바로 앞 금액과 둘 가운데 하나인가(「3만 원인가 4만 원인가」 · 「3만 원 아니면 4만 원」).
    func isEither(_ k: Int) -> Bool {
        let gap = between(k)
        if Rx.has(gap, p.either) { return true }
        if gap.allSatisfy(\.isWhitespace), Rx.has(after(k), p.around) { return true }
        return Rx.has(after(k - 1), p.doubt) && Rx.has(after(k), p.doubt)
    }

    /// 바로 앞 금액을 고쳐 말한 금액인가(「3만 원 아니 4만 원」 · 「3만 원이 아니라 4만 원」).
    func isCorrected(_ k: Int) -> Bool { Rx.has(between(k), p.corrected) }

    private func between(_ k: Int) -> String { text[said[k - 1].amount.range.upperBound..<said[k].amount.range.lowerBound] }

    /// 앞 금액을 셈한 끝의 값인가(「과태료 4만 원 미리 내서 3만 2천 원 · 6만 원에 3만 원 추가해서 9만 원」) — 딴 물건을 말하지 않고 까닭만 이었다.
    func isOutcome(_ k: Int) -> Bool {
        guard k > 0, said[k - 1].goesOn, said[k].span.lowerBound == said[k].amount.range.lowerBound, Rx.has(text[said[k - 1].rest], p.outcome) else { return false }
        guard let before = said[k - 1].amount.value, let now = said[k].amount.value else { return false }
        // 「5만 원 할인 5천 원 해서 4만 5천 원」 — 깎은 몫 뒤의 값은 그 앞의 값보다 작다
        if role(k - 1) == .cut { return k > 1 && said[k - 2].amount.value.map { now < $0 } ?? false }
        return role(k - 1) == .extra ? now > before : now < before
    }

    /// 앞 금액을 줄인 값인가 — 빼거나 깎았다고 말했거나(「보조금 빼고 71만 원」) 더 적은 값이다(「2만 8천 원 떨이라고 2만 원에」).
    func isReduced(_ k: Int) -> Bool {
        if Rx.has(lead(k), p.paidLead) { return true }
        guard let before = said[k - 1].amount.value, let now = said[k].amount.value else { return false }
        return now < before
    }

    /// 끝을 알 수 없는 금액인가(「10만 원 넘게」 · 「3만 원 안 되게」 · 「얼만지 모르겠다」).
    func isLoose(_ k: Int) -> Bool {
        if Rx.has(after(k), p.bound) || Rx.has(tail(k), p.unsure) || Rx.has(lead(k), p.atLeast) { return true }
        // 「얼마 받았더라 5만 원인가 · 3만 원이었나 기억이 안 난다」
        return Rx.has(after(k), p.doubt) && (Rx.has(lead(k), p.wondered) || Rx.has(after(k), p.forgot))
    }

    /// 함께 치를 다른 물건의 값표인가(「3만 원짜리 책과 5만 원짜리 가방을」).
    func isJoint(_ k: Int) -> Bool {
        let gap = text[said[k - 1].rest.lowerBound..<said[k].span.lowerBound]
        return Rx.has(after(k), p.tag) && (Rx.has(gap, p.jointly) || Rx.has(gap, p.listed))
    }

    /// 앞 금액과 다른 일의 금액인가 — 사이에서 앞일이 끝났거나(「샀고」) 다른 물건 · 다른 값을 말했다(「… 주차비 5천 원」).
    func isApart(_ k: Int) -> Bool {
        guard said[k - 1].goesOn else { return true }
        let own = text[said[k].span.lowerBound..<said[k].amount.range.lowerBound]
        var gap = text[said[k - 1].rest.lowerBound..<said[k].span.lowerBound]
        if isSwapped(k - 1) || isBareTag(k - 1) || Rx.has(lead(k), p.arrow) { return false }
        // 「택배비 포함 4만 원인데 택배비 3천 원 빼 줬다 · 카드 할인 5백 원」 — 앞에서 말한 것이나 할인의 이름은 딴 물건이 아니다
        if [.cut, .extra].contains(role(k)) { return Rx.has(gap, p.settled) }
        if !own.isEmpty, Rx.has(own, p.ownNoun) { return true }
        let settling = Rx.first(gap, p.paidLead)
        if let settling { gap = String(gap[..<settling.range.lowerBound]) }
        if isSettled(gap, k) || isBeside(gap) { return true }
        guard settling == nil, !Rx.has(gap, p.ofThing), let last = words(gap).last, !isNeutral(last) else { return false }
        // 「원래 9만 9천 원인데 블프라 5만 9천 원에 샀다」 — 부르는 값 뒤에 치른 값이 서면 사이의 말은 딴 물건이 아니다(「케이크는 3만 원에」는 딴 물건이다)
        return !isPriced(k - 1) || !Rx.has(after(k), p.paid) || Rx.has(last, p.topic)
    }

    /// 깎거나 얹은 몫이 어느 값의 것인지 갈리나 — 딴 물건의 이름이 앞에 섰다(「커피 4천 원 빵 2천 원 할인」). 「택배비 포함 4만 원인데 택배비 3천 원 빼 줬다 · 첫구매 쿠폰 5천 원」은 앞 금액의 몫이다.
    func isBlurred(_ k: Int) -> Bool {
        let gap = text[said[k - 1].rest.lowerBound..<said[k].amount.range.lowerBound]
        guard let last = words(gap).last, !isNeutral(last), !Rx.has(last, p.cutName), !Rx.has(gap, p.cutLead), !Rx.has(gap, p.ofThing) else { return false }
        if lead(k - 1).contains(last) || Rx.has(after(k), p.attached) { return false }
        // 「5만 원인데 배송비 3천 원 추가 · 수리비 10만 원 나왔는데 부품값 2만 원은 빼 주심」 — 한 값에 딸린 비용이다
        return !Rx.has(gap, p.costLead) || role(k) == .cut && !isAsked(k - 1)
    }

    /// 앞 금액의 일이 사이에서 끝났나 — 물건의 값과 견적은 바로 뒤에 치른 값이 이어질 수 있다(「2만 4천 원어치 사고 2만 천 원 냈다」).
    private func isSettled(_ gap: String, _ k: Int) -> Bool {
        // 「로또 5천 원어치 사서 5만 원 당첨」
        if Rx.has(gap, p.resolved), Rx.has(after(k), p.won) { return true }
        if Rx.has(gap, p.settled) { return !isQuote(k - 1) && !(isGoods(k - 1) && Rx.has(after(k), p.paying) && words(gap).last.map(isNeutral) ?? true) }
        return Rx.has(gap, p.used) && !Rx.has(after(k), p.resold)
    }

    /// 다른 물건과 함께 말했나(「3천 원짜리 4개랑 우유 2천5백 원」) — 사람과 함께 한 것은 아니다.
    private func isBeside(_ gap: String) -> Bool { words(gap).contains { Rx.has($0, p.besides) && !PeopleReader.isPerson($0, text.words.people) } }

    /// 물건의 이름이 아닌 말인가 — 때 · 곳 · 값을 이르는 말 · 이은 말 · 사람.
    private func isNeutral(_ word: String) -> Bool { Rx.has(word, p.neutral) || PeopleReader.isPerson(word, text.words.people) }

    private func words(_ s: String) -> [String] { s.split { !Hangul.isWord($0) }.map(String.init) }

    /// `k` 번째 금액의 일을 말하는 자리 — 다음 금액을 여는 말은 다음 금액의 것이다(「20만 원 가운데 내가 낸 건 4만 원」의 「낸 건」 · 「4만 원인데 셋이 나눠 내서 만 원」의 「나눠 내서」).
    func ground(_ k: Int) -> Range<Int> {
        let about = said[k].about
        guard said[k].goesOn else { return about }
        let gap = text[said[k].rest]
        guard let next = Rx.first(gap, p.paidLead) ?? Rx.first(gap, p.splitLead) else { return about }
        return about.lowerBound..<(about.upperBound - gap[next.range.lowerBound...].count)
    }
}
