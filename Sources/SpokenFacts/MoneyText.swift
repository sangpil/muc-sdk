import Foundation
import SpokenBase

/// 돈을 읽는 손들이 함께 보는 글 — 자리는 글자의 차례로 세고, 꼴은 그 자리에서 잘라 낸 짧은 글에 맞춘다.
struct MoneyText {
    let c: [Character]
    let words: FactWords
    var p: FactWords.Patterns { words.patterns }

    subscript(_ r: Range<Int>) -> String { String(c[r]) }

    /// `i` 부터의 글(꼴을 맞추기에 넉넉한 길이까지).
    func after(_ i: Int) -> String { self[min(i, c.count)..<min(i + 40, c.count)] }

    /// `i` 바로 앞의 글 — `from` 앞으로는 가지 않는다.
    func before(_ i: Int, from: Int = 0) -> String { self[max(from, i - 12)..<i] }

    /// `i` 가 든 문장.
    func sentence(_ i: Int) -> Range<Int> {
        var from = min(i, c.count), to = from
        while from > 0, !Sentence.ends(c, from - 1) { from -= 1 }
        while to < c.count, !Sentence.ends(c, to) { to += 1 }
        return from..<to
    }

    /// `end` 에서 끝난 금액이 값표인가(「…짜리」).
    func isTag(_ end: Int) -> Bool { Rx.has(after(end), p.tag) }

    /// `i` 에서 시작하는 금액에 딸린 돈 이름의 처음(「월급 5만 원」의 월) — 없으면 `i`.
    func lead(_ i: Int, from: Int) -> Int {
        let near = before(i, from: from)
        return i - (Rx.first(near, p.moneyLead).map { near[$0.range].count } ?? 0)
    }

    /// 말이 이르는 돈의 방향 — 나간 말이 들어온 말을 이긴다 · 말이 없으면 nil.
    func way(_ s: String) -> SpokenMoney.Direction? {
        if Rx.has(s, p.outgoing) { return .outgoing }
        return Rx.has(s, p.incoming) ? .incoming : nil
    }
}
