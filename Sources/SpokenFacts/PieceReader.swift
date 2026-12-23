import Foundation
import SpokenBase

/// 값표 뒤의 개수(「…짜리 양말 두 켤레」)를 읽는 손.
struct PieceReader {
    enum Pieces: Equatable { case none, unclear, count(Int) }

    /// 값표와 개수 사이에 서는 낱말의 수 — 더 멀면 다른 것의 개수다.
    private static let reach = 4

    let said: [String]
    let words: FactWords

    init(_ rest: String, words: FactWords) {
        let clause = rest.split(separator: ",", omittingEmptySubsequences: false).first.map(String.init) ?? ""
        said = clause.split(whereSeparator: \.isWhitespace).map { $0.trimmingCharacters(in: .punctuationCharacters) }.filter { !$0.isEmpty }
        self.words = words
    }

    func read() -> Pieces {
        for (k, word) in said.enumerated().prefix(Self.reach + 2) {
            if let head = pieceHead(word) {
                let found = head.isEmpty ? apart(k) : joined(head, k)
                if found != .none { return found }
            }
            if Rx.has(word, words.patterns.clauseStop) { return .none }
        }
        return .none
    }

    /// 낱말이 세는 단위로 끝나면 단위 앞의 글(「3장」 → 「3」 · 「개를」 → 빈 글).
    private func pieceHead(_ word: String) -> String? {
        if Rx.has(word, words.patterns.notPiece) { return nil }
        if Rx.has(word, words.patterns.pieceApartWord) { return "" }
        return Rx.groups(word, words.patterns.pieceWord)?.first
    }

    /// 띄어 쓴 개수 — 「두 켤레」 · 「열 두 개」 · 「한 두 개」(어림).
    private func apart(_ k: Int) -> Pieces {
        guard k > 0 else { return .none }
        let one = said[k - 1], front = k > 1 ? said[k - 2] : ""
        if isUnclear(one) || (!front.isEmpty && NumberWords.shared.approxCounts[front + one] != nil) { return .unclear }
        guard let n = count(endOf: one) else { return .none }
        return .count(n + tens(front, before: n))
    }

    /// 단위에 붙여 쓴 개수 — 「3장 · 두켤레 · 양말두켤레」.
    private func joined(_ head: String, _ k: Int) -> Pieces {
        if isUnclear(head) { return .unclear }
        guard let n = count(endOf: head) else { return .none }
        return .count(n + (k > 0 && count(head) != nil ? tens(said[k - 1], before: n) : 0))
    }

    /// 낱말 끝의 개수 — 가장 긴 뒤 조각부터. 한 글자 수로 끝나는 명사(「만두 · 보석 · 진열」)의 끝 글자는 개수가 아니다.
    private func count(endOf word: String) -> Int? {
        for i in word.indices {
            let tail = String(word[i...])
            if i != word.startIndex, tail.count == 1, !tail.allSatisfy(NumeralLetters.isArabic), Rx.has(word, words.patterns.countedNoun) { return nil }
            if let n = count(tail) { return n }
        }
        return nil
    }

    /// 「열 두」의 열 — 뒤가 한 자리일 때만.
    private func tens(_ word: String, before n: Int) -> Int { n < 10 ? NumberWords.shared.nativeTens[word] ?? 0 : 0 }

    private func isUnclear(_ word: String) -> Bool { Rx.has(word, words.patterns.vagueCount) }

    /// 개수 낱말 → 수 — 아라비아 수 · 우리말 수 · 자리 글자가 든 한자어 수(「이십」). 「이 장 · 일 장」은 개수가 아니다.
    private func count(_ word: String) -> Int? {
        if word.allSatisfy(NumeralLetters.isArabic) { return word.count <= 4 ? Int(word).flatMap { $0 > 0 ? $0 : nil } : nil }
        if let n = NumberWords.shared.native(word) { return n }
        return SpokenNumber.sino(word).flatMap { $0 >= 10 ? $0 : nil }
    }
}
