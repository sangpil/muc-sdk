import Foundation
import SpokenBase

// 값을 내도 되는 조건 — 셈의 재료가 글에 다 있을 때만 셈한 금액을 내고, 내 돈이 아니라고 말했거나 남들의 일이면 내 돈이 아니고,
// 남이 건넨 돈은 들어온 돈이다.

extension RoleReader {
    /// `k` 번째 금액을 셈할 재료가 빠졌거나 갈리나 — 그러면 금액을 내지 않는다.
    func lacksMaterial(_ k: Int) -> Bool { isShortRow(k) || isOtherPack(k) || isUnknownCount(k) || isVagueRate(k) || isHalfSum(k) }

    /// 값을 모르는 것과 함께 치렀다고 말했나(「삼겹살 2만 원어치랑 딸기도 같이 계산함」) — 합은 말하지 않았다.
    private func isHalfSum(_ k: Int) -> Bool { said.count == 1 && Rx.has(after(k), p.partialSum) }

    /// 내가 냈다고 따로 말한 금액인가(「내가 낸 건 10만 원」) — 셈하지 않고 그 값이다.
    func isMyPaid(_ k: Int) -> Bool { Rx.has(lead(k), p.myPaid) && !isEach(k) && !Rx.has(after(k), p.unitSuffix) }

    /// 「55만 원에 관리비 7만 원 합쳐서」 — 두 값을 더하라고 말했다.
    func isSummed(_ k: Int) -> Bool {
        let first = said[k - 1].amount.range, gap = text[first.upperBound..<said[k].amount.range.lowerBound]
        guard Rx.has(after(k), p.summed), Rx.has(gap, p.summedGap) else { return false }
        // 「3만 원에 친구가 2만 원 합쳐서 · 친구가 3만 원에 내가 2만 원 합쳐서」 — 남이 임자인 값은 내 돈에 더하지 않는다
        // 「내가 3만 원에 회사에서 2만 원 합쳐서」 — 값 바로 앞의 「회사에서」는 낸 곳이다(「회사에서 커피 5천 원」은 산 자리다)
        let isFunded = gap.split(whereSeparator: \.isWhitespace).last.map { Rx.has(String($0), p.funder) } ?? false
        return !isFunded && !namesAnother(gap) && !(Rx.has(gap, p.myself) && namesAnother(text.wordsBefore(first.lowerBound).first?.text ?? ""))
    }

    /// 나 아닌 임자를 댔나 — 사람(낱말이기도 한 이름까지)과 곳.
    private func namesAnother(_ part: String) -> Bool {
        let people = text.words.people
        return part.split(whereSeparator: \.isWhitespace).map(String.init).contains {
            PeopleReader.subjectWord($0, people) != nil || PeopleReader.isFolk($0, people) || Rx.has($0, p.subjectTail) && PeopleReader.isNamedToo($0, people) || Rx.has($0, p.someone)
        }
    }

    /// 저마다의 값인데 벌여 부른 받는 이를 다 세지 못하나(「새봄이, 루카스, 민재한테 만 원씩」).
    private func isShortRow(_ k: Int) -> Bool {
        guard Rx.has(after(k), p.each) else { return false }
        let reader = PeopleReader(text[around(k)], words: text.words), people = text.words.people
        guard let last = reader.said.indices.last(where: { Rx.has(reader.said[$0].text, p.toWhom) }) else { return false }
        let front = reader.said.row(from: last - 1, step: -1, most: reader.said.count) { word in
            PeopleReader.isKin(word, people) || Rx.has(word, p.hangulName) && !Rx.has(word, p.particleEnd) && ![people.notName, people.notPerson, people.modifiers].contains { $0.contains(word) }
        }
        return !front.isEmpty && front.count + 1 > (reader.handed() ?? 1)
    }

    /// 몇 시간 · 몇 개에 얼마라는 꾸러미 값 뒤에 같은 단위를 다른 수만큼 샀거나 썼다고 말했나(「두 시간에 3만 원인데 네 시간 놀았어」) — 그만큼의 값은 말하지 않았다.
    private func isOtherPack(_ k: Int) -> Bool {
        // 「5kg에 만 원 주고 샀는데」 — 치렀다고 말한 값은 뒤에 쓴 양과 상관없다
        guard Rx.has(lead(k), p.packLead), !Rx.has(after(k), p.paidRight), let pack = Rx.groups(lead(k), p.packUnit), pack.count > 1 else { return false }
        // 「2.5kg에」처럼 온수가 아닌 꾸러미는 어느 수와도 같지 않다
        let size = Self.count(pack[0])
        return counts(String(text[said[k].rest]), unit: pack[1], used: true).contains { $0 != size }
    }

    /// 낱값을 댔는데 곱할 수를 말하지 않았나(「횟수만큼 결제함」).
    private func isUnknownCount(_ k: Int) -> Bool { isEach(k) && Rx.has(text[said[k].rest], p.unknownCount) }

    /// 어림으로 들은 낱값 뒤에 같은 단위로 수를 말했나(「한 장에 7만 원쯤 한다던데 … 세 장 결제함」) — 치른 값은 말하지 않았다.
    private func isVagueRate(_ k: Int) -> Bool {
        guard let unit = unit(k), Rx.has(after(k), p.vaguePrice) else { return false }
        return counts(String(text[said[k].rest]), unit: unit).contains { $0 > 1 }
    }

    /// `part` 에서 `unit` 으로 센 수들 — `used` 면 샀거나 썼다고 이어 말한 것만이다(「1kg은 썩었어」는 아니다).
    private func counts(_ part: String, unit: String, used: Bool = false) -> [Int] {
        Rx.all(part, p.packAgain).compactMap { r in
            guard let g = Rx.groups(String(part[r]), p.packAgain), g.count > 1, g[1] == unit, !used || Rx.has(String(part[r.upperBound...]), p.usedAfter) else { return nil }
            return Self.count(g[0])
        }
    }
}

extension DirectionReader {
    /// 내 돈이 아니라고 말했거나(「내 돈은 아닌데」) 남들끼리의 일인가(「걔네끼리 · 주는 거 봤어」) — 금액이 없는 글은 글 전체에서 본다.
    func isDisowned(_ amount: Range<Int>?) -> Bool {
        let whole = amount.map { text.sentence($0.lowerBound) } ?? 0..<text.c.count
        let part = text[whole]
        if Rx.has(part, text.p.amongThem) || Rx.has(part, text.p.watched), !Rx.has(part, text.p.firstPerson) { return true }
        guard let found = Rx.first(part, text.p.notMyMoney) else { return false }
        guard let amount else { return true }
        let from = whole.lowerBound + part.distance(from: part.startIndex, to: found.range.lowerBound)
        // 「법카는 내 돈은 아닌데 이건 내가 만 원 냈어」 — 앞의 말은 딴 돈의 것이다
        if from < amount.lowerBound { return !Rx.has(text[from..<amount.lowerBound], text.p.meAgain) }
        // 「이건 내가 만 원 냈는데 법카는 내 돈이 아니야」 — 내가 냈다고 한 돈 뒤에 딴것을 새로 들었으면 그것의 말이다
        if Rx.has(text[whole.lowerBound..<amount.lowerBound], text.p.myself), Rx.has(text[amount.upperBound..<from], text.p.otherMoney) { return false }
        return !said.contains { $0.amount.range.lowerBound >= amount.upperBound && $0.amount.range.upperBound <= from }
    }
}
