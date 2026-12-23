import Foundation
import SpokenBase

/// 사람 낱말 하나 — 토씨 · 「들」 · 높임 · 호칭을 떼고 남는 말. 문장의 자리는 보지 않는다.
extension PeopleReader {
    static func trimmed(_ word: String) -> String { word.trimmingCharacters(in: .punctuationCharacters) }

    /// 상대 토씨를 뗀 말 — 토씨가 없으면 `with` 가 nil. 「들」은 토씨가 섰거나 떼면 사람 낱말일 때만 뗀다(「아들」은 그대로다).
    static func split(_ word: String, _ w: FactWords.People) -> (base: String, with: String?) {
        // 「이랑」은 받침 뒤에만 붙는다 — 「아이랑」은 아이 + 랑이다
        func cut(_ x: String) -> (String, String)? {
            w.with.first { with in
                let rest = x.dropLast(with.count)
                return x.hasSuffix(with) && (rest.last.map { !with.hasPrefix(w.calling) || Hangul.hasFinal($0) } ?? false)
            }.map { (single(String(x.dropLast($0.count)), w, always: true), $0) }
        }
        if let (base, with) = cut(word) { return (base, with) }
        if let tail = w.after.first(where: { word.hasSuffix($0) && word.count > $0.count + 1 }), let (base, with) = cut(String(word.dropLast(tail.count))) { return (base, with) }
        return (single(word, w, always: false), nil)
    }

    static func single(_ x: String, _ w: FactWords.People, always: Bool) -> String {
        guard !isListed(x, w), x.hasSuffix(w.plural), x.count > 1 else { return x }
        let one = String(x.dropLast())
        return always || isKin(one, w) ? one : x
    }

    /// 「…님」으로 부르는 말(「팀장님 · 담임쌤」) — 「님」 홀로와 사람을 짚지 않는 말(「손님」) · 이름에 붙인 것(「민수님」)은 아니다.
    private static func isHonored(_ x: String, _ w: FactWords.People) -> Bool { x.count > 1 && endsHonored(x, w) && !w.notPerson.contains(x) && !isGivenName(String(x.dropLast()), w) }
    static func endsHonored(_ x: String, _ w: FactWords.People) -> Bool { x.last.map(w.honorific.contains) ?? false }

    static func isKin(_ x: String, _ w: FactWords.People) -> Bool { isListed(x, w) || isHonored(x, w) }

    /// 목록의 사람 낱말인가 — 앞말을 붙인 것(「큰이모」)까지.
    static func isListed(_ x: String, _ w: FactWords.People) -> Bool { w.kin.contains(core(x, w)) }

    /// 앞말을 뗀 사람 낱말(「막내딸」 → 「딸」) — 떼어서 사람 낱말이 아니면 그대로다.
    static func core(_ x: String, _ w: FactWords.People) -> String {
        if w.kin.contains(x) { return x }
        return w.kinHeads.lazy.filter(x.hasPrefix).map { String(x.dropFirst($0.count)) }.first(where: w.kin.contains) ?? x
    }

    /// 앞 이름을 부르는 호칭인가(「언니 · 선배님」).
    static func isTitle(_ x: String, _ w: FactWords.People) -> Bool {
        w.titles.contains(x) || endsHonored(x, w) && (x.count <= 2 || w.titles.contains(String(x.dropLast())))
    }

    /// 이름에 붙여 쓴 호칭을 뗀 말(「민수씨 · 수빈언니 · 지훈이형」) — 호칭이 없으면 nil.
    static func untitled(_ x: String, _ w: FactWords.People) -> String? {
        if x.hasSuffix(w.elder), isGivenName(String(x.dropLast()), w) { return String(x.dropLast()) }
        return w.attached.first { x.hasSuffix($0) && x.count >= $0.count + 2 }.map { called(String(x.dropLast($0.count)), w) }
    }

    /// 받침 뒤에 붙는 「이」를 뗀다(「지훈이」 → 「지훈」) — 받침 없는 글자 뒤의 「이」는 이름의 글자다(「김유이」).
    static func called(_ x: String, _ w: FactWords.People) -> String {
        x.count >= 3 && x.hasSuffix(w.calling) && Hangul.hasFinal(x[x.index(x.endIndex, offsetBy: -2)]) ? String(x.dropLast()) : x
    }
}
