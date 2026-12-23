import Foundation
import SpokenBase

/// 값표 뒤의 개수(「…짜리 양말 두 켤레」)를 읽는 손.
struct PieceReader {
    enum Pieces: Equatable { case none, unclear, count(Int) }

    /// 값표와 개수 사이에 서는 낱말의 수 — 더 멀면 다른 것의 개수다.
    private static let reach = 4
    /// 낱말 끝에서 개수를 찾는 글자 수 — 우리말 · 한자어 수 낱말은 이보다 짧다.
    private static let longest = 12

    let said: [String]
    let words: FactWords
    /// 값을 매긴 단위(「한 잔에 5천 원」의 잔) — 다른 단위로 센 것(「빵 두 개」)은 그 값의 개수가 아니다.
    var unit: String?

    init(_ rest: String, words: FactWords, unit: String? = nil) {
        self.unit = unit
        said = Array(Self.clause(Array(rest)).split(whereSeparator: \.isWhitespace).lazy.map { String($0).trimmingCharacters(in: .punctuationCharacters) }.filter { !$0.isEmpty }.prefix(Self.reach + 2))
        self.words = words
    }

    /// 첫 쉼표 앞까지 — 세 자리마다 찍은 쉼표(「1,000개」)는 마디를 끊지 않는다.
    private static func clause(_ c: [Character]) -> ArraySlice<Character> {
        func isDigit(_ i: Int) -> Bool { c.indices.contains(i) && NumeralLetters.isArabic(c[i]) }
        return c[..<(c.indices.first { c[$0] == "," && !(isDigit($0 - 1) && isDigit($0 + 1)) } ?? c.endIndex)]
    }

    func read() -> Pieces {
        guard let found = count(from: 0) else { return .none }
        // 「3개 2+1로 샀다」 — 몇 개 값을 냈는지 갈린다. 「커피 두 잔이랑 1+1 과자」의 덤은 딴 물건의 것이고, 「한 봉지 9천 원 1+1」은 하나의 값이다
        guard let bundle = said.firstIndex(where: { Rx.has($0, words.patterns.bundle) }) else { return found.pieces }
        if bundle < found.at { return .none }
        return bundle == found.at + 1 && !Rx.has(said[found.at], words.patterns.besides) ? .unclear : found.pieces
    }

    /// 처음 말한 개수와 그 단위가 선 낱말의 자리 — 여럿 가운데 고른 것이면(「다섯 개 중 두 개」) 고른 개수다.
    private func count(from: Int) -> (pieces: Pieces, at: Int)? {
        for k in from..<max(from, said.count) {
            if let head = pieceHead(said[k], k) {
                let found = !head.isEmpty ? pieces(head, k) : k > 0 && !Rx.has(said[k - 1] + " " + said[k], words.patterns.notPiece) ? pieces(said[k - 1], k - 1) : .none
                if found != .none { return (k + 1 < said.count && Rx.has(said[k + 1], words.patterns.amongWord) ? count(from: k + 2) : nil) ?? (found, k) }
            }
            if Rx.has(said[k], words.patterns.clauseStop) { return nil }
        }
        return nil
    }

    /// 낱말이 세는 단위로 끝나면 단위 앞의 글(「3장」 → 「3」 · 「개를」 → 빈 글).
    private func pieceHead(_ word: String, _ k: Int) -> String? {
        guard !Rx.has(word, words.patterns.notPiece), let g = Rx.groups(word, words.patterns.pieceApartWord) ?? Rx.groups(word, words.patterns.pieceWord), let found = g.last else { return nil }
        guard let unit, unit != found, !Rx.has(unit + " " + found, words.patterns.sameUnit) else { return g.count > 1 ? g[0] : "" }
        // 「한 잔에 5천 원인데 두 개 시켰다」 — 「개」는 어느 단위에나 쓴다. 딴 물건을 말했으면(「빵 두 개」) 그 물건의 개수다
        let isPlain = Rx.has(found, words.patterns.anyUnit) && said[..<max(0, g[0].isEmpty ? k - 1 : k)].allSatisfy { Rx.has($0, words.patterns.pieceLead) }
        return isPlain ? g[0] : nil
    }

    /// 단위 바로 앞의 글이 말하는 개수 — `k` 는 그 글이 선 낱말의 자리다. 띄어 쓴 수는 앞 낱말까지 잇는다(「열 두 개」 · 「3만 5천 개」 — 「한 두개」는 어림수).
    private func pieces(_ word: String, _ k: Int) -> Pieces {
        if isUnclear(word) { return .unclear }
        var text = word, n = number(word), j = k - 1
        // 낱말이 통째로 수일 때만 앞을 본다 — 「양말두켤레」의 두는 앞 낱말과 이어지지 않는다
        guard n != nil || NumeralLetters.shared.tokens(Array(word)[...]) != nil else { return ending(word) }
        while j >= 0 {
            if isUnclear(said[j]) || NumberWords.shared.approxCounts[said[j] + text] != nil { return .unclear }
            guard number(said[j]) != nil, let longer = number(said[j] + text) else { break }
            // 「3 4장」은 34 가 아니다
            if said[j].last.map(NumeralLetters.isArabic) ?? false, text.first.map(NumeralLetters.isArabic) ?? false { return .unclear }
            (text, n, j) = (said[j] + text, longer, j - 1)
        }
        return n.map { .count($0) } ?? (word.contains(where: NumeralLetters.isArabic) ? .unclear : .none)
    }

    /// 앞말에 붙여 쓴 개수(「양말두켤레 · 티셔츠3장」) — 아라비아 수가 들었으면 그 수가 통째로 개수이고, 아니면 가장 긴 뒤 조각이다.
    /// 한 글자 수로 끝나는 명사(「만두 · 보석 · 진열」)의 끝 글자는 개수가 아니다.
    private func ending(_ word: String) -> Pieces {
        let c = Array(word)
        let run = c[(c.lastIndex { !(NumeralLetters.isArabic($0) || NumeralLetters.shared.isLetter($0) || $0 == "," || $0 == ".") }.map { $0 + 1 } ?? 0)...]
        if let digit = run.firstIndex(where: NumeralLetters.isArabic) { return number(String(run[digit...])).map { .count($0) } ?? .unclear }
        for i in max(0, c.count - Self.longest)..<c.count {
            if i == c.count - 1, i > 0, Rx.has(word, words.patterns.countedNoun) { return .none }
            if let n = number(String(c[i...])) { return .count(n) }
        }
        return .none
    }

    private func isUnclear(_ word: String) -> Bool { Rx.has(word, words.patterns.vagueCount) }

    /// 개수를 말한 글 하나 → 수 — 우리말 수 · 아라비아 수 · 자리 글자가 든 한자어 수(「이십」). 「이 장 · 일 장」은 개수가 아니다.
    private func number(_ word: String) -> Int? {
        if let n = NumberWords.shared.native(word) { return n }
        guard let stack = NumeralStack(Array(word)[...]), stack.hasArabic || stack.hasUnit else { return nil }
        return stack.value.map { Int($0) }
    }
}
