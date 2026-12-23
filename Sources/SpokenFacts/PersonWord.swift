import Foundation
import SpokenBase

/// 낱말 하나만 보고 사람을 가리는 손 — 돈을 준 사람과 벌여 말한 이름을 같은 눈으로 본다.
extension PeopleReader {
    /// 흔한 이름인가(「민수 · 김민수」) — 토씨나 호칭이 없어도 사람인 것이 뚜렷하다. 보통 낱말에 뒤끝이 붙은 말(「현재형 · 공유하는」)과 꼴이 같은 이름(「김지형」)은 뚜렷하지 않다.
    static func isGivenName(_ x: String, _ w: FactWords.People) -> Bool {
        x.count == 2 ? !w.notName.contains(x) && isGiven(x[...], w) : hasGivenName(x, w) && !(x.last.map(w.wordEnds.contains) ?? true)
    }

    /// 성에 흔한 이름을 이은 꼴인가(「김민수 · 김지혜 · 김지형」) — 사람인 것이 뚜렷한 자리(「김지형이랑」)에서 본다.
    static func hasGivenName(_ x: String, _ w: FactWords.People) -> Bool {
        guard x.count == 3, x.first.map(w.surnames.contains) ?? false, !w.notName.contains(x) else { return false }
        // 「변경은 · 고정은」 — 받침 뒤의 「은」은 토씨이기 쉽다
        if w.after.first.map(x.hasSuffix) ?? false, x.dropLast().last.map(Hangul.hasFinal) ?? false { return false }
        return isGiven(x.dropFirst(), w) || w.namesToo.contains(String(x.dropFirst()))
    }

    private static func isGiven(_ x: Substring, _ w: FactWords.People) -> Bool { x.first.flatMap { w.givenNames[String($0)] }.map { $0.contains(x.last ?? " ") } ?? false }

    /// 성에 직함을 붙인 말인가(「김대리 · 박과장」).
    static func isRanked(_ x: String, _ w: FactWords.People) -> Bool {
        x.count == 3 && x.first.map(w.surnames.contains) ?? false && w.ranks.contains(String(x.dropFirst())) && !w.notPerson.contains(x)
    }

    /// 토씨를 뗀 말이 대는 사람 — 사람 낱말 · 흔한 이름 · 직함 · 호칭을 붙인 이름. 사람인 것이 뚜렷하지 않으면 nil.
    static func person(_ base: String, _ w: FactWords.People) -> String? {
        let one = single(base, w, always: false), n = called(base, w)
        if isKin(one, w), !w.bareKinOnly.contains(one) { return one }
        // 「지은이가」 — 「이」를 붙여 불렀으면 낱말이기도 한 이름도 이름이다
        if isGivenName(n, w) || n != base && w.namesToo.contains(n) { return n }
        if w.ranks.contains(one) || isRanked(one, w) { return one }
        return untitled(base, w).flatMap { isGivenName($0, w) || hasGivenName($0, w) ? $0 : nil }
    }

    /// 임자로 선 사람(「엄마가 · 지훈이가 · 민수는」).
    static func subject(_ word: String, _ w: FactWords.People) -> String? {
        w.subject.lazy.filter { word.hasSuffix($0) && word.count > $0.count }.compactMap { person(String(word.dropLast($0.count)), w) }.first
    }

    /// 사람을 이르는 낱말인가 — 토씨가 붙었어도 본다.
    static func isPerson(_ word: String, _ w: FactWords.People) -> Bool { person(split(word, w).base, w) != nil || subject(word, w) != nil }

    // ── 토씨 없이 선 이름

    /// 흔한 이름 — 맨몸이거나(「민지 만났다 · 준호 부부랑」) 토씨가 붙었다(「민지가 · 지훈을 · 김대리는」). 가게의 이름(「수진 헤어」)과 다른 사람을 꾸미는 이름(「민수 엄마」)은 아니다.
    func given(_ i: Int) -> String? {
        let text = said[i].text, n = Self.called(text, w)
        let next = goesOn(i) ? said[i + 1].text : ""
        if Self.isGivenName(n, w) { return Rx.has(next, p.couple) || !Rx.has(next, p.shop) && (next.isEmpty || kin(at: i + 1) == nil) ? n : nil }
        if w.namesToo.contains(n), Rx.has(next, p.ownEvent) { return n }
        if let n = w.caseOpen.first, text.hasSuffix(n), w.namesToo.contains(String(text.dropLast(n.count))), pays(i) { return String(text.dropLast(n.count)) }
        // 「준서야 생일 축하해 · 지훈아」
        if let last = text.last, let k = w.vocative.firstIndex(of: last), let end = text.dropLast().last, Hangul.hasFinal(end) == (k == w.vocative.startIndex), Self.isGivenName(String(text.dropLast()), w) { return String(text.dropLast()) }
        // 「영숙이 엄마」의 영숙은 엄마를 꾸민다
        if n != text, goesOn(i), kin(at: i + 1) != nil { return nil }
        // 「민지네 분식」은 가게다 — 「네」가 붙은 이름은 여기서 보지 않는다
        return w.case.lazy.filter { $0 != w.household && text.hasSuffix($0) }.map { Self.called(String(text.dropLast($0.count)), w) }.first { Self.isGivenName($0, w) || Self.isRanked($0, w) }
    }

    /// 돈을 치른 임자인가(「지수가 먼저 계산해서」) — 낱말이기도 한 이름을 가린다(「지수가 올랐다」).
    private func pays(_ i: Int) -> Bool {
        var j = i
        while goesOn(j), j < i + 4 {
            j += 1
            if Rx.has(said[j].text, p.pays) { return true }
            if Rx.has(said[j].text, p.closes) { return false }
        }
        return false
    }

    /// 사람들과 벌여 말한 직함과 덜 흔한 이름(「팀장 과장 대리 다 휴가」 · 「다현 채령 류진이랑」) — 혼자 선 것은 사람인지 알 수 없어 읽지 않는다.
    /// 낱말이기도 한 이름은 뚜렷한 사람들 사이에 섰거나 쉼표로 이었거나 벌인 끝이 뚜렷할 때만이다(「민수 지원 서연 · 민수 서연 지원 셋이」 — 「민수 서연 지원 받아서」는 둘이다).
    func rows(_ found: [Int: String]) -> [Int: String] {
        var out: [Int: String] = [:], i = 0
        while i < said.count {
            var row: [(at: Int, name: String, sure: Int)] = [], j = i
            while j < said.count {
                if !row.isEmpty, w.links.contains(said[j].text) { j += 1 }
                guard j < said.count, let one = found[j].map({ ($0, 2) }) ?? bare(j) else { break }
                row.append((j, one.0, one.1))
                j += 1
                if !lists(j - 1) { break }
            }
            if row.filter({ $0.sure == 2 }).count >= 2 {
                while let last = row.last, last.sure == 0 || last.sure == 1 && !said[last.at - 1].comma && !endsRow(last.at) { row.removeLast() }
                while let first = row.first, first.sure == 0 || first.sure == 1 && !said[first.at].comma { row.removeFirst() }
                for r in row where found[r.at] == nil { out[r.at] = r.name }
            }
            i = max(j, i + 1)
        }
        return out
    }

    /// 벌여 말한 끝이 뚜렷한가 — 문장이 끝났거나 사람의 수나 사람과 하는 일이 바로 뒤에 섰다.
    private func endsRow(_ i: Int) -> Bool { !goesOn(i) || [p.counted, p.social].contains { Rx.has(said[i + 1].text, $0) } }

    /// 토씨 없이 선 이름이나 직함과 그 뚜렷함 — 2 뚜렷함 · 1 낱말이기도 한 이름 · 0 이름의 꼴만(「다현 채령 류진이랑」의 채령). 사람 낱말을 꾸미는 이름(「순자 할머니」 · 「민수 엄마」)은 딴 사람이 아니다.
    private func bare(_ i: Int) -> (String, Int)? {
        let text = said[i].text, n = Self.called(text, w)
        if w.ranks.contains(text) || Self.isRanked(text, w) { return (text, 2) }
        if goesOn(i), kin(at: i + 1) != nil { return nil }
        // 「현수네랑 민경이네」
        if text.hasSuffix(w.household), i > 0, Self.split(said[i - 1].text, w).base.hasSuffix(w.household) {
            let one = Self.called(String(text.dropLast()), w)
            return Self.isGivenName(one, w) ? (one, 2) : nil
        }
        if Self.isGivenName(n, w) { return (n, 2) }
        // 「지원이랑 수정이 만나서」 — 사람 뒤에 「이」를 붙여 불렀다
        if w.namesToo.contains(n) { return (n, n != text && i > 0 && Self.split(said[i - 1].text, w).with != nil ? 2 : 1) }
        return isLikelyName(n) && Self.split(text, w).with == nil ? (n, 0) : nil
    }

    /// 다음 낱말과 벌여 놓은 낱말인가 — 쉼표나 상대 토씨로 이었거나 맨몸이다. 임자 · 부림 토씨가 붙은 말(「엄마가 지은 밥」)은 벌이지 않는다.
    private func lists(_ i: Int) -> Bool {
        let text = said[i].text
        if said[i].stop { return false }
        return said[i].comma || Self.split(text, w).with != nil || Self.person(text, w) != nil || w.namesToo.contains(Self.called(text, w)) || isLikelyName(Self.called(text, w))
    }

    /// 마지막으로 말한 받는 이들의 수(「세라, 미주, 종현이한테」 = 3) — 받는 이를 말하지 않았으면 nil.
    func handed() -> Int? {
        guard let last = said.indices.last(where: { Rx.has(said[$0].text, p.toWhom) }) else { return nil }
        let n = row(endingAt: last)
        return n > 0 ? n : nil
    }

    /// 글의 끝에 벌여 말한 사람의 수(「태호, 준기, 성훈」 = 3) — 끝이 사람이 아니면 0.
    func lastRow() -> Int { said.isEmpty ? 0 : row(endingAt: said.count - 1) }

    private func row(endingAt last: Int) -> Int {
        let names = people()
        guard names[last] != nil else { return 0 }
        var n = 1, i = last - 1
        while i >= 0, names[i] != nil, lists(i) { (n, i) = (n + 1, i - 1) }
        return n
    }
}
