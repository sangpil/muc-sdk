import Foundation
import SpokenBase

/// 글이 댄 물건의 이름 — 값을 매긴 것과 센 것이 같은 것인지 견준다(「공책 한 권에 3천 원인데 소설 세 권 샀어」).
struct Goods {
    /// 낱말 그대로와 토씨를 뗀 말 — 「떡볶이」처럼 끝이 토씨와 꼴이 같은 이름이 있어 둘 다 본다.
    private let names: [String]
    private let p: FactWords.Patterns
    /// 표에 있는 물건의 이름인가.
    let isKnown: Bool
    /// 여러 물건을 묶어 이르는 말인가(「과일 · 음료」).
    private var isKind: Bool { names.contains { Rx.has($0, p.goodsKind) } }

    /// 물건의 이름으로 보이는 낱말만 — 풀이말 · 어찌말 · 때 · 자리 · 사람이거나 무엇인지 말하지 않은 말(「거 · 걸로 · 빨간색」)이면 nil.
    init?(_ word: String, words: FactWords) {
        (p, isKnown) = (words.patterns, Rx.has(word, words.patterns.goodsWord))
        guard isKnown || word.count > 1 && !words.adverbs.contains(word) && !DoerReader.isLinked(word, words.patterns)
                && ![p.neutralWord, p.notGoods, p.pieceLead, p.doingMod].contains(where: { [word] in Rx.has(word, $0) }) else { return nil }
        guard isKnown || RoleReader.size(word) == nil && !PeopleReader.isPerson(word, words.people) else { return nil }
        names = [word] + (Rx.groups(word, p.goodsTail) ?? [])
    }

    /// 센 수 앞에서 댄 물건 — 수 바로 앞의 이름이거나, 때와 꾸밈말을 건너 「…을 · …은」으로 댄 것이다(「소설을 오늘 세 권 · 경유는 평소처럼 30리터」). 앞 마디의 풀이말과 「거 · 걸로」를 꾸미는 말(「알 굵은 걸로」)은 건너지 않는다.
    static func named(before said: [String], words: FactWords) -> Goods? {
        let p = words.patterns
        for (k, word) in said.reversed().enumerated() {
            // 「누리가 두 잔」 — 「…가」는 센 것이 아니라 한 사람이다
            if k == 0 ? !Rx.has(word, p.doerTail) : Rx.has(word, p.objectTail) || Rx.has(word, p.topic), let goods = Goods(word, words: words) { return goods }
            if Rx.has(word, p.saidEnd) { return nil }
        }
        return nil
    }

    /// 딴 물건인가 — 한쪽이 다른 쪽으로 끝나거나(「토마토 · 방울토마토」) 갈래와 그 안의 것이면(「책 · 소설」) 같은 것일 수 있다. 한 글자 이름은 끝이 같아도 딴것이다(「파 · 양파」).
    /// 갈래로 값을 매기고 표에 없는 이름을 세었으면(「커피 한 잔에 … 아인슈페너 두 잔」) 그 갈래의 것일 수 있다.
    func isApart(from other: Goods) -> Bool {
        if other.isKind, !isKnown { return false }
        return !names.contains { one in
            other.names.contains { other in one == other || [(one, other), (other, one)].contains { $1.count > 1 && $0.hasSuffix($1) || Rx.has($0 + " " + $1, p.sameStock) } }
        }
    }
}

/// 하나의 값을 매긴 것과 산 것 — 다르면 곱할 수가 없고, 더 샀으면 더한다.
extension RoleReader {
    /// `said` 의 끝에서 댄 물건이 값을 매긴 것과 다른가 — 한쪽이라도 이름을 대지 않았으면 아니다.
    func isApart(_ said: [String], from priced: Goods?) -> Bool {
        guard let priced else { return false }
        return Goods.named(before: said, words: text.words)?.isApart(from: priced) ?? false
    }

    /// 단위 하나에 값을 매긴 물건(「공책 한 권에 · 공책은 권당 · 떡볶이 1인분에」) — 이름을 대지 않았으면 nil.
    func pricedGoods(_ k: Int) -> Goods? {
        let lead = lead(k)
        guard let unit = Rx.first(lead, p.eachLead) ?? Rx.first(lead, p.onceLead) else { return nil }
        return words(String(lead[..<unit.range.lowerBound])).last.flatMap(pricedGoods)
    }

    /// 값을 매긴 물건의 이름인가 — 모르는 이름에 「은 · 는」이 붙은 것(「다온이네는 한 개에 · 에스오일은 리터당」)은 가게일 수도 있어 치지 않는다.
    func pricedGoods(_ name: String) -> Goods? { Goods(name, words: text.words).flatMap { $0.isKnown || !Rx.has(name, p.topic) ? $0 : nil } }

    /// 값을 매긴 것과 다른 것을 셌나(「공책 한 권에 3천 원인데 소설 세 권 샀어」) — 값의 단위로 다시 센 자리를 보고, 없으면 딴 단위로 세어 산 자리(「커피 한 잔에 5천 원인데 빵 두 개 샀어」)를 본다.
    func isOtherCounted(_ k: Int) -> Bool {
        guard let priced = pricedGoods(k), let unit = unit(k) ?? Rx.groups(lead(k), p.onceLead)?.first else { return false }
        let rest = text[said[k].rest]
        let again = Rx.all(rest, p.nextCount).first { r in Rx.groups(String(rest[r]), p.nextCount)?.last.map { isSame(unit, $0) } ?? false }
        guard let at = again ?? (isEach(k) && isStated(k) ? Rx.first(rest, p.boughtCount)?.range : nil) else { return false }
        return isApart(words(String(rest[..<at.lowerBound])), from: priced)
    }

    /// 값에서 멀리 떨어져 세어 산 수 — 값을 치르고 샀다고 이었거나(「2천 원씩 주고 빵 세 개 샀어」) 값을 말하고 같은 단위로 세어 샀다(「한 개에 2천 원인데 집에 있는 거랑 합치려고 세 개 샀어」).
    func farCount(_ k: Int) -> Int? {
        if let n = Rx.groups(after(k), p.paidCount)?.first { return Self.count(n) }
        guard isStated(k), let unit = unit(k), let found = Rx.groups(text[said[k].rest], p.boughtCount), isSame(unit, found[1]) else { return nil }
        return Self.count(found[0])
    }

    /// 먼저 센 것 뒤에 같은 것을 더 산 수(「세 개 샀고 하나 더 샀어」의 하나) — 거듭 더 샀으면 모두 더한다. 더 사지 않았으면 0, 몇인지 · 같은 것인지 · 누가 샀는지 갈리면 nil.
    func boughtMore(_ k: Int) -> Int? {
        let rest = text[said[k].rest]
        guard let first = Rx.all(rest, p.nextCount).first else { return 0 }
        let bought = Rx.all(rest, p.moreBought).filter { first.upperBound <= $0.lowerBound }
        // 「커피 한 잔 더 뽑아 왔어」 — 같은 것을 다시 댔는데 샀는지 모르는 말이다
        if let name = thingName(k), Rx.all(rest, p.moreTold).contains(where: { told in
            first.upperBound <= told.lowerBound && words(String(rest[..<told.lowerBound])).last == name && !bought.contains { $0.overlaps(told) }
        }) { return nil }
        var sum = 0, from = first.upperBound
        for at in bought {
            guard let n = more(rest, at, after: from, first, k), case let (all, isOver) = sum.addingReportingOverflow(n), !isOver else { return nil }
            (sum, from) = (all, at.upperBound)
        }
        return sum
    }

    /// 더 샀다고 말한 한 자리의 수 — `from` 은 앞에서 센 말의 끝, `first` 는 먼저 센 자리다.
    private func more(_ rest: String, _ at: Range<String.Index>, after from: String.Index, _ first: Range<String.Index>, _ k: Int) -> Int? {
        guard let said = Rx.groups(String(rest[at]), p.moreBought) else { return nil }
        // 「세 개 사서 하나 더 먹었어」 — 먹은 것은 앞에서도 먹은 수를 셌을 때만 더한다
        if said[3].isEmpty, !Rx.has(String(rest[first.upperBound...]), p.ateNext) { return 0 }
        let between = words(String(rest[from..<at.lowerBound]))
        // 「언니가 하나 더 샀어」 — 남이 더 샀다 · 「언니가 부탁해서 하나 더 샀어」 — 누가 샀는지 갈린다
        if let who = between.lastIndex(where: { PeopleReader.subjectWord($0, text.words.people) != nil }) { return between[who...].contains { Rx.has($0, p.saidEnd) } ? nil : 0 }
        let counted = Goods.named(before: words(String(rest[..<first.lowerBound])), words: text.words) ?? pricedGoods(k)
        if counted == nil ? Goods.named(before: between, words: text.words) != nil : isApart(between, from: counted) { return nil }
        guard let n = [said[0], said[2]].first(where: { !$0.isEmpty }), said[1].isEmpty || Rx.groups(String(rest[first]), p.nextCount)?.last.map({ isSame($0, said[1]) }) ?? false else { return nil }
        return Self.count(n)
    }

    /// 같은 단위인가 — 「봉지 · 봉」처럼 바꿔 쓰는 단위도 같다.
    private func isSame(_ one: String, _ other: String) -> Bool { one == other || Rx.has(one + " " + other, p.sameUnit) }
}
