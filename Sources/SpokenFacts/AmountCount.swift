import Foundation
import SpokenBase

/// 하나의 값에 곱할 수 — 물건 · 사람 · 번 · 날을 센 자리에서 읽는다.
extension RoleReader {
    /// 값을 매긴 단위(「한 잔에 5천 원 · 권당 만 원」) — 말하지 않았으면 nil.
    func unit(_ k: Int) -> String? { Rx.groups(lead(k), p.eachLead)?.first { !$0.isEmpty } }

    /// 단위로 센 물건의 이름(「커피는 한 잔에 5천 원」의 커피) — 말하지 않았으면 nil.
    func thingName(_ k: Int) -> String? {
        guard let each = Rx.first(lead(k), p.eachLead), let name = words(String(lead(k)[..<each.range.lowerBound])).last else { return nil }
        return Rx.groups(name, p.thingTopic)?.first ?? name
    }

    /// 잰 것의 값(「kg당 9천 원 · 리터에 1,650원 · 시급 만 원」)에 곱할 수 — 잰 값이 아니면 nil, 같은 것을 잰 수가 하나가 아니거나 사람 · 날 · 번을 따로 셌으면 `.unclear`.
    func measured(_ k: Int) -> PieceReader.Pieces.Measured? {
        if let known = kept.measured[k] { return known }
        let out = readMeasured(k)
        kept.measured[k] = .some(out)
        return out
    }

    private func readMeasured(_ k: Int) -> PieceReader.Pieces.Measured? {
        let lead = lead(k)
        guard let rate = Rx.first(lead, p.rateLead), let unit = rate.g.dropFirst().first(where: { !$0.isEmpty }), let per = measure(unit), !Rx.has(lead, p.packLead) else { return nil }
        // 「1kg에 만 원 주고 샀는데」 — 「…에」의 값을 바로 치렀다고 하면 그것이 치른 값이다
        if !Rx.has(lead, p.perLead), Rx.has(after(k), p.paidRight) { return nil }
        let each = Self.size(rate.g[0]) ?? 1, again = rounds(k)
        // 값의 단위를 말한 자리(「100g에」)는 센 것이 아니다
        let from = around(k), at = said[k].amount.range.lowerBound
        let front = text[from.lowerBound..<max(from.lowerBound, at - lead[rate.range.lowerBound...].count)]
        let others = front + " " + text[at..<max(at, from.upperBound)], told = front.count + 1 + said[k].amount.range.count
        let found = Rx.all(others, p.quantity).compactMap { r -> (amount: Double, family: String, isUsed: Bool)? in
            guard let g = Rx.groups(String(others[r]), p.quantity), let m = measure(g[1]), let n = Self.size(g[0]) else { return nil }
            let rest = String(others[r.upperBound...]), before = String(others[..<r.lowerBound])
            let isUsed = again.map(Double.init) == n ? isUsed(rest, m) : Rx.has(rest, p.usedAfter)
            return (n * m.size, m.family, isUsed && !isOtherStock(front, before.count < told ? before : String(before.dropFirst(told).drop(while: Hangul.isWord))))
        }
        let isShared = Rx.has(others, p.manyHands)
        // 「주차비 한 시간에 3천 원 냈어」 — 센 것이 없으면 「…에」의 값은 말한 그대로 치른 값일 수 있다
        if found.isEmpty { return isShared || Rx.has(lead, p.perLead) ? .unclear : nil }
        // 사거나 쓰거나 일했다고 이어 말한 수만 곱한다(「출근만 두 시간 걸려 · 1kg은 썩었어」)
        guard found.count == 1, let one = found.first, one.family == per.family, one.isUsed,
              each > 0, !isShared, !Rx.has(others, p.quantityRange) else { return .unclear }
        return .times(one.amount / (each * per.size))
    }

    /// 잰 수 뒤의 말이 그만큼 사거나 썼다는 말인가 — 때는 사이에 낱말이 서도 된다(「세 시간 동안 차를 세워 뒀다」 — 「세 시간 동안 고민했다」는 아니다).
    func isUsed(_ rest: String, _ measure: FactWords.Measure?) -> Bool { Rx.has(rest, p.usedAfter) || measure?.wage != nil && Rx.has(rest, p.usedLong) }

    /// 값을 매긴 것과 다른 것을 쟀나(「휘발유는 리터당 1,700원이고 경유 30리터 넣었어」) — `front` 는 값의 단위 앞의 글, `before` 는 잰 수 앞의 글이다(값보다 뒤에서 쟀으면 값과 그 수의 사이).
    private func isOtherStock(_ front: String, _ before: String) -> Bool {
        let near = words(before)
        // 「휘발유를 평소처럼 30리터」 — 수 바로 앞이 잰 것의 이름이 아니면 「…을」로 댄 것을 본다
        guard let name = words(front).last, let other = near.last(where: { stock($0) != nil && ($0 == near.last || Rx.has($0, p.stockTold)) }) else { return false }
        return isOtherStock(name, than: other)
    }

    /// 이름을 아는 두 물건이 서로 딴것인가 — 모르는 말이 끼었으면 아니다. 갈래와 그 안의 것(「기름 · 휘발유」)은 같은 것일 수 있다.
    func isOtherStock(_ one: String, than other: String) -> Bool {
        guard let one = stock(one), let other = stock(other), one != other else { return false }
        // 「방울토마토」는 「토마토」다 — 한 글자 이름은 끝이 같아도 딴것이다(「양파 · 파」)
        return ![(one, other), (other, one)].contains { $1.count > 1 && $0.hasSuffix($1) || Rx.has($0 + " " + $1, p.sameStock) }
    }

    /// 물건의 이름으로 아는 낱말의 토씨를 뗀 말 — 모르는 말이면 nil.
    private func stock(_ word: String) -> String? { Rx.groups(word, p.stockName)?.first }

    /// 금액을 말한 문장 — 긴 문장에서도 금액마다 드는 품이 같도록 금액에서 `reach` 의 두세 배 안만 본다.
    func around(_ k: Int) -> Range<Int> {
        let at = said[k].amount.range, sentence = text.sentence(said[k].about.lowerBound)
        return max(sentence.lowerBound, at.lowerBound - 2 * MoneyText.reach)..<max(at.upperBound, min(sentence.upperBound, at.upperBound + 3 * MoneyText.reach))
    }

    /// 이름이 이르는 단위 — 영문자는 크고 작음을 가리지 않는다(「KG · mL」).
    func measure(_ name: String) -> FactWords.Measure? {
        text.words.measures.first { ($0.names + ($0.wage ?? [])).contains { $0.caseInsensitiveCompare(name) == .orderedSame } }
    }

    /// 값을 매긴 단위와 다른 꾸러미로 샀거나(「개당 700원짜리 3박스」) 여럿 가운데 몇만 냈다(「1인당 3만 원인데 넷 중 두 명만」) — 곱할 수가 갈린다.
    func isOtherwiseCounted(_ k: Int) -> Bool {
        let rest = text[said[k].rest]
        if Rx.has(lead(k), p.perHead), Rx.has(rest, p.partOfHeads) || isUnevenHeads(k) { return true }
        // 「사과 두 개랑 배 세 개, 개당 2천 원」 — 센 것이 둘이면 어느 것의 값인지 갈린다
        if unit(k) != nil, Rx.all(lead(k), p.leadCount).count > 1 { return true }
        guard let unit = unit(k), let pack = Rx.groups(rest, p.otherPack)?.first else { return false }
        return pack != unit && !Rx.has(unit + " " + pack, p.sameUnit)
    }

    /// 잰 것의 낱값을 댄 값인가(「kg당 · 리터에 · 시급」).
    func isRate(_ k: Int) -> Bool { Rx.has(lead(k), p.rateLead) && !Rx.has(lead(k), p.packLead) }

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
        let turns = Rx.groups(after, p.turns)?.first.flatMap(Self.count)
        // 「양가 부모님께 30만 원씩 · 양가에 30만 원씩 두 번」 — 두 집이다
        if Rx.has(lead, p.bothHomes) { return Self.product(2, turns ?? 1) }
        // 「천 5백 원씩 왕복 두 번」
        if let ways = Rx.groups(after, p.bothWays)?.first { return Self.product(2, Self.count(ways) ?? 1) }
        let said = Rx.groups(after, p.handedAfter) ?? Rx.groups(after, p.turns) ?? Rx.groups(lead, p.handed) ?? Rx.groups(lead, p.piecesLead) ?? Rx.groups(lead, p.piecesThenOne)
        // 「조카들 세뱃돈 2만 원씩 세 명」 — 받은 사람의 수다(「만 원씩 세 명이 냈다」는 낸 사람이다)
        let heads = words(lead).last.map { Rx.has($0, p.giftNoun) } ?? false ? Rx.groups(after, p.headsAfter) : nil
        guard let n = (said ?? heads)?.first(where: { !$0.isEmpty }).flatMap(Self.count) else {
            let row = PeopleReader(lead, words: text.words)
            return row.handed() ?? row.owners().flatMap { $0.isJoined ? nil : $0.n }
        }
        // 「친구 3명에게 만 원씩 세 번 보냈다」 — 사람의 수에 번을 거듭한다
        guard let turns, let heads = Rx.groups(lead, p.handed)?.first(where: { !$0.isEmpty }) else { return n }
        return Self.product(Self.count(heads) ?? 1, turns)
    }

    /// 말한 수(「세 · 3」) — 수가 아니면 nil.
    static func count(_ said: String) -> Int? { NumberWords.shared.native(Rx.strip(said)) ?? Int(said) }

    /// 잰 크기(「1,500 · 1.5 · 두 · 백」) — 수가 아니면 nil.
    static func size(_ said: String) -> Double? {
        let plain = Rx.strip(said).filter { $0 != "," }
        return Double(plain) ?? count(plain).map(Double.init) ?? NumeralStack(Array(plain)[...])?.value
    }

    /// 두 수의 곱 — `Int` 를 넘으면 가장 큰 수다. 그 수를 곱한 금액은 읽는 크기를 넘어 비운다.
    private static func product(_ a: Int, _ b: Int) -> Int {
        let (n, isOver) = a.multipliedReportingOverflow(by: b)
        return isOver ? .max : n
    }

    /// 저마다의 값을 받는 이들인지 함께 준 이가 낀 것인지 갈리나(「할머니랑 할아버지 용돈 10만 원씩 드렸다 · 언니랑 할머니 용돈 10만 원씩 드렸다」).
    func isEitherWay(_ k: Int) -> Bool { Rx.has(after(k), p.each) && PeopleReader(lead(k), words: text.words).owners()?.isJoined ?? false }

    /// 저마다의 값을 준 사람의 수(「할머니 할아버지가 5만 원씩 줬다 · 친구 둘이 만 원씩 줬다」) — 혼자 줬으면 nil.
    func givers(_ k: Int) -> Int? {
        guard Rx.has(after(k), p.each) else { return nil }
        let lead = lead(k)
        // 「친구 둘이 싸워서 엄마가 만 원씩 줬다」 — 수와 금액 사이에 딴 일이나 딴 사람이 서면 그들이 준 것이 아니다
        if let told = Rx.all(lead, p.headTold).last, !words(String(lead[told.upperBound...])).contains(where: { Rx.has($0, p.clauseEnd) || Rx.has($0, p.joins) || PeopleReader.isPerson($0, text.words.people) }), case .theirs(let n, _)? = Headcount(endOf: String(lead[..<told.upperBound]), words: text.words) { return n }
        return PeopleReader(lead, words: text.words).givers()
    }

    /// 하나의 값을 말하고 바로 뒤에서 같은 단위로 센 수(「양파 한 망 5천 원 두 망 · 1인분 4천 원 3인분 · 1회 만 5천 원 여덟 번」).
    /// 사이에 이은 말이 있어도 단위가 같으면 센다(「1개에 3천 원인데 2개 샀다 · 한 시간에 만 원이라 세 시간 놀았다」).
    func rounds(_ k: Int) -> Int? { again(k, after(k), p.rounds) ?? again(k, text[said[k].rest], p.roundsNext) }

    /// 하루의 값을 말한 뒤에 댄 날의 수(「하루 7만 원인데 이틀 빌렸다 · 하루 5만 원씩 3일」).
    func days(_ k: Int) -> Int? {
        // 「한 달 구독료가 만 원인데 석 달 치 결제했다 · 월세 50만 원 두 달 치」
        if Rx.has(lead(k), p.monthRate) || isStated(k) && !Rx.has(lead(k), p.monthCount) && !Rx.has(lead(k), p.totalLead), let n = Rx.groups(text[said[k].rest], p.monthCount)?.first { return Self.count(n) }
        guard Rx.has(lead(k), p.dayRate), let day = Rx.groups(text[said[k].rest], p.dayCount)?.first(where: { !$0.isEmpty }) else { return nil }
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
        return Self.count(n).flatMap { $0 > 1 ? $0 : nil }
    }

    /// `rest` 가 `k` 번째 금액의 단위를 다시 센 수 — 다른 단위이면 nil.
    func again(_ k: Int, _ rest: String, _ pattern: String) -> Int? {
        guard let one = Rx.groups(lead(k), p.onceLead)?.first, let g = Rx.groups(rest, pattern), g.count > 1, g[1] == one || Rx.has(one + " " + g[1], p.sameUnit) else { return nil }
        return Self.count(g[0])
    }

    /// 저마다의 값을 건넨 사람의 수(「한 명당 2만 원씩 셋한테 줬다」) — 말하지 않았으면 nil.
    func handedOut(_ k: Int) -> Int? {
        guard Rx.has(after(k), p.each), let n = Rx.groups(after(k), p.handedAfter)?.first(where: { !$0.isEmpty }) else { return nil }
        return Self.count(n)
    }
}
