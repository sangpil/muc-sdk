import Foundation
import SpokenBase

/// 글이 댄 물건의 이름 — 값을 매긴 것과 센 것이 같은 것인지 견준다(「공책 한 권에 3천 원인데 소설 세 권 샀어」).
struct Goods {
    /// 낱말 그대로와 토씨를 뗀 말 — 「떡볶이」처럼 끝이 토씨와 꼴이 같은 이름이 있어 둘 다 본다.
    private let names: [String]
    private let p: FactWords.Patterns

    /// 물건의 이름으로 보이는 낱말만 — 풀이말 · 때 · 자리 · 사람이거나 무엇인지 말하지 않은 말(「거 · 걸로 · 빨간색」)이면 nil.
    init?(_ word: String, words: FactWords) {
        p = words.patterns
        let isKnown = Rx.has(word, p.goodsWord)
        guard isKnown || word.count > 1 && ![p.neutralWord, p.notGoods, p.pieceLead].contains(where: { [word] in Rx.has(word, $0) }) else { return nil }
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
    func isApart(from other: Goods) -> Bool {
        !names.contains { one in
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
        guard let unit = Rx.first(lead, p.eachLead) ?? Rx.first(lead, p.onceLead), let name = words(String(lead[..<unit.range.lowerBound])).last else { return nil }
        return Goods(name, words: text.words)
    }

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

    /// 먼저 센 것 뒤에 같은 것을 더 산 수(「세 개 샀고 하나 더 샀어」의 하나) — 더 사지 않았으면 0, 몇인지 · 같은 것인지 갈리면 nil.
    func boughtMore(_ k: Int) -> Int? {
        let rest = text[said[k].rest]
        guard let more = Rx.first(rest, p.moreBought), let first = Rx.all(rest, p.nextCount).first, first.upperBound <= more.range.lowerBound else { return 0 }
        // 「세 개 사서 하나 더 먹었어」 — 먹은 것은 앞에서도 먹은 수를 셌을 때만 더한다
        if more.g[3].isEmpty, !Rx.has(String(rest[first.upperBound...]), p.ateNext) { return 0 }
        let between = words(String(rest[first.upperBound..<more.range.lowerBound]))
        // 「언니가 하나 더 샀어」 — 남이 더 샀다
        if between.contains(where: { PeopleReader.subjectWord($0, text.words.people) != nil }) { return 0 }
        let counted = Goods.named(before: words(String(rest[..<first.lowerBound])), words: text.words) ?? pricedGoods(k)
        if counted == nil ? Goods.named(before: between, words: text.words) != nil : isApart(between, from: counted) { return nil }
        guard let n = [more.g[0], more.g[2]].first(where: { !$0.isEmpty }), more.g[1].isEmpty || Rx.groups(String(rest[first]), p.nextCount)?.last.map({ isSame($0, more.g[1]) }) ?? false else { return nil }
        return Self.count(n)
    }

    /// 같은 단위인가 — 「봉지 · 봉」처럼 바꿔 쓰는 단위도 같다.
    private func isSame(_ one: String, _ other: String) -> Bool { one == other || Rx.has(one + " " + other, p.sameUnit) }

    /// 번 때를 말하지 않은 품삯인가(「일당 10만 원인데 사흘 못 벌었다 · 시급이 만 원인데 세 시간 놀았어」) — 따로 말했으면(「사흘 벌었고 이틀은 못 벌었다」) 아니다.
    func isUnearned(_ k: Int) -> Bool {
        let lead = lead(k), rest = text[said[k].rest]
        return (Rx.has(lead, p.dayRate) && Rx.has(rest, p.missedDays) || Rx.has(lead, p.wageLead) && Rx.has(rest, p.offWork)) && !Rx.has(rest, p.workedDays)
    }
}
