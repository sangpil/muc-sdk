import Foundation
import SpokenBase

/// 두 금액 사이 — 뒤의 금액이 앞 금액과 같은 일을 말하는지, 고치거나 셈한 값인지.
extension RoleReader {
    /// `k` 번째 금액이 바로 앞 금액과 둘 가운데 하나인가(「3만 원인가 4만 원인가」 · 「3만 원 아니면 4만 원」).
    func isEither(_ k: Int) -> Bool {
        let gap = between(k)
        if Rx.has(gap, p.either) { return true }
        if gap.allSatisfy(\.isWhitespace), Rx.has(after(k), p.around) { return true }
        // 「3만 원 쓴 것 같은데 5만 원일 수도」
        if Rx.has(after(k), p.maybe) { return true }
        // 「5만 원에서 7만 원 예상된다」 — 어림은 적은 값에서 큰 값으로 말한다(「10만 원에서 8만 원 한다고 해서 샀어」는 깎은 값이다)
        if isFrom(k - 1), Rx.has(after(k), p.spanned) || Rx.has(after(k), p.estimate) && !isLower(k) { return true }
        return Rx.has(after(k - 1), p.doubt) && Rx.has(after(k), p.doubt)
    }

    private func isLower(_ k: Int) -> Bool { said[k - 1].amount.value.flatMap { before in said[k].amount.value.map { $0 < before } } ?? false }

    /// 여럿이 모은 돈 뒤에 내 몫을 댔나(「90만 원 모았는데 나는 35만 원 냈어」) — 모은 돈은 내가 치른 값이 아니다.
    func isPooled(_ k: Int) -> Bool { k + 1 < said.count && said[k].goesOn && isMe(k + 1) && Rx.has(after(k), p.pooled) }

    /// 새 문장에서 다른 것들을 모은 합인가(「식비와 통행료를 합쳐 총 5만 원」 · 「정산을 해서 총 5만 원」) — 앞에서 말한 금액도 셌는지 갈린다. 앞의 것을 다시 이름 대거나 가리키며 모았으면(「택시비와 통행료를 합쳐 · 그 값과 팁을 합쳐」) 센 합이다.
    func isOwnSum(_ k: Int) -> Bool {
        guard k > 0, !said[k - 1].goesOn, Rx.has(lead(k), p.ownSum), !Rx.has(lead(k), p.sumAgain) else { return false }
        // 「주차비와 통행료를 합쳐」는 앞의 「차비」를 다시 이른 말이 아니다
        guard let name = words(lead(k - 1)).last.flatMap({ Rx.groups($0, p.bareNoun)?.first }) else { return true }
        return !words(lead(k)).contains { $0.hasPrefix(name) }
    }

    /// 바로 앞 금액을 고쳐 말한 금액인가(「3만 원 아니 4만 원」 · 「3만 원이 아니라 4만 원」).
    func isCorrected(_ k: Int) -> Bool { Rx.has(between(k), p.corrected) }

    private func between(_ k: Int) -> String { text[said[k - 1].amount.range.upperBound..<said[k].amount.range.lowerBound] }

    /// 앞 금액을 셈한 끝의 값인가(「과태료 4만 원 미리 내서 3만 2천 원 · 6만 원에 3만 원 추가해서 9만 원」) — 딴 물건을 말하지 않고 까닭만 이었다.
    func isOutcome(_ k: Int) -> Bool {
        guard k > 0, said[k - 1].goesOn, said[k].span.lowerBound == said[k].amount.range.lowerBound, Rx.has(text[said[k - 1].rest], p.outcome) else { return false }
        // 「5만 원 냈으니 2만 원 받아야 한다」 — 돌려받을 돈이다
        guard !Rx.has(after(k), p.owed), let before = said[k - 1].amount.value, let now = said[k].amount.value else { return false }
        // 「5만 원 할인 5천 원 해서 4만 5천 원」 — 깎은 몫 뒤의 값은 그 앞의 값보다 작다
        if role(k - 1) == .cut { return k > 1 && said[k - 2].amount.value.map { now < $0 } ?? false }
        return role(k - 1) == .extra ? now > before : now < before
    }

    /// 밀린 돈을 마저 주고받은 일의 뜻(「받을 돈 7만 원 있었는데 오늘 받았다 · 외상값 3만 원 있었는데 갚았다」) — 남은 돈이 아니라 움직인 돈이다.
    func paidOff(_ k: Int) -> Verdict? {
        let after = after(k), lead = lead(k)
        guard Rx.has(lead, p.debtLead), let r = Rx.first(after, p.paidOff), !Rx.has(String(after[r.range.upperBound...]), p.unreal) else { return nil }
        func hasOther(_ s: String) -> Bool { words(s).contains { PeopleReader.subjectWord($0, text.words.people) != nil } }
        let isTaken = !(r.g.first ?? "").isEmpty, said = String(after[r.range]), isOthers = hasOther(lead)
        // 「받을 돈 7만 원 있었는데 동생이 갚았다」는 내게 돌아온 돈이고, 「빚이 3만 원 있었는데 형이 갚았다」는 남의 돈이다
        if hasOther(said) { return !isTaken && !isOthers && Rx.has(lead, p.receivable) ? .mine(.incoming) : .notMine }
        // 「형이 받을 돈 5만 원 있었는데 오늘 줬다」 — 누가 주고받았는지 갈린다
        if isOthers, !words(said).contains(where: { Rx.has($0, p.meDoer) || Rx.has($0, p.alone) }) { return .mine(.unknown) }
        // 「형이 갚을 돈 … 혼자 갚았다」 · 「형이 받을 돈 … 혼자 받았다」 — 갚을 사람이 갚고 받을 사람이 받았다
        if isOthers, isTaken == Rx.has(lead, p.receivable), !Rx.has(said, p.meNamed) { return .notMine }
        return .mine(isTaken ? .incoming : .outgoing)
    }

    /// 앞 금액을 줄인 값인가 — 빼거나 깎았다고 말했거나(「보조금 빼고 71만 원」) 더 적은 값이다(「2만 8천 원 떨이라고 2만 원에」).
    func isReduced(_ k: Int) -> Bool {
        if Rx.has(lead(k), p.paidLead) { return true }
        guard let before = said[k - 1].amount.value, let now = said[k].amount.value else { return false }
        return now < before
    }

    /// 끝을 알 수 없는 금액인가(「10만 원 넘게」 · 「3만 원 안 되게」 · 「얼만지 모르겠다」).
    func isLoose(_ k: Int) -> Bool {
        if Rx.has(after(k), p.bound) || Rx.has(tail(k), p.unsure) || Rx.has(lead(k), p.unsure) || Rx.has(lead(k), p.atLeast) { return true }
        // 「얼마 받았더라 5만 원인가 · 3만 원이었나 기억이 안 난다」
        return Rx.has(after(k), p.doubt) && (Rx.has(lead(k), p.wondered) || Rx.has(lead(k), p.forgot) || Rx.has(after(k), p.forgot))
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
        // 「12만 원 나왔는데 상담원이랑 실랑이 끝에 6만 원만 냈다」 — 그 값을 두고 이야기한 뒤의 금액이다
        if isAsked(k - 1), Rx.has(gap, p.talked) { return false }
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
        let gap = lead(k)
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

    /// `k` 번째 금액의 일을 말하는 자리 — 다음 금액을 여는 말은 다음 금액의 것이다(「20만 원 가운데 내가 낸 건 4만 원」의 「낸 건」 · 「4만 원인데 셋이 나눠 내서 만 원」의 「나눠 내서」).
    func ground(_ k: Int) -> Range<Int> {
        let about = said[k].about
        guard said[k].goesOn else { return about }
        let gap = text[said[k].rest]
        guard let next = Rx.first(gap, p.paidLead) ?? Rx.first(gap, p.splitLead) else { return about }
        return about.lowerBound..<(about.upperBound - gap[next.range.lowerBound...].count)
    }
}
