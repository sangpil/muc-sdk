import Foundation
import SpokenBase

/// 말한 금액 하나와 그것을 말하는 자리.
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

    /// 금액마다 그것을 말하는 자리 — 다음 금액에 딸린 돈 이름은 다음 금액의 것이다(「택시비 3만 원, 월급 5만 원 받았다」).
    static func read(_ text: MoneyText, _ amounts: [Amount]) -> [Told] {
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
}

/// 돈을 읽는 손들이 함께 보는 글 — 자리는 글자의 차례로 세고, 꼴은 그 자리에서 잘라 낸 짧은 글에 맞춘다.
struct MoneyText {
    /// 금액의 앞뒤를 보는 길이 — 꼴을 맞추기에 넉넉하고, 긴 글에서도 금액마다 드는 품이 같다.
    static let reach = 40

    let s: String
    let c: [Character]
    let words: FactWords
    /// 글자마다 그 글자가 든 낱말의 자리 — 낱말의 글자가 아니면 빈 자리다. 한 번 훑어 든다(띄어 쓰지 않은 긴 글에서 자리마다 다시 훑지 않는다).
    private let runs: [Range<Int>]
    /// 문장이 끝나는 글자의 자리 — 앞에서부터다.
    private let ends: [Int]
    var p: FactWords.Patterns { words.patterns }

    /// 돈을 읽을 글 — 이어진 빈칸은 하나로 본다(「한  달에 3만  원씩」 — 두 칸 띄어도 같은 말이다).
    static func plain(_ sentence: String) -> String { Hangul.composed(sentence).split(separator: " ").joined(separator: " ") }

    init(_ sentence: String, words: FactWords) {
        s = words.slang.reduce(Self.plain(sentence)) { $0.contains($1.key) ? $0.replacingOccurrences(of: $1.key, with: $1.value) : $0 }
        c = Array(s)
        self.words = words
        runs = Self.runs(c)
        ends = c.indices.filter { [c] in Sentence.ends(c, $0) }
    }

    private static func runs(_ c: [Character]) -> [Range<Int>] {
        var out: [Range<Int>] = [], i = 0
        out.reserveCapacity(c.count)
        while i < c.count {
            let to = c[i...].firstIndex { !Hangul.isWord($0) } ?? c.count
            out += to > i ? [Range<Int>](repeating: i..<to, count: to - i) : [i..<i]
            i = max(to, i + 1)
        }
        return out
    }

    subscript(_ r: Range<Int>) -> String { String(c[r]) }

    /// `i` 부터의 글.
    func after(_ i: Int) -> String { self[min(i, c.count)..<min(i + Self.reach, c.count)] }

    /// `i` 바로 앞의 짧은 글 — `from` 앞으로는 가지 않는다.
    func before(_ i: Int, from: Int = 0) -> String { self[max(from, i - 12)..<i] }

    /// `i` 앞의 글 — 문장의 처음이나 `from` 부터, 길어도 `reach` 글자.
    func lead(to i: Int, from: Int, reach: Int = Self.reach) -> String {
        var at = i
        while at > max(from, i - reach), !Sentence.ends(c, at - 1) { at -= 1 }
        return self[at..<i]
    }

    /// `i` 가 든 문장.
    func sentence(_ i: Int) -> Range<Int> {
        var low = 0, high = ends.count
        while low < high {
            let mid = (low + high) / 2
            if ends[mid] < i { low = mid + 1 } else { high = mid }
        }
        return (low > 0 ? ends[low - 1] + 1 : 0)..<(low < ends.count ? ends[low] : c.count)
    }

    /// `end` 에서 끝난 금액이 값표인가(「…짜리」).
    func isTag(_ end: Int) -> Bool { Rx.has(after(end), p.tag) }

    /// `i` 에서 시작하는 금액에 딸린 돈 이름의 처음(「월급 5만 원」의 월) — 없으면 `i`.
    func lead(_ i: Int, from: Int) -> Int {
        let near = before(i, from: from)
        return i - (Rx.first(near, p.moneyLead).map { near[$0.range].count } ?? 0)
    }

    /// 꼴이 맞은 자리 모두(`whole` 안에서만 보기도 한다) — 앞자리에서 이어 센다(처음부터 다시 세면 긴 글에서 느려진다).
    func places(_ pattern: String, in whole: Range<Int>? = nil) -> [Range<Int>] {
        let part = whole.map { self[$0] } ?? s
        var at = part.startIndex, n = whole?.lowerBound ?? 0
        return Rx.all(part, pattern).map { r in
            let from = n + part.distance(from: at, to: r.lowerBound)
            (at, n) = (r.upperBound, from + part.distance(from: r.lowerBound, to: r.upperBound))
            return from..<n
        }
    }

    /// `i` 가 든 낱말.
    func word(_ i: Int) -> SpokenWord {
        let r = wordRange(i)
        return SpokenWord(text: self[r], range: r)
    }

    /// `i` 가 든 낱말의 자리 — 낱말의 글자가 아니면 앞뒤에 붙은 낱말까지다.
    func wordRange(_ i: Int) -> Range<Int> {
        guard runs[i].isEmpty else { return runs[i] }
        let from = i > 0 && !runs[i - 1].isEmpty ? runs[i - 1].lowerBound : i
        return from..<(i + 1 < c.count && !runs[i + 1].isEmpty ? runs[i + 1].upperBound : i + 1)
    }

    /// `i` 가 든 낱말 앞의 낱말들 — 가까운 것부터 문장의 처음까지(`most` 개 안에서).
    func wordsBefore(_ i: Int, most: Int = 14) -> [SpokenWord] {
        var out: [SpokenWord] = [], at = wordRange(i).lowerBound
        while out.count < most {
            let next = at
            while at > 0, !Hangul.isWord(c[at - 1]) {
                if Sentence.ends(c, at - 1) { return out }
                at -= 1
            }
            guard at > 0 else { return out }
            var found = word(at - 1)
            let gap = c[at..<next], people = words.people
            found.comma = gap.contains(where: people.list.contains) && gap.allSatisfy { $0.isWhitespace || people.list.contains($0) || people.quotes.contains($0) }
            out.append(found)
            at = found.range.lowerBound
        }
        return out
    }
}
