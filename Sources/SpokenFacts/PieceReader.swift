import Foundation
import SpokenBase

/// 값표 뒤의 개수(「…짜리 양말 두 켤레」)를 읽는 손.
struct PieceReader {
    enum Pieces: Equatable {
        case none, unclear, count(Int)
        /// 잰 값에 곱할 수 — 수가 아니라 잰 크기다(100g 에 얼마이면 500g 은 다섯 곱이다).
        enum Measured: Equatable { case unclear, times(Double) }
        /// 똑같이 나눈 몫 — 절반이거나 갈린다.
        enum Share: Equatable { case unclear, half }
        /// 남과 나란히 말한 내 것 — 산 개수이거나 사지 않았거나, 산 것이 값을 매긴 것이 아니라 갈린다.
        enum Mine: Equatable { case bought(Int), notBought, unclear }
    }

    /// 값표와 개수 사이에 서는 낱말의 수 — 더 멀면 다른 것의 개수다.
    private static let reach = 4
    /// 행사를 쓰지 않았다는 말이 서는 낱말 수.
    private static let few = 3
    /// 하나 사면 하나를 더 주는 행사의 표시.
    private static let oneFree = "1+1"
    /// 낱말 끝에서 개수를 찾는 글자 수 — 우리말 · 한자어 수 낱말은 이보다 짧다.
    private static let longest = 12

    let said: [String]
    let words: FactWords
    /// 값을 매긴 단위(「한 잔에 5천 원」의 잔) — 다른 단위로 센 것(「빵 두 개」)은 그 값의 개수가 아니다.
    var unit: String?
    /// 값을 매긴 물건(「커피 한 잔에 5천 원」의 커피) — 다시 말해도 딴 물건이 아니다.
    var thingName: String?

    init(_ rest: String, words: FactWords, unit: String? = nil, thingName: String? = nil) {
        (self.unit, self.thingName) = (unit, thingName)
        let glued = Rx.first(rest, words.patterns.bundle).map { rest.replacingCharacters(in: $0.range, with: rest[$0.range].filter { !$0.isWhitespace }) } ?? rest
        said = Array(Self.clause(Array(glued)).split(whereSeparator: \.isWhitespace).lazy.map { String($0).trimmingCharacters(in: .punctuationCharacters) }.filter { !$0.isEmpty }.prefix(Self.reach * 3))
        self.words = words
    }

    /// 남이 센 수(「형은 두 잔」) 뒤에서 내가 그 물건을 따로 셌으면(「나는 커피 한 잔」) 내 수다. 먼저 센 것에 그 물건을 이어 붙였으면(「점심 두 개랑 커피 한 잔」) 갈린다.
    private func recounted(_ at: Int) -> Pieces? {
        guard let thingName, !said[..<at].contains(where: { $0.hasPrefix(thingName) }) else { return nil }
        for j in said.indices.dropFirst(at + 1) where said[j] == thingName {
            guard let found = count(from: j + 1), found.at <= j + 2 else { continue }
            if j == at + 1, words.people.with.contains(where: said[at].hasSuffix) { return .unclear }
            // 「두 잔 샀고 커피 한 잔 더 샀다」 — 더 산 것까지 합쳐야 한다(「커피 한 잔은 더 뜨거웠다」는 산 말이 아니다)
            if said.indices.contains(found.at + 1), Rx.has(said[found.at + 1], words.patterns.more), !said.indices.contains(found.at + 2) || Rx.has(said[found.at + 2], words.patterns.addedBuy) { return .unclear }
            let isOthers = said[..<at].contains { PeopleReader.subjectWord($0, words.people) != nil }
            // 「나는 커피 한 잔 · 커피 한 잔은 내가」
            let isMine = said[max(0, j - 2)..<min(said.count, found.at + 3)].contains { Rx.has($0, words.patterns.meDoer) }
            return isOthers && isMine ? found.pieces : nil
        }
        return nil
    }

    /// `i` 번째 낱말의 행사를 쓰지 않았다고 말했나 — 붙여 쓴 말(「1+1안줘서」)까지 본다.
    private func isUnused(_ i: Int) -> Bool {
        guard let r = Rx.first(said[i], words.patterns.bundle) else { return false }
        let tail = String(said[i][r.range.upperBound...])
        return ([tail] + said[(i + 1)...].prefix(Self.few)).contains { Rx.has($0, words.patterns.bundleOff) }
    }

    /// 첫 쉼표 앞까지 — 세 자리마다 찍은 쉼표(「1,000개」)는 마디를 끊지 않는다.
    private static func clause(_ c: [Character]) -> ArraySlice<Character> {
        func isDigit(_ i: Int) -> Bool { c.indices.contains(i) && NumeralLetters.isArabic(c[i]) }
        return c[..<(c.indices.first { c[$0] == "," && !(isDigit($0 - 1) && isDigit($0 + 1)) } ?? c.endIndex)]
    }

    func read() -> Pieces {
        guard let found = count(from: 0) else { return .none }
        if let pieces = recounted(found.at) { return pieces }
        // 「3개 2+1로 샀다」 — 몇 개 값을 냈는지 갈린다. 「커피 두 잔이랑 1+1 과자」의 덤은 딴 물건의 것이고, 「한 봉지 9천 원 1+1」은 하나의 값이다
        // 「1+1 쿠폰 없이 샀다」 — 쓰지 않은 행사다
        guard let bundle = said.firstIndex(where: { Rx.has($0, words.patterns.bundle) }), !isUnused(bundle) else { return found.pieces }
        // 「한 봉지 8,900원 1+1 행사라 두 봉지」 — 하나를 사면 하나를 더 준다
        guard bundle < found.at || bundle == found.at + 1 && !Rx.has(said[found.at], words.patterns.besides) else { return found.pieces }
        return said[bundle].hasPrefix(Self.oneFree) && found.pieces == .count(2) ? .count(1) : .unclear
    }

    /// 처음 말한 개수와 그 단위가 선 낱말의 자리 — 여럿 가운데 고른 것이면(「다섯 개 중 두 개 · 세 개 중 하나」) 고른 개수다.
    private func count(from: Int) -> (pieces: Pieces, at: Int)? {
        for k in from..<max(from, min(said.count, from + Self.reach + 2)) {
            if let head = pieceHead(said[k], k) {
                if isOthers(k, head) { return (.unclear, k) }
                let found = !head.isEmpty ? pieces(head, k) : k > 0 && !Rx.has(said[k - 1] + " " + said[k], words.patterns.notPiece) ? pieces(said[k - 1], k - 1) : .none
                if found != .none { return isAt(k + 1, words.patterns.amongWord) ? chosen(k + 2) : (found, k) }
            }
            // 「한 잔에 5천 원이었는데 두 개 샀다」 — 값을 이르는 풀이말은 마디를 끊지 않는다
            if Rx.has(said[k], words.patterns.clauseStop), !(k == 0 && Rx.has(said[k], words.patterns.pieceLead)) { return nil }
        }
        return nil
    }

    /// 여럿 가운데 고른 개수 — 「두 개 빼고」는 고른 것이 아니다.
    private func chosen(_ from: Int) -> (pieces: Pieces, at: Int) {
        if isAt(from, words.patterns.oneOf) { return (isAt(from + 1, words.patterns.butWord) ? .unclear : .count(1), from) }
        guard let found = count(from: from), !isAt(found.at + 1, words.patterns.butWord) else { return (.unclear, from) }
        return found
    }

    /// 딴 물건을 센 수인가(「커피 한 잔에 5천 원인데 맥주 두 잔이랑 커피 한 잔」의 두 잔) — 값을 매긴 물건은 뒤에서 따로 셌다.
    private func isOthers(_ k: Int, _ head: String) -> Bool {
        guard let thingName, said[(k + 1)...].contains(where: { $0.hasPrefix(thingName) }) else { return false }
        return said[..<max(0, head.isEmpty ? k - 1 : k)].contains { !isOwn($0) }
    }

    /// 값을 매긴 물건이나 값을 이르는 풀이말 · 수 · 때를 이르는 말 · 사람인가 — 딴 물건의 이름이 아니다.
    private func isOwn(_ word: String) -> Bool { word == thingName || Rx.has(word, words.patterns.pieceLead) || Rx.has(word, words.patterns.pieceAside) || number(word) != nil || PeopleReader.isPerson(word, words.people) }

    private func isAt(_ k: Int, _ pattern: String) -> Bool { k < said.count && Rx.has(said[k], pattern) }

    /// 낱말이 세는 단위로 끝나면 단위 앞의 글(「3장」 → 「3」 · 「개를」 → 빈 글).
    private func pieceHead(_ word: String, _ k: Int) -> String? {
        guard !Rx.has(word, words.patterns.notPiece), let g = Rx.groups(word, words.patterns.pieceApartWord) ?? Rx.groups(word, words.patterns.pieceWord), let found = g.last else { return nil }
        guard let unit, unit != found, !Rx.has(unit + " " + found, words.patterns.sameUnit) else { return g.count > 1 ? g[0] : "" }
        // 「한 잔에 5천 원인데 두 개 시켰다」 — 「개」는 어느 단위에나 쓴다. 딴 물건을 말했으면(「빵 두 개」) 그 물건의 개수다
        let isPlain = Rx.has(found, words.patterns.anyUnit) && said[..<max(0, g[0].isEmpty ? k - 1 : k)].allSatisfy(isOwn)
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
