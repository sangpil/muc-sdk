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

    /// 몇 시간 · 몇 개에 얼마라는 꾸러미 값 뒤에 같은 단위를 다른 수만큼 샀거나 썼다고 말했나(「두 시간에 3만 원인데 네 시간 놀았어」) — 그만큼의 값은 말하지 않았다. 「…당」은 산 만큼을 말하지 않았으면 낱값일 뿐이다(「두 시간당 3만 원이야」).
    private func isOtherPack(_ k: Int) -> Bool {
        // 「5kg에 만 원 주고 샀는데」 — 치렀다고 말한 값은 뒤에 쓴 양과 상관없다
        guard Rx.has(lead(k), p.packLead), !Rx.has(after(k), p.paidRight), let pack = Rx.groups(lead(k), p.packUnit), pack.count > 1, let size = Self.size(pack[0]) else { return false }
        let bought = counts(text[said[k].rest], unit: pack[1], used: true)
        return bought.isEmpty ? Rx.has(lead(k), p.perLead) : bought.contains { abs($0 - size) > Self.slack }
    }

    /// 단위를 바꿔 센 두 크기를 같다고 보는 차이.
    private static var slack: Double { 1e-6 }

    /// 낱값을 댔는데 곱할 수를 말하지 않았나(「횟수만큼 결제함」).
    private func isUnknownCount(_ k: Int) -> Bool { isEach(k) && Rx.has(text[said[k].rest], p.unknownCount) }

    /// 어림으로 들은 낱값 뒤에 같은 단위로 수를 말했나(「한 장에 7만 원쯤 한다던데 … 세 장 결제함」) — 치른 값은 말하지 않았다.
    private func isVagueRate(_ k: Int) -> Bool {
        guard let unit = unit(k), Rx.has(after(k), p.vaguePrice) else { return false }
        return counts(text[said[k].rest], unit: unit).contains { $0 > 1 }
    }

    /// `part` 에서 `unit` 으로 센 수들 — 같은 것을 재는 다른 단위(「백 그램」과 「1kg」)는 바꿔 센다. `used` 면 샀거나 썼다고 이어 말한 것만이다(「1kg은 썩었어」는 아니다).
    private func counts(_ part: String, unit: String, used: Bool = false) -> [Double] {
        let one = measure(unit)
        return Rx.all(part, p.packAgain).compactMap { r in
            guard let g = Rx.groups(String(part[r]), p.packAgain), g.count > 1, let n = Self.size(g[0]), !used || isUsed(String(part[r.upperBound...].prefix(MoneyText.reach)), measure(g[1])) else { return nil }
            if let one, let other = measure(g[1]) { return one.family == other.family ? n * other.size / one.size : nil }
            return g[1] == unit ? n : nil
        }
    }
}

/// 문장마다 한 번만 찾는 자리 — 남들끼리의 일을 이른 말 · 내 돈이 아니라는 말의 처음.
final class Disowned {
    /// `others` 는 꼴마다 앞에서부터 벌인 자리다.
    struct Found { let others: [[Range<Int>]], notMine: Int? }
    private var known: [Range<Int>: Found] = [:]

    func found(in whole: Range<Int>, of text: MoneyText) -> Found {
        if let found = known[whole] { return found }
        let part = text[whole], p = text.p
        let others = Rx.has(part, p.firstPerson) ? [] : [p.amongThem, p.watched].map { text.places($0, in: whole) }.filter { !$0.isEmpty }
        let out = Found(others: others, notMine: Rx.first(part, p.notMyMoney).map { whole.lowerBound + part.distance(from: part.startIndex, to: $0.range.lowerBound) })
        known[whole] = out
        return out
    }
}

extension DirectionReader {
    /// 내 돈이 아니라고 말했거나(「내 돈은 아닌데」) 남들끼리의 일인가(「걔네끼리 · 주는 거 봤어」) — 금액이 없는 글은 글 전체에서 본다.
    func isDisowned(_ amount: Range<Int>?) -> Bool {
        let whole = amount.map { text.sentence($0.lowerBound) } ?? 0..<text.c.count, found = disowned.found(in: whole, of: text)
        guard let amount else { return !found.others.isEmpty || found.notMine != nil }
        if found.others.contains(where: { nearest(amount, in: $0).contains { isTied($0, amount) } }) { return true }
        guard let from = found.notMine else { return false }
        // 「법카는 내 돈은 아닌데 이건 내가 만 원 냈어」 — 앞의 말은 딴 돈의 것이다
        if from < amount.lowerBound { return !Rx.has(text[from..<amount.lowerBound], text.p.meAgain) }
        // 「이건 내가 만 원 냈는데 법카는 내 돈이 아니야」 — 내가 냈다고 한 돈 뒤에 딴것을 새로 들었으면 그것의 말이다
        if Rx.has(text[whole.lowerBound..<amount.lowerBound], text.p.myself), Rx.has(text[amount.upperBound..<from], text.p.otherMoney) { return false }
        return !said.contains { $0.amount.range.lowerBound >= amount.upperBound && $0.amount.range.upperBound <= from }
    }

    /// 남들끼리의 일을 이른 말이 금액과 같은 마디의 것인가 — 「애들이 지들끼리 영화 본대서 5만 원 줬어」의 끼리는 까닭 마디의 말이고, 「3만 원 냈고 걔네끼리 걸어갔어」의 끼리는 딴 일이다.
    private func isTied(_ r: Range<Int>, _ amount: Range<Int>) -> Bool {
        let isFirst = r.upperBound <= amount.lowerBound, p = text.p
        guard isFirst || r.lowerBound >= amount.upperBound else { return true }
        let between = isFirst ? r.upperBound..<amount.lowerBound : amount.upperBound..<r.lowerBound, gap = text[between]
        guard between.count <= Self.farthest else { return false }
        if isFirst {
            let after = text.after(amount.upperBound)
            // 「지들끼리 놀다가 3만 원 달래서 줬어」 — 달라고 한 이들과 준 사람이 다르다 · 「지들끼리 모여서 5만 원씩 냈어」의 「…서」는 그들이 이어 한 일이고, 「잘 놀아서 5만 원 줬어」의 것은 내가 준 까닭이다
            return !Rx.has(gap, p.clauseBreak) && !Rx.has(after, p.called) && !(Rx.has(gap, p.causeBreak) && Rx.has(after, p.handedNext))
        }
        // 「회비 5만 원인데 걔네끼리 결제했어」 — 값만 말했으면 뒤의 일이 그 값의 것이다
        return !Rx.has(String(gap[(Rx.first(gap, p.statedGap)?.range.upperBound ?? gap.startIndex)...]), p.clauseLeft)
    }

    /// 금액과 한 마디로 볼 수 있는 가장 먼 사이 — 더 멀면 딴 일이다. 긴 글에서도 금액마다 드는 품이 같다.
    private static var farthest: Int { 5 * MoneyText.reach }

    /// 금액에 가장 가까운 앞뒤의 자리 — 더 먼 것은 그 사이에 이 자리들의 사이가 들어 마디가 먼저 끊긴다. `places` 는 앞에서부터 벌인 자리다.
    private func nearest(_ amount: Range<Int>, in places: [Range<Int>]) -> ArraySlice<Range<Int>> {
        var low = 0, high = places.count
        while low < high {
            let mid = (low + high) / 2
            if places[mid].lowerBound < amount.upperBound { low = mid + 1 } else { high = mid }
        }
        return places[max(0, low - 1)..<min(places.count, low + 1)]
    }
}
