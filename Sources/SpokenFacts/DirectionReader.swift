import Foundation
import SpokenBase

/// 벌여 말한 금액이 함께 받는 풀이말(「택시비 3만 원과 통행료 5천 원을 냈다」) — 뒤에서 앞으로 한 번 훑어, 금액이 많아도 드는 품이 그 수에 비례한다.
final class SharedDeeds {
    struct Shared {
        let deed: Deed
        /// 풀이말이 선 금액의 차례.
        let at: Int
        /// 사이를 모두 「과 · 와」로 이었나 — 쉼표나 맨몸으로 벌인 것이면 false.
        let isJoint: Bool
    }

    private let text: MoneyText
    private let said: [Told]
    private let doers: DoerReader
    private lazy var all = read()

    init(text: MoneyText, said: [Told], doers: DoerReader) { (self.text, self.said, self.doers) = (text, said, doers) }

    /// `k` 번째 금액이 뒤의 금액과 함께 받는 풀이말 — 없으면 nil.
    subscript(_ k: Int) -> Shared? { all[k] }

    private func read() -> [Shared?] {
        var out = [Shared?](repeating: nil, count: said.count)
        for k in said.indices.dropLast().reversed() {
            guard said[k].goesOn, let isJoint = link(text[said[k].rest]) else { continue }
            if let d = doers.deed(in: said[k + 1].about) {
                out[k] = Shared(deed: d, at: k + 1, isJoint: isJoint)
            } else if let next = out[k + 1] {
                out[k] = Shared(deed: next.deed, at: next.at, isJoint: isJoint && next.isJoint)
            }
        }
        return out
    }

    /// 두 금액 사이의 말이 둘을 잇나 — 「과 · 와」면 true, 쉼표나 이름씨 · 사람이면 false, 잇지 않으면 nil.
    private func link(_ between: String) -> Bool? {
        guard between.count <= MoneyText.reach else { return nil }
        if Rx.has(between, text.p.jointly) { return true }
        let isRow = Rx.has(between, text.p.listed) || Rx.has(between, text.p.sideBySide) || PeopleReader.personWord(between.trimmingCharacters(in: .whitespaces), text.words.people) != nil
        return isRow ? false : nil
    }
}

/// 고른 금액이 들어왔나 나갔나, 내 돈인가를 가르는 손 — 다른 일의 금액을 말하는 자리는 보지 않는다.
struct DirectionReader {
    let text: MoneyText
    let said: [Told]
    let roles: RoleReader
    let doers: DoerReader
    private let joined: SharedDeeds
    let disowned = Disowned()
    private var p: FactWords.Patterns { text.p }

    init(text: MoneyText, said: [Told], roles: RoleReader, doers: DoerReader) {
        (self.text, self.said, self.roles, self.doers) = (text, said, roles, doers)
        joined = SharedDeeds(text: text, said: said, doers: doers)
    }

    /// 금액이 없는 글(`deal` 이 nil)은 글 전체에서 본다.
    func read(_ deal: Deal?) -> (direction: SpokenMoney.Direction, isMine: Bool) {
        guard let deal, let k = deal.at ?? deal.parts.first else { return isDisowned(nil) ? answer(.notMine) : answer(doers.verdict(in: 0..<text.c.count)) }
        return answer(isDisowned(said[k].amount.range) ? .notMine : verdict(k, deal))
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
        if deal.isRemainder { return .mine(.outgoing) }
        if let part = roles.mine(k) { return part == .notBought ? .notMine : .mine(.outgoing) }
        // 「내가 2만 원 보태고 나머지는 형이 냈다」
        if deal.isShare, roles.isMe(k), roles.isRestOthers(k) { return .mine(.outgoing) }
        if let v = introduced(k) ?? roles.paidOff(k) { return v }
        // 「통장에 5만 원 있어서 치킨 시켰다」 — 남은 돈은 움직인 돈이 아니다
        if roles.isBalance(k) { return .notMine }
        // 「형이 2만 원 내고 동생이 3만 원 내서 합계 5만 원」 — 남의 돈만 더했다
        if roles.role(k) == .total, k > 0, (deal.parts.first ?? k) < k, (max(0, k - RoleReader.addends)..<k).allSatisfy(isNotMine) { return .notMine }
        // 「한 잔에 5천 원인데 형은 두 잔 샀고 나는 한 잔 냈다」 — 하나의 값이면 내가 그 물건을 세어 치른 일이 뜻을 정한다
        if let unit = roles.unit(k), roles.isStated(k), let v = doers.ownPaying(in: said[k].about, naming: roles.thingName(k), unit: unit) { return v }
        if let v = verdict(in: said[k].about, k) {
            // 「하린이가 먼저 내고 내 몫 2만 원 보내 줬다」 — 제 몫이라고 말한 돈은 내가 냈다
            if v == .mine(.unknown), deal.isShare, roles.isSplit(k) { return .mine(.outgoing) }
            return v == .notMine && doers.isPartly(in: said[k].about) ? .mine(.unknown) : v
        }
        // 합한 값은 바로 앞에서 벌여 말한 금액의 일을 함께 받는다(「삼촌 10만 원 받아서 총 18만 원」)
        let others = deal.parts.filter { $0 > k } + deal.parts.filter { $0 < k } + (k > 0 && roles.role(k) == .total ? [k - 1] : [])
        for j in others { if case .mine(let way) = verdict(in: said[j].about, j) { return .mine(way) } }
        // 「17만 원이라 그냥 안 갔다」 — 값을 까닭으로 말하고 하지 않은 일이다
        if roles.isStated(k), Rx.has(text[said[k].rest], p.balked) { return .notMine }
        let whole = text.sentence(said[k].about.lowerBound)
        // 「룸메이트가 반 내고 나는 5만 원」 — 말하지 않은 내 풀이말은 앞사람의 것과 같다
        if roles.isMeAlone(k), let d = doers.deed(in: whole.lowerBound..<said[k].span.lowerBound) { return .mine(d.act.mine) }
        // 전해 들은 값은 그 앞의 말이 아니라 뒤의 일이 뜻을 정한다(「친구 월급이 500만 원이래」)
        if let v = (roles.isTold(k) ? nil : outside(k, whole)) ?? shared(k) ?? later(k, whole.upperBound) { return v }
        // 상대가 부른 값을 맞춘 것은 내가 산 것이다(「9만 원 달라는 거 8만 원에 합의」)
        let isCalled = deal.parts.contains { $0 < k && roles.isCalled($0) }
        if isCalled, roles.role(k) == .paid || roles.isOutcome(k) { return .mine(.outgoing) }
        // 들은 값은 뒤에서 움직인 돈만 보고(「200만 원이래. 그래서 샀다」), 앞 문장에서는 하지 않은 일을 보지 않는다(「안 샀다. 택시비 3만 원」)
        if roles.isHeard(k), Rx.has(text[said[k].rest], p.accepted) { return .mine(.outgoing) }
        if !roles.isMe(k), ([k] + deal.parts.filter { roles.role($0) != .cut }).contains(where: roles.isHeard) {
            let isSettled = isCalled && !roles.isHeard(k) || roles.role(k) == .paid && roles.isStruck(k)
            return isSettled ? nil : .notMine
        }
        if case .mine(let way) = outside(k, 0..<whole.lowerBound) { return .mine(way) }
        // 나눠 낸 돈은 나간 돈이다(「셋이 만 원씩 · 남편이랑 반반」) — 나눠 받은 돈은 갈린다
        return (deal.isShare || Rx.has(text[whole], p.split)) && !Rx.has(text[whole], p.incomeNoun) ? .mine(.outgoing) : nil
    }

    /// 뒤 문장의 일(「저녁값 3만 원. 형이 냈다」) — 딴 물건을 말한 남의 일이나 하지 않은 일(「택시비 3만 원. 친구가 가방을 샀다」)은 이 금액의 일이 아니다.
    private func later(_ k: Int, _ from: Int) -> Verdict? {
        let area = from..<text.c.count
        guard let d = doers.deed(in: area) else { return outside(k, area) }
        let object = text.lead(to: d.range.lowerBound, from: from)
        let isThing = Rx.has(object, p.ownObject), isSame = isThing && roles.isAbout(k, object)
        // 「택시비 3만 원. 내가 가방을 샀다」 — 제 이름을 가진 금액이면 내가 한 딴 일도 이 금액의 일이 아니다
        guard let v = outside(k, area, isSame: isSame) else { return nil }
        guard v == .notMine || roles.isNamed(k) else { return v }
        // 「택시비 3만 원. 형이 커피값을 냈다」 — 딴 비용을 치른 일이다
        if roles.isCost(k), Rx.has(object, p.otherCost), !roles.isAbout(k, object) { return nil }
        // 「자전거 5만 원. 내가 자전거를 샀다 · 그 자전거를 팔았다」는 같은 일이다
        return !isThing || v != .notMine && isSame ? v : nil
    }

    /// 금액을 여는 말의 일(「내가 낸 건 2만 원 나머지는 주원이가 냈다」) — 갚은 일이 뒤에 서면(「빌린 돈은 5만 원인데 갚았다」) 그 일이 먼저다.
    private func introduced(_ k: Int) -> Verdict? {
        let to = said[k].amount.range.lowerBound, lead = text.lead(to: to, from: k == 0 ? 0 : said[k - 1].amount.range.upperBound)
        guard Rx.has(lead, p.toldLead), let d = doers.deeds.said(in: (to - lead.count)..<to).last else { return nil }
        let v = doers.verdict(in: d.at..<to)
        guard let next = doers.deed(in: said[k].about) else {
            // 「빌려준 돈은 5만 원인데 받았어 · 엄마가 보낸 돈은 5만 원인데 동생이 받았다」
            guard let came = Rx.first(text[said[k].rest], p.cameBack) else { return v }
            if roles.words(String(text[said[k].rest][came.range])).contains(where: { PeopleReader.subjectWord($0, text.words.people) != nil }) { return .notMine }
            return d.act == .lend ? .mine(.incoming) : v
        }
        // 「친구가 보낸 돈은 5만 원인데 수령을 거절했다」 — 받지 않은 돈이다 · 「빌려준 돈은 5만 원인데 받았다」 — 돌아온 돈이다
        if [.repay, .regain].contains(next.act) || next.act == .idle && v == .mine(.incoming) || [.lend, .borrow].contains(d.act) && next.act.moves { return nil }
        // 「엄마가 보낸 돈은 5만 원인데 동생이 받았다」
        return next.act == .take && doers.verdict(in: said[k].about) == .notMine ? .notMine : v
    }

    /// `k` 번째 금액을 말하는 자리의 일 — 견적을 받은 것은 돈을 받은 것이 아니다.
    func verdict(in area: Range<Int>, _ k: Int) -> Verdict? {
        guard let d = doers.deed(in: area) else { return nil }
        if roles.isQuote(k), [.give, .take].contains(d.act) { return afterQuote(d, before: area.upperBound) }
        // 「점심 8천 원 먹고 월급 받았다」 — 제 이름을 가진 들어온 돈은 딴 돈이다
        if d.act == .take, roles.isNamed(k), d.range.lowerBound > said[k].amount.range.upperBound, Rx.has(text[d.range], p.incomeNoun) { return nil }
        // 「카드 할인 5천 원 받고 샀다 · 9만 원 떼이고 들어왔다」 — 할인을 받은 것은 돈을 받은 것이 아니고, 떼인 것은 치른 것이 아니다
        let isCut = d.act == .take || d.act == .pay && Rx.has(text[d.range], p.withheld)
        return doers.verdict(in: isCut && roles.role(k) == .cut ? d.range.upperBound..<area.upperBound : area)
    }

    /// 견적을 받고 이어서 한 일(「견적 40만 원 받고 바로 입금했다 · 받고 안 했다」) — 이어 말하지 않았거나 딴 비용이나 계약금을 치른 일이면(「커피값을 냈다 · 계약금을 냈다」) nil.
    /// 목적어를 들었으면 「받고 ○○을 샀다 · 결제했다」처럼 그것 하나를 바로 말한 때만 견적 값을 치른 것이다 — 딴 말이 끼거나(「다른 데서 · 일부를 카드로」) 다른 일이면(「사진을 보냈다」) 아니다.
    private func afterQuote(_ quote: Deed, before end: Int) -> Verdict? {
        guard quote.act == .take, Rx.has(text.after(quote.range.upperBound), p.andThen), let d = doers.deed(in: quote.range.upperBound..<end) else { return nil }
        let object = text.lead(to: d.range.lowerBound, from: quote.range.upperBound)
        // 「견적 … 받고 다른 데서 샀다」 — 견적 값을 치른 것이 아니다
        let isAnother = Rx.has(object, p.ownObject) && !(Rx.has(text[d.range], p.settles) && Rx.has(object, p.soleObject)) || Rx.has(object, p.otherShop)
        return [.pay, .give, .repay, .buy, .idle].contains(d.act) && !isAnother && ![p.otherCost, p.partPaid].contains { Rx.has(object, $0) } ? doers.verdict(in: quote.range.upperBound..<end) : nil
    }

    /// 남의 돈이거나 움직이지 않은 돈이라고 그 금액의 자리에서 말했나 — 벌여 말한 금액은 함께 받는 풀이말까지 본다(「형은 3만 원, 나는 2만 원 냈다」).
    func isNotMine(_ k: Int) -> Bool {
        if isDisowned(said[k].amount.range) { return true }
        if let part = roles.mine(k) { return part == .notBought }
        // 「회비 3만 원 내는 걸 깜빡해서 연체료 2천 원 냈다」 — 앞의 돈은 아직 내지 않았다
        if doers.isForgotten(in: roles.ground(k)) { return true }
        return (introduced(k) ?? doers.verdict(in: roles.ground(k)) ?? shared(k)) == .notMine
    }

    /// 벌여 말한 금액이 함께 받는 풀이말의 뜻 — 쉼표로 벌인 것 가운데 치르는 돈 이름은 들어온 말을 받지 않는다(「택시비 3만 원, 용돈 5만 원 받았다」).
    private func shared(_ k: Int) -> Verdict? {
        guard let s = joined[k], !(roles.isQuote(k) && [.give, .take].contains(s.deed.act)) else { return nil }
        let from = said[k].amount.range.lowerBound, v = doers.shared(s.deed, from: from, past: said[s.at].amount.range.upperBound)
        return !s.isJoint && v == .mine(.incoming) && Rx.has(text.lead(to: from, from: 0), p.costLead) ? nil : v
    }

    /// `whole` 에서 다른 금액들을 말하는 자리를 뺀 자리에서 먼저 말한 일의 뜻. `isSame` 은 그 자리가 이 금액의 물건을 다시 말했나.
    private func outside(_ k: Int, _ whole: Range<Int>, isSame: Bool = false) -> Verdict? {
        var areas: [Range<Int>] = [], at = whole.lowerBound
        for (j, o) in said.enumerated() where j != k && o.span.lowerBound >= at && o.span.lowerBound < whole.upperBound {
            areas.append(at..<o.span.lowerBound)
            at = o.span.upperBound
        }
        if at < whole.upperBound { areas.append(at..<whole.upperBound) }
        // 「월급 들어왔다. 저녁 3만 원」 — 치르는 돈 이름을 가진 금액은 딴 자리의 들어온 돈이 아니다
        return areas.lazy.filter { !$0.isEmpty }.compactMap { verdict(in: $0, k) }.first { isSame || $0 != .mine(.incoming) || !(whole.contains(said[k].span.lowerBound) ? roles.isCost(k) : roles.isNamed(k)) }
    }
}
