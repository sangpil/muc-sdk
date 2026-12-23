import Foundation
import SpokenBase

/// 하나의 값에 곱할 수 — 물건 · 사람 · 번 · 날을 센 자리에서 읽는다.
extension RoleReader {
    /// 값을 매긴 단위(「한 잔에 5천 원 · 권당 만 원」) — 말하지 않았으면 nil.
    func unit(_ k: Int) -> String? { Rx.groups(lead(k), p.eachLead)?.first { !$0.isEmpty } }

    /// 단위로 센 물건의 이름(「커피 한 잔에 5천 원」의 커피) — 말하지 않았으면 nil.
    func thingName(_ k: Int) -> String? { Rx.first(lead(k), p.eachLead).flatMap { words(String(lead(k)[..<$0.range.lowerBound])).last } }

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
        // 「천 5백 원씩 왕복 두 번」
        if let turns = Rx.groups(after, p.bothWays)?.first { return 2 * (NumberWords.shared.native(turns) ?? Int(turns) ?? 1) }
        let said = Rx.groups(after, p.handedAfter) ?? Rx.groups(after, p.turns) ?? Rx.groups(lead, p.handed) ?? Rx.groups(lead, p.piecesLead) ?? Rx.groups(lead, p.piecesThenOne)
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

    /// 저마다의 값을 받는 이들인지 함께 준 이가 낀 것인지 갈리나(「할머니랑 할아버지 용돈 10만 원씩 드렸다 · 언니랑 할머니 용돈 10만 원씩 드렸다」).
    func isEitherWay(_ k: Int) -> Bool { Rx.has(after(k), p.each) && PeopleReader(lead(k), words: text.words).owners()?.isJoined ?? false }

    /// 저마다의 값을 준 사람의 수(「할머니 할아버지가 5만 원씩 줬다」) — 혼자 줬으면 nil.
    func givers(_ k: Int) -> Int? { Rx.has(after(k), p.each) ? PeopleReader(lead(k), words: text.words).givers() : nil }

    /// 하나의 값을 말하고 바로 뒤에서 같은 단위로 센 수(「양파 한 망 5천 원 두 망 · 1인분 4천 원 3인분 · 1회 만 5천 원 여덟 번」).
    /// 사이에 이은 말이 있어도 단위가 같으면 센다(「1개에 3천 원인데 2개 샀다 · 한 시간에 만 원이라 세 시간 놀았다」).
    func rounds(_ k: Int) -> Int? { again(k, after(k), p.rounds) ?? again(k, text[said[k].rest], p.roundsNext) }

    /// 하루의 값을 말한 뒤에 댄 날의 수(「하루 7만 원인데 이틀 빌렸다 · 하루 5만 원씩 3일」).
    func days(_ k: Int) -> Int? {
        // 「한 달 구독료가 만 원인데 석 달 치 결제했다 · 월세 50만 원 두 달 치」
        if Rx.has(lead(k), p.monthRate) || isStated(k), let n = Rx.groups(text[said[k].rest], p.monthCount)?.first { return NumberWords.shared.native(n) ?? Int(n) }
        guard Rx.has(lead(k), p.dayRate), let day = Rx.groups(text[said[k].rest], p.dayCount)?.first else { return nil }
        return text.words.days[day] ?? Int(day.dropLast()) ?? NumeralStack(Array(day.dropLast())[...])?.value.map { Int($0) }
    }

    /// 때마다 치르는 값을 센 만큼 모두 합한 값인가(「한 달에 3만 원씩 여섯 달 냈다 · 월 3만 원씩 6개월 총 18만 원 냈다 · 월 5만 원짜리 6개월권 25만 원에 끊었다」).
    func isOverPeriods(_ k: Int) -> Bool {
        if days(k) != nil { return true }
        if [.total, .paid].contains(role(k)), (0..<k).contains(where: { Rx.has(text[said[$0].rest], p.periodCount) }) { return true }
        return rounds(k) != nil && Rx.groups(lead(k), p.onceLead)?.first.map { Rx.has($0, p.periodUnit) } ?? false
    }

    /// 값 바로 뒤에 맨몸으로 센 수(「아메리카노 4500원 두 잔 · 1인 만 2천 원 4명」) — 하나의 값인지 모두의 값인지 말하지 않았다. 하나이거나 세지 않았으면 nil.
    func bareCount(_ k: Int) -> Int? {
        guard !isEach(k), text[said[k].amount.range].hasSuffix(text.words.won) else { return nil }
        let heads = Rx.has(lead(k), p.perHead) ? Rx.groups(after(k), p.headCount) : nil
        guard let n = (heads ?? (rounds(k) == nil ? Rx.groups(after(k), p.bareCount) : nil))?.first else { return nil }
        return (NumberWords.shared.native(Rx.strip(n)) ?? Int(n)).flatMap { $0 > 1 ? $0 : nil }
    }

    /// `rest` 가 `k` 번째 금액의 단위를 다시 센 수 — 다른 단위이면 nil.
    func again(_ k: Int, _ rest: String, _ pattern: String) -> Int? {
        guard let one = Rx.groups(lead(k), p.onceLead)?.first, let g = Rx.groups(rest, pattern), g.count > 1, g[1] == one || Rx.has(one + " " + g[1], p.sameUnit) else { return nil }
        return NumberWords.shared.native(Rx.strip(g[0])) ?? Int(g[0])
    }

    /// 저마다의 값을 건넨 사람의 수(「한 명당 2만 원씩 셋한테 줬다」) — 말하지 않았으면 nil.
    func handedOut(_ k: Int) -> Int? {
        guard Rx.has(after(k), p.each), let n = Rx.groups(after(k), p.handedAfter)?.first(where: { !$0.isEmpty }) else { return nil }
        return NumberWords.shared.native(Rx.strip(n)) ?? Int(n)
    }
}
