import Foundation
import SpokenBase

/// 고른 금액이 들어왔나 나갔나, 내 돈인가를 가르는 손 — 다른 일의 금액을 말하는 자리는 보지 않는다.
struct DirectionReader {
    let text: MoneyText
    let said: [Told]
    let roles: RoleReader
    let doers: DoerReader
    private var p: FactWords.Patterns { text.p }

    /// 금액이 없는 글(`deal` 이 nil)은 글 전체에서 본다.
    func read(_ deal: Deal?) -> (direction: SpokenMoney.Direction, isMine: Bool) {
        guard let deal, let k = deal.at ?? deal.parts.first else { return answer(doers.verdict(in: 0..<text.c.count)) }
        return answer(verdict(k, deal))
    }

    private func answer(_ v: Verdict?) -> (direction: SpokenMoney.Direction, isMine: Bool) {
        switch v {
        case .mine(let way): (way, true)
        case .notMine: (.unknown, false)
        case nil: (.unknown, true)
        }
    }

    /// 그 금액을 말하는 자리의 말이 먼저이고, 없으면 같은 거래의 다른 금액 → 그 문장의 나머지 → 벌여 말한 다음 금액의 풀이말 → 다음 문장 → 앞 문장이다.
    private func verdict(_ k: Int, _ deal: Deal) -> Verdict? {
        if let v = introduced(k) { return v }
        if let v = verdict(in: said[k].about, k) { return v == .notMine && doers.isPartly(in: said[k].about) ? .mine(.unknown) : v }
        let others = deal.parts.filter { $0 > k } + deal.parts.filter { $0 < k }
        for j in others { if case .mine(let way) = verdict(in: said[j].about, j) { return .mine(way) } }
        // 「17만 원이라 그냥 안 갔다」 — 값을 까닭으로 말하고 하지 않은 일이다
        if roles.isStated(k), Rx.has(text[said[k].rest], p.balked) { return .notMine }
        let whole = text.sentence(said[k].about.lowerBound)
        // 「룸메이트가 반 내고 나는 5만 원」 — 말하지 않은 내 풀이말은 앞사람의 것과 같다
        if roles.isMeAlone(k), let d = doers.deed(in: whole.lowerBound..<said[k].span.lowerBound) { return .mine(d.act.mine) }
        // 전해 들은 값은 그 앞의 말이 아니라 뒤의 일이 뜻을 정한다(「친구 월급이 500만 원이래」)
        if let v = (roles.isTold(k) ? nil : outside(k, whole)) ?? shared(k) ?? outside(k, whole.upperBound..<text.c.count) { return v }
        // 상대가 부른 값을 맞춘 것은 내가 산 것이다(「9만 원 달라는 거 8만 원에 합의」)
        let isCalled = deal.parts.contains { $0 < k && roles.isCalled($0) }
        if isCalled, roles.role(k) == .paid || roles.isOutcome(k) { return .mine(.outgoing) }
        // 들은 값은 뒤에서 움직인 돈만 보고(「200만 원이래. 그래서 샀다」), 앞 문장에서는 하지 않은 일을 보지 않는다(「안 샀다. 택시비 3만 원」)
        if !roles.isMe(k), ([k] + deal.parts).contains(where: roles.isHeard) { return isCalled && !roles.isHeard(k) || roles.role(k) == .paid && roles.isStruck(k) ? nil : .notMine }
        if case .mine(let way) = outside(k, 0..<whole.lowerBound) { return .mine(way) }
        // 나눠 낸 돈은 나간 돈이다(「셋이 만 원씩 · 남편이랑 반반」) — 나눠 받은 돈은 갈린다
        return (deal.isShare || Rx.has(text[whole], p.split)) && !Rx.has(text[whole], p.incomeNoun) ? .mine(.outgoing) : nil
    }

    /// 금액을 여는 말의 일(「내가 낸 건 2만 원 나머지는 주원이가 냈다」) — 갚은 일이 뒤에 서면(「빌린 돈은 5만 원인데 갚았다」) 그 일이 먼저다.
    private func introduced(_ k: Int) -> Verdict? {
        let to = said[k].amount.range.lowerBound, lead = text.lead(to: to, from: k == 0 ? 0 : said[k - 1].amount.range.upperBound)
        guard Rx.has(lead, p.toldLead), let d = doers.deeds.said(in: (to - lead.count)..<to).last else { return nil }
        if let next = doers.deed(in: said[k].about), [.repay, .regain].contains(next.act) { return nil }
        return doers.verdict(in: d.at..<to)
    }

    /// `k` 번째 금액을 말하는 자리의 일 — 견적을 받은 것은 돈을 받은 것이 아니다.
    func verdict(in area: Range<Int>, _ k: Int) -> Verdict? {
        guard let d = doers.deed(in: area) else { return nil }
        if roles.isQuote(k), [.give, .take].contains(d.act) { return nil }
        // 「카드 할인 5천 원 받고 샀다」 — 할인을 받은 것은 돈을 받은 것이 아니다
        return doers.verdict(in: d.act == .take && roles.role(k) == .cut ? d.range.upperBound..<area.upperBound : area)
    }

    /// 남의 돈이거나 움직이지 않은 돈이라고 그 금액의 자리에서 말했나 — 벌여 말한 금액은 함께 받는 풀이말까지 본다(「형은 3만 원, 나는 2만 원 냈다」).
    func isNotMine(_ k: Int) -> Bool { (doers.verdict(in: roles.ground(k)) ?? shared(k)) == .notMine }

    /// 벌여 말한 금액이 함께 받는 풀이말의 뜻(「택시비 3만 원과 통행료 5천 원을 냈다」) — 쉼표로 벌인 것 가운데 치르는 돈 이름은 들어온 말을 받지 않는다(「택시비 3만 원, 용돈 5만 원 받았다」).
    private func shared(_ k: Int) -> Verdict? {
        var j = k, isJoint = true
        while said[j].goesOn {
            let between = text[said[j].rest]
            if !Rx.has(between, p.jointly) {
                guard Rx.has(between, p.listed) || Rx.has(between, p.sideBySide) || PeopleReader.person(between.trimmingCharacters(in: .whitespaces), text.words.people) != nil else { return nil }
                isJoint = false
            }
            j += 1
            guard let d = doers.deed(in: said[j].about) else { continue }
            let from = said[k].amount.range.lowerBound, v = doers.shared(d, from: from)
            return !isJoint && v == .mine(.incoming) && Rx.has(text.lead(to: from, from: 0), p.costLead) ? nil : v
        }
        return nil
    }

    /// `whole` 에서 다른 금액들을 말하는 자리를 뺀 자리에서 먼저 말한 일의 뜻.
    private func outside(_ k: Int, _ whole: Range<Int>) -> Verdict? {
        var areas: [Range<Int>] = [], at = whole.lowerBound
        for (j, o) in said.enumerated() where j != k && o.span.lowerBound >= at && o.span.lowerBound < whole.upperBound {
            areas.append(at..<o.span.lowerBound)
            at = o.span.upperBound
        }
        if at < whole.upperBound { areas.append(at..<whole.upperBound) }
        return areas.lazy.filter { !$0.isEmpty }.compactMap { verdict(in: $0, k) }.first
    }
}
