import Foundation
import SpokenBase

/// 글의 금액 하나와 그것을 말하는 자리.
struct Told {
    let amount: Amount
    /// 금액에 딸린 돈 이름부터 그 말이 끝나는 자리까지(「월급 5만 원 받았다」) — 다음 금액의 돈 이름이나 문장 끝 앞에서 끝난다.
    let span: Range<Int>
    /// 다음 금액이 같은 문장에 바로 이어진다.
    let goesOn: Bool
    /// 금액부터의 자리.
    var about: Range<Int> { amount.range.lowerBound..<span.upperBound }
    /// 금액 뒤의 자리.
    var rest: Range<Int> { amount.range.upperBound..<span.upperBound }
}

/// 문장에서 돈을 읽는 손 — 말한 금액들 가운데 무엇이 이 글의 금액인지 고른다.
struct MoneyReader {
    private let text: MoneyText
    private let said: [Told]
    private var p: FactWords.Patterns { text.p }

    init(_ sentence: String, words: FactWords = .shared) {
        let s = sentence.precomposedStringWithCanonicalMapping, text = MoneyText(c: Array(s), words: words)
        self.text = text
        said = Self.told(text, AmountScanner(text, of: s).amounts())
    }

    /// 금액마다 그것을 말하는 자리 — 다음 금액에 딸린 돈 이름은 다음 금액의 것이다(「택시비 3만 원, 월급 5만 원 받았다」).
    private static func told(_ text: MoneyText, _ amounts: [Amount]) -> [Told] {
        var from = 0
        let leads = amounts.map { a in
            defer { from = a.range.upperBound }
            return text.lead(a.range.lowerBound, from: from)
        }
        return amounts.indices.map { k in
            let isLast = k + 1 == amounts.count, next = isLast ? text.c.count : leads[k + 1]
            var end = amounts[k].range.upperBound
            while end < next, !Sentence.ends(text.c, end) { end += 1 }
            return Told(amount: amounts[k], span: leads[k]..<end, goesOn: !isLast && end == next)
        }
    }

    /// 처음 말한 금액 — 그것이 하나로 읽히지 않으면 뒤의 금액으로 메우지 않는다.
    func amount() -> Int? {
        guard let k = chosen() else { return nil }
        guard let v = said[k].amount.value else { return nil }
        return k == 0 && text.isTag(said[0].amount.range.upperBound) ? pieces(v, text[said[0].rest]) : Int(v)
    }

    /// `amount` 가 읽은 금액이 들어왔나 나갔나.
    func direction() -> SpokenMoney.Direction { DirectionReader(text: text, said: said).read(chosen()) }

    /// 이 글의 금액이 선 차례 — 처음 말한 금액이고, 그것이 값표이면 따로 말한 치른 값이다. 금액이 없으면 nil.
    private func chosen() -> Int? {
        guard let first = said.first else { return nil }
        return first.amount.value != nil && text.isTag(first.amount.range.upperBound) ? paid() ?? 0 : 0
    }

    /// 값표 뒤에 따로 말한 치른 값의 차례 — 「3만 원짜리를 2만 원에 샀다」 · 「3만 원짜리를 5천 원 깎아 2만 5천 원에 샀다」 · 「3만 원짜리 책과 5만 원짜리 가방을 4만 원에 샀다」.
    /// 그 물건을 이미 사고 · 받고 · 쓴 뒤의 금액은 다른 일의 것이고, 「…과」 바로 뒤의 금액은 다른 물건의 것이다(「3만 원짜리 책과 5천 원에 산 공책」).
    private func paid() -> Int? {
        var used = false
        for k in said.indices.dropFirst() {
            let end = said[k].amount.range.upperBound, after = text.after(end), before = text[said[k - 1].rest.lowerBound..<said[k].span.lowerBound]
            guard said[k - 1].goesOn, !Rx.has(before, p.settled) else { return nil }
            if text.isTag(end) {
                guard Rx.has(before, p.jointly) || Rx.has(before, p.listed) else { return nil }
                continue
            }
            guard !Rx.has(before, p.besides) else { return nil }
            used = used || Rx.has(before, p.used)
            if Rx.has(after, p.paid) { return used && !Rx.has(after, p.resold) ? nil : k }
            guard Rx.has(after, p.adjusted) else { return nil }
        }
        return nil
    }

    /// 값표에 개수를 곱한 값 — 개수가 하나로 읽히지 않거나 셈이 넘치면 nil.
    private func pieces(_ each: Double, _ rest: String) -> Int? {
        let n: Double
        switch PieceReader(rest, words: text.words).read() {
        case .none: n = 1
        case .unclear: return nil
        case .count(let k): n = Double(k)
        }
        let v = (each * n * (Rx.has(rest, p.half) ? 0.5 : 1)).rounded()
        return v < NumeralStack.limit ? Int(v) : nil
    }
}
