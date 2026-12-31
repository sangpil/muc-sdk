import Foundation
import SpokenBase

/// 글이 말한 거래 하나 — 답이 되는 금액과 그 셈.
struct Deal {
    /// 답이 되는 금액의 차례 — 깎은 몫만 말했으면 nil.
    var at: Int?
    /// 개수를 곱하고 깎은 몫을 말한 차례대로 뺀 값 — 하나로 읽히지 않으면 nil.
    var value: Double?
    /// 이 거래를 함께 말한 금액들.
    var parts: [Int] = []
    /// 치른 값이 아직 서지 않았다 — 뒤의 금액이 치른 값일 수 있다.
    var isOpen = false
    /// 다른 일의 금액이 섰다 — 뒤에서는 합한 값만 본다.
    var isOver = false
    /// 남이 같은 일의 값을 나눠 냈다(「모두 6만 원인데 형이 4만 원 내고 …」).
    var hasOthers = false
    /// 제 몫이 섰다 — 뒤에서는 내가 실제로 치르거나 받았다고 말한 값만 본다.
    var isShare = false
    /// 남이 낸 몫만 말하고 나머지를 내가 냈다(「친구가 2만 원 내고 나머지는 내가 냈다」) — 내 돈의 금액은 말하지 않았다.
    var isRemainder = false
}

/// 금액마다 한 번만 묻는 답.
private final class Asked {
    var verdict: [Int: Verdict?] = [:], notMine: [Int: Bool] = [:]
}

/// 문장에서 돈을 읽는 손 — 금액마다 맡은 뜻을 정한 뒤, 처음 말한 일에서 내가 치르거나 받은 값을 고른다.
struct MoneyReader {
    private let text: MoneyText
    private let said: [Told]
    private let roles: RoleReader
    private let doers: DoerReader
    private let ways: DirectionReader
    private let asked = Asked()
    /// 금액마다 그 앞에서 문장이 마지막으로 끝난 금액의 차례 — 끝난 적이 없으면 nil.
    private let stops: [Int?]
    private var p: FactWords.Patterns { text.p }

    init(_ sentence: String, words: FactWords = .shared) {
        text = MoneyText(sentence, words: words)
        let deeds = Deeds(text)
        said = Told.read(text, AmountScanner(text, deeds: deeds).amounts())
        var last: Int?
        stops = said.indices.map { [said] k in
            if k > 0, !said[k - 1].goesOn { last = k - 1 }
            return last
        }
        roles = RoleReader(text: text, said: said)
        doers = DoerReader(text: text, deeds: deeds)
        ways = DirectionReader(text: text, said: said, roles: roles, doers: doers)
    }

    /// 이 글의 금액 — 깎은 몫을 빼고 개수를 곱한 값이다. 하나로 읽히지 않으면 nil.
    func amount() -> Int? {
        guard let deal = deal(), let k = deal.at, var v = deal.value, !roles.isLoose(k), !roles.lacksMaterial(k), !doers.isOnlyLateFee(in: said[k].about) else { return nil }
        // 「6만 원 나와서 반씩 냈다」 — 남의 돈은 말한 값 그대로다
        v = v.rounded()
        if !deal.isShare, ways.read(deal).isMine, let share = roles.split(k) {
            // 나누어 떨어지지 않으면 누가 더 냈는지 갈린다
            guard case .among(let n) = share, v.truncatingRemainder(dividingBy: Double(n)) == 0 else { return nil }
            v /= Double(n)
        }
        return v > 0 && v < NumeralStack.limit ? Int(v) : nil
    }

    /// 돈이 움직인 쪽과 그 돈이 내 돈인지.
    func movement() -> (direction: SpokenMoney.Direction, isMine: Bool) { ways.read(deal()) }

    /// 때마다 치르는 값을 모두 합한 금액인가 — 한 번에 치르는 값이 아니라 되풀이를 붙이지 않는다.
    func isOverPeriods() -> Bool { deal()?.at.map(roles.isOverPeriods) ?? false }

    // ── 거래 고르기

    /// 처음 말한 금액에서 시작해, 같은 일을 이어 말하는 동안 뒤의 금액이 맡은 뜻으로 고친다.
    private func deal() -> Deal? {
        guard !said.isEmpty else { return nil }
        var d = Deal()
        for k in said.indices {
            if k > 0, d.at == k - 1, !d.isOver, roles.isEither(k) {
                // 「정가 9만 원 또는 10만 원인데 8만 원 결제했다」 — 뒤에 치른 값이 서면 그 값이다
                (d.at, d.value, d.isOpen) = (k, nil, true)
                d.parts.append(k)
                continue
            }
            if d.isShare, let at = d.at, !isRevised(at, by: k) { break }
            if k == 1, said.count == 2, roles.isSummed(k), let one = d.value, let other = priced(k) {
                // 「합쳐서 10% 할인받아 결제했어」는 합한 값에서 깎고, 「합쳐서 사고 10% 할인받았어」는 그 값에 든 할인인지 갈린다
                d.value = roles.off(k) == 0 ? one + other : kept(k).flatMap { $0 < 1 ? (one + other) * $0 : nil }
                d.parts.append(k)
                continue
            }
            if roles.isMyPaid(k), !isClosed(d, before: k), !isNextDeal(k, after: d) { take(k, .share, &d) } else { step(k, &d) }
            // 「택시비 10만 원 나왔다. 친구가 저녁값 3만 원 내고 나머지는 내가 냈다」 — 새 문장에서 제 이름을 단 값의 나머지다
            if roles.isRemainder(k), k == 0 || said[k - 1].goesOn || !roles.isCost(k), isNotMine(k) || verdict(k) == .mine(.unknown) {
                (d.value, d.isRemainder) = (left(k), true)
                break
            }
        }
        return d
    }

    /// 부른 값에서 남이 낸 돈을 뺀 제 몫(「12만 원인데 언니가 8만 원 내고 나머지는 내가 냈다」) — 부른 값을 말하지 않았거나 남의 몫이 갈리면 nil.
    private func left(_ k: Int) -> Double? {
        guard let at = (0..<k).last(where: { !isNotMine($0) && !roles.isByOther($0) }), isNotMine(k), roles.isStated(at) || roles.isAsked(at), !isMine(at), let all = priced(at) else { return nil }
        let others = (at + 1)...k
        guard others.allSatisfy({ !roles.isEach($0) && roles.role($0) != .cut }) else { return nil }
        let rest = others.reduce(all) { $0 - (said[$1].amount.value ?? all) }
        return rest > 0 ? rest : nil
    }

    /// 앞 문장에서 내가 치르거나 받은 값이 이미 섰나(「커피값 5천 원 냈어. 저녁에 내가 낸 건 3만 원이야」) — 새 문장의 금액은 딴 일이다.
    private func isClosed(_ d: Deal, before k: Int) -> Bool {
        guard let at = d.at, !d.isOpen, isMine(at) else { return false }
        return stops[k].map { $0 >= at } ?? false
    }

    /// 이미 치른 내 일 뒤에 딴 일로 말한 내 돈인가(「점심값 3만 원 냈고 저녁에 내가 낸 건 5만 원이야」) — 딴 때나 곳을 댔거나, 「…고」로 끝맺은 앞의 값보다 크다. 그렇지 않으면 앞에서 말한 값의 제 몫이다(「회식비 10만 원 냈고 그중에 내가 낸 건 4만 원이야」).
    private func isNextDeal(_ k: Int, after d: Deal) -> Bool {
        guard let at = d.at, !d.isOpen, isMine(at) else { return false }
        // 「회식비 10만 원 결제했고 회식에서 내가 낸 건」 — 앞에서 댄 때나 곳을 되짚었으면 같은 일이다
        if let place = Rx.groups(roles.lead(k), p.mineElsewhere)?.first(where: { !$0.isEmpty }) { return !roles.lead(at).contains(place) }
        guard let all = d.value, let own = said[k].amount.value else { return false }
        return own > all && doers.isPassed(in: said[at].about)
    }

    private func step(_ k: Int, _ d: inout Deal) {
        let role = roles.role(k)
        if role == .unmoved { return d.parts.append(k) }
        if d.isShare, let at = d.at { return role == .cut ? adjust(k, at, role, &d) : take(k, role, &d) }
        if role == .total, let at = d.at, isOwnSum(k, after: at) { return (d.value, d.isOver) = (nil, true) }
        if role == .total, let at = d.at, !isTotal(k, of: at) { return d.parts.append(k) }
        if role == .total || role == .share && (!d.isOver || said[k - 1].goesOn && roles.isSplit(k)) { return take(k, role, &d) }
        guard !d.isOver else { return }
        guard let at = d.at else { return role == .cut ? d.parts.append(k) : take(k, role, &d) }
        // 「리터당 1,700원에 5만 원어치 넣었어」 — 낱값이 아니라 그만큼의 값을 치렀다
        if at == k - 1, roles.isRate(at), Rx.has(roles.after(k), p.worth), text.sentence(said[at].about.lowerBound) == text.sentence(said[k].about.lowerBound) { return take(k, role, &d) }
        // 「리터당 1,700원 주유 3만 원」 — 낱값에 곱할 수가 없으면 뒤에 말한 값이 치른 값이다
        if at == k - 1, said[at].goesOn, role != .cut, roles.measured(at) == .unclear, !roles.isAnotherCost(k) { return take(k, role, &d) }
        if roles.isCorrected(k) { return take(k, role, &d) }
        // 「2만 5천 원 30% 할인이라 만 7천5백 원에 먹었다」 — 셈한 값을 다시 말한 것이다
        if let now = said[k].amount.value, now != said[at].amount.value, now == d.value?.rounded(), roles.isSame(k) { return d.parts.append(k) }
        // 「2만 5천 원인데 1+1이라 두 개 2만 5천 원에 샀다」 — 부른 값 그대로 치렀다
        if d.isOpen, role == .paid, said[k].amount.value == said[at].amount.value { return take(k, role, &d) }
        if isNotMine(at), !(role == .cut && roles.isPriced(at)) { return takeMine(k, role, &d) }
        if role == .aside { return d.parts.append(k) }
        if let part = part(k, at, role, d) { return part == .mine ? take(k, .share, &d) : (d.hasOthers = true) }
        // 「월세 50만 원인데 룸메가 20만 원 더 냈다 · 20만 원인데 내가 5만 원 보태서 냈다」 — 내 몫이 얼마인지는 말하지 않았다
        if role == .extra, isNotMine(k) || roles.isByOther(k) || d.isOpen && roles.isMe(k) { return (d.value, d.isOpen) = (nil, false) }
        if role == .cut || role == .extra { return adjust(k, at, role, &d) }
        // 「밥값 6만 원 내가 2만 원 형이 4만 원 냈다」 — 부른 값을 나눈 몫들이다
        if roles.isDivided(k, at) { return take(k, .share, &d) }
        // 예산과 남은 돈은 뒤에 말한 금액에 자리를 내준다(「통장에 12만 원 남았는데 월세 50만 원 냈다」)
        if roles.role(at) == .aside || d.isOpen && roles.isMe(k) || isOutcome(k, at, d) { return take(k, role, &d) }
        // 「거스름돈 3천 원 받았으니까 7천 원 쓴 거다」
        if roles.saysChange(at), verdict(k) == .mine(.outgoing) { return take(k, role, &d) }
        // 「40만 원대인데 36만 원에 샀다 · 보청기 180만 원 보조금 빼고 71만 원」
        if role == .paid, !roles.isApart(k), said[at].amount.value == nil || !isMine(at) && roles.isReduced(k) { return take(k, role, &d) }
        if roles.isJoint(k), d.isOpen { return d.parts.append(k) }
        // 「5만 원에서 4만 원 냈다」 — 두 금액의 사이가 아니라 줄여 치른 값이다
        if d.isOpen, !roles.isApart(k), role != .plain || !roles.isFrom(k - 1) || roles.isReduced(k) && isMine(k) { return take(k, role, &d) }
        // 「감귤 2만 2천 원인데 못난이는 만 2천 원이라 못난이로 주문했다」 — 어느 값을 치렀는지 갈린다(「입장료 만 원인데 주차비 5천 원 냈다」는 딴 비용이다)
        if d.isOpen, roles.isStated(at), !isMine(at), role == .paid || isMine(k), !roles.isCost(k) { d.value = nil }
        d.isOver = true
    }

    /// 앞에서 말한 내 금액까지 센 합인지 갈리나(「택시비 3만 원 냈다. 식비와 통행료를 합쳐 총 5만 원 냈다」) — 쓴 돈은 받은 돈의 합에 들지 않는다(「커피 4천 원 마셨어. 정산을 해서 총 5만 원 받았어」).
    private func isOwnSum(_ k: Int, after at: Int) -> Bool {
        guard !isNotMine(at), !roles.isBalance(at), roles.isOwnSum(k) else { return false }
        return verdict(k) != .mine(.incoming) || verdict(at) == .mine(.incoming)
    }

    private enum Part { case mine, others }

    /// 앞 값을 남과 나눠 낸 몫이면 누구의 것인가 — 나눠 낸 값이 아니면 nil.
    private func part(_ k: Int, _ at: Int, _ role: Role, _ d: Deal) -> Part? {
        // 「총 6만 원 들었는데 형이 4만 원 내고 내가 2만 원」 — 남이 나눠 낸 뒤의 내 금액은 제 몫이다
        if d.hasOthers, roles.isMe(k) { return .mine }
        // 「택시비 만 원 나왔는데 지수가 4천 원 보내 줘서 난 6천 원 썼다」 — 보태 준 돈도 남의 몫이다
        let isAid = roles.isAsked(at) && roles.isByOther(k) && k + 1 < said.count && roles.isMe(k + 1)
        if d.isOpen ? roles.isOthers(k) || isAid : !roles.isApart(k) && isNotMine(k) { return .others }
        guard role == .extra, roles.isMe(k) else { return nil }
        // 「11만 원 나와서 내가 5만 원 보태고 나머지는 선배가 · 6만 원 나왔는데 나는 2만 원 보탰다」 — 보탠 돈이 제 몫이다
        return roles.isRestOthers(k) || Rx.has(roles.after(k), p.chippedIn) && !isClosed(d, before: k) ? .mine : nil
    }

    /// 앞의 돈이 내 돈이 아니면 내 돈을 말한 금액이 답이다(「친구가 3만 원 내고 내가 2만 원 냈다」).
    private func takeMine(_ k: Int, _ role: Role, _ d: inout Deal) {
        // 「3만 원이라 안 샀다. 커피 5천 원 마셨다」 — 새 문장에서 제 이름을 단 금액은 내 돈의 말이다
        guard roles.isMe(k) || isMine(k) || role == .plain && !said[k - 1].goesOn && roles.isNamed(k) && !isNotMine(k) && !roles.isHeard(k) else { return }
        take(k, role, &d)
        // 「친구가 3만 원 냈고 나는 5천 원 할인받아 샀다」 — 내가 치른 값은 말하지 않았다
        if role == .cut { d.value = nil }
    }

    /// 제 몫 뒤의 금액이 내가 실제로 치르거나 받은 값인가 — 합한 값을 내가 다 치렀거나(「인당 2만 원씩 총 8만 원 내가 결제했다」) 몫은 부른 값일 뿐이다(「내 몫은 3만 원인데 2만 원만 냈다」).
    private func isRevised(_ at: Int, by k: Int) -> Bool {
        guard said[k - 1].goesOn else { return false }
        // 「1인당 2만 원 세 명 총 6만 원 냈다」
        if at == k - 1, roles.isMultiplied(k) || roles.isCorrected(k) { return true }
        guard roles.role(k) == .total else { return roles.isAsked(at) && (roles.role(k) == .cut || isMine(k)) }
        guard !roles.isOwnShare(k) else { return false }
        return doers.isWholly(in: said[k].about) || verdict(k) == .mine(.incoming) && !roles.isTogether(at) || roles.isStated(at) && isMine(k)
    }

    /// 합한 값이 앞에서 말한 내 금액을 아우르나 — 남의 몫까지 합했거나(「나는 4만 원 냈고 친구가 2만 원 내서 총 6만 원 냈다」) 딴 거래의 합이면(「저녁 3만 원 냈다. 어제 총 5만 원 받았다 · 계약금 100만 원 냈다. 전체 금액은 500만 원이다」) 아니다.
    private func isTotal(_ k: Int, of at: Int) -> Bool {
        guard !isNotMine(at) else { return true }
        if (max(0, k - RoleReader.addends)..<k).contains(where: isNotMine) || isOwnDeed(k, at) { return false }
        guard let own = verdict(at) else { return true }
        guard let all = verdict(k) else { return roles.isSum(k) || said[k - 1].goesOn || k - at > 1 }
        return own == all || own == .mine(.unknown) || all == .mine(.unknown)
    }

    /// 새 문장에서 딴 일로 말한 합인가(「택시비 3만 원 냈다. 총 5만 원을 기부했다」) — 같은 일이거나(「3만 원 보냈다. 총 5만 원 보냈다」) 앞의 것에 더했다고 말했거나(「수수료까지 합쳐 총 11만 원」) 쓴 돈을 이르는 말이면(「오늘 총 5만 원 썼다」) 앞의 것을 아우른다.
    private func isOwnDeed(_ k: Int, _ at: Int) -> Bool {
        guard !said[k - 1].goesOn, !roles.isSum(k), !Rx.has(roles.lead(k), p.addedTo), let d = doers.deed(in: said[k].about) else { return false }
        func isGiving(_ k: Int) -> Bool { Rx.has(text[said[k].rest], p.ownDeed) }
        return isGiving(k) ? !isGiving(at) : d.act != .pay && d.act != doers.deed(in: said[at].about)?.act
    }

    /// 앞 금액의 셈이 이른 값인가 — 앞 금액이 들어온 돈이면(「3만 원 받아서 2만 원 썼다」) 딴 일이다.
    private func isOutcome(_ k: Int, _ at: Int, _ d: Deal) -> Bool {
        // 「한 판에 만 2천 원 하는 걸 두 판 샀더니 2만 원만 받으셨다」
        if at == k - 1, said[at].goesOn, roles.isOnlyPaid(k), let now = said[k].amount.value, let one = said[at].amount.value, let all = d.value, one < all, now < all { return true }
        guard roles.isOutcome(k) else { return false }
        return doers.deed(in: said[at].amount.range.upperBound..<said[k].span.lowerBound).map { $0.act == .pay } ?? true
    }

    /// `k` 번째 금액을 답으로 삼는다 — 그 앞의 몫은 그 값에 이미 들었다(「만 원 깎아서 4만 원 줬다」).
    private func take(_ k: Int, _ role: Role, _ d: inout Deal) {
        (d.at, d.isShare, d.isOver) = (k, role == .share, false)
        d.value = (role == .share ? own(k) : priced(k)).flatMap { v in kept(k).map { v * $0 } }
        d.isOpen = (role != .share || roles.isAsked(k)) && (roles.isStated(k) || roles.isSwapped(k) || (roles.isAsked(k) || roles.isFrom(k) || roles.isLoose(k)) && !isMine(k)) || roles.isPooled(k)
        d.parts.append(k)
    }

    /// 깎거나 얹은 몫 — 이미 치른 값에는 그 몫이 들었다(「3만 원에 샀는데 5천 원 할인받은 값이다」).
    private func adjust(_ k: Int, _ at: Int, _ role: Role, _ d: inout Deal) {
        let isChange = roles.isChange(k) && !roles.isOtherPlace(k)
        guard isChange || at == k - 1 && roles.isCutThenPaid(k) && doers.deed(in: said[at].about)?.act != .pay || roles.isGoods(at) && !roles.isElsewhere(k) || !isMine(at) && (!roles.isApart(k) || roles.isPriced(at) && isMine(k)) else { return d.isOver = true }
        d.parts.append(k)
        guard let now = d.value, let v = said[k].amount.value, isChange || !roles.isBlurred(k), let off = roles.off(k) else { return d.value = nil }
        // 「10만 원짜리 만 원 깎고 10% 더 할인받았다」 — 「3만 원인데 3천 원, 10% 할인」의 비율은 그 몫을 다시 말한 것이다
        d.value = (role == .cut ? now - v : now + v) * ((now * off).rounded() == v && !roles.isMore(k) ? 1 : 1 - off)
    }

    /// 그 금액을 말하는 자리의 일로 내 돈이 움직였나.
    private func isMine(_ k: Int) -> Bool {
        if case .mine = verdict(k) { return true }
        return false
    }

    private func verdict(_ k: Int) -> Verdict? {
        if let known = asked.verdict[k] { return known }
        let out = ways.verdict(in: roles.ground(k), k)
        asked.verdict[k] = .some(out)
        return out
    }

    /// 그 금액이 남의 돈이거나 움직이지 않은 돈인가.
    private func isNotMine(_ k: Int) -> Bool {
        if let known = asked.notMine[k] { return known }
        let out = roles.isOthers(k) || ways.isNotMine(k)
        asked.notMine[k] = out
        return out
    }

    // ── 값 셈

    /// 제 몫 — 여럿이 저마다 나에게 줬으면(「할머니랑 할아버지가 5만 원씩 주셨다」) 그 수를 곱하고, 받는 이의 수가 갈리면 nil.
    private func own(_ k: Int) -> Double? {
        if roles.isEitherWay(k) && doers.deed(in: said[k].about)?.act == .give || roles.bareCount(k) != nil || roles.isOtherwiseCounted(k) { return nil }
        if let n = roles.paidForAll(k), let v = said[k].amount.value { return v * Double(n) }
        // 「한 명당 2만 원씩 셋한테 줬다」
        if let n = roles.handedOut(k), let v = said[k].amount.value { return v * Double(n) }
        return said[k].amount.value.map { $0 * Double(givers(k) ?? 1) }
    }

    private func givers(_ k: Int) -> Int? { verdict(k) == .mine(.incoming) ? roles.givers(k) : nil }

    /// 잰 크기를 곱한 값에서 소수의 오차만 떼는 자리 — 원 아래의 값은 끝에 한 번만 반올림한다.
    private static let fine = 1e6

    /// 물건 하나 · 사람 하나의 값이면 그 수를 곱한다 — 수가 하나로 읽히지 않으면 nil.
    private func priced(_ k: Int) -> Double? {
        guard let v = said[k].amount.value else { return nil }
        // 「세 망 만 원 두 망 더 샀다」 — 모두 얼마를 치렀는지는 말하지 않았다
        if roles.isAddedTo(k) || roles.bareCount(k) != nil || Rx.has(text[said[k].rest], p.countUnsure) || roles.isOtherwiseCounted(k) || roles.isUnearned(k) { return nil }
        switch roles.measured(k) {
        case .unclear: return nil
        case .times(let n): return (v * n * Self.fine).rounded() / Self.fine
        case nil: break
        }
        // 「견적 200만 원 받고 절반만 결제했다」 — 치른 값은 견적보다 적고 말하지 않았다
        if roles.isQuote(k), Rx.has(text[said[k].rest], p.paidPart) { return nil }
        // 「한 장에 3천 원인데 누리가 두 장 사고 내가 한 장 샀어」
        if roles.isEach(k), let mine = roles.mine(k), mine != .notBought {
            guard case .bought(let n) = mine else { return nil }
            return v * Double(n)
        }
        if let n = roles.paidForAll(k) ?? roles.days(k) { return v * Double(n) }
        return pieces(k).map { v * $0 }
    }

    /// 하나의 값에 곱할 수 — 값을 매긴 것과 다른 것을 샀거나 수가 갈리면 nil.
    private func pieces(_ k: Int) -> Double? {
        // 「커피 한 잔에 5천 원 주고 샀고 주스 두 잔 샀어」 — 한 잔의 값은 이미 치렀다
        if roles.isOtherCounted(k) { return Rx.has(roles.after(k), p.paidRight) ? 1 : nil }
        func withMore(_ n: Int) -> Double? { roles.boughtMore(k).map { Double(n) + Double($0) } }
        guard roles.isEach(k) else { return roles.rounds(k).map(withMore) ?? 1 }
        // 「개당 만 원, 3개 구매」 — 단위가 같거나 바로 개수를 말하면 쉼표는 마디를 끊지 않는다
        let rest = text[said[k].rest], unit = roles.unit(k), isNear = unit != nil || Rx.has(rest, p.countNext)
        switch PieceReader(isNear ? String(rest.drop { $0 == "," }) : rest, words: text.words, unit: unit, thingName: roles.thingName(k)).read() {
        case .none:
            if let n = roles.times(k) ?? roles.rounds(k) ?? givers(k) { return Double(n) }
            return roles.farCount(k).map(withMore) ?? 1
        case .unclear: return nil
        case .count(let n): return withMore(n)
        }
    }

    /// 깎아 말한 비율을 뺀 나머지(「20% 할인받아」 → 0.8 · 「반값에」 → 0.5) — 이미 치른 값이면 1(「2만 원에 샀는데 30% 할인된 값이다」), 하나로 읽히지 않으면 nil(「10~20% 할인」).
    private func kept(_ k: Int) -> Double? {
        let rest = text[said[k].rest], from = said[k].rest.lowerBound, cut = Rx.first(rest, p.half) ?? Rx.first(rest, p.percent)
        // 「20% 싸게 샀다 원래 6만 원」 — 앞에서 말한 비율은 뒤에 댄 값표에서 뺀다
        guard let told = cut ?? Rx.first(rest, p.halfPaid) else { return isMine(k) ? 1 : roles.offBefore(k).map { 1 - $0 } }
        // 「3만 원 빌려줬는데 반만 받았다」의 3만 원도 이미 움직인 돈이다
        // 「내가 낸 건 2만 원이고 30% 할인된 가격이다」 — 치른 값이라고 먼저 말했다
        let isMoved = Rx.has(roles.lead(k), p.toldLead) || doers.deed(in: from..<(from + rest[..<told.range.lowerBound].count))?.act.moves ?? false
        if isMoved, !roles.isGoods(k), !roles.isAsked(k) { return 1 }
        return cut == nil ? roles.isTogether(k) ? 1 : 0.5 : roles.off(k).map { 1 - $0 }
    }
}
