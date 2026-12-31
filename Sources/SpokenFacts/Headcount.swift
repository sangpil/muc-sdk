import Foundation
import SpokenBase

/// 말한 사람의 수가 누구를 센 것인가 — 「우리 셋이 · 민재랑 둘이」는 나를 넣었고 「민재랑 여울이 둘이 · 친구 둘이」는 남들만 셌다.
enum Headcount: Equatable {
    /// 나를 넣은 수.
    case ours(Int)
    /// 남들의 수 — `isNamed` 는 그 수만큼 이름을 대거나 딴 무리라고 말해(「다른 셋이」) 내가 들지 않은 것이 뚜렷한가(「친구 둘이」는 나를 넣어 센 것일 수도 있다).
    case theirs(Int, isNamed: Bool)

    /// `part` 의 끝에 선 수를 읽는다 — 끝이 사람의 수가 아니거나 누구를 셌는지 말하지 않았으면(「셋이」) nil.
    init?(endOf part: String, words: FactWords) {
        guard let end = Rx.all(part, words.patterns.headTold).last, end.upperBound == part.endIndex, let n = Self.count(String(part[end]), words), n > 1 else { return nil }
        let front = PeopleReader(String(part[..<end.lowerBound]), words: words)
        guard let last = front.said.last?.text else { return nil }
        func isCut(_ word: String) -> Bool { PeopleReader.split(word, words.people).with != nil }
        // 「다른 셋이 · 옆 테이블 셋이」는 내가 들지 않은 무리다
        if Rx.has(part, words.patterns.otherCrowd) {
            self = .theirs(n, isNamed: true)
            return
        }
        // 「저 두 명이 · 나머지 둘이」는 저 사람들이다 — 「민재랑 저 둘이」의 저는 나다
        if Rx.has(part, words.patterns.thoseCrowd), !(Rx.has(last, words.patterns.meCounted) && front.said.dropLast().last.map { isCut($0.text) } ?? false) {
            self = .theirs(n, isNamed: false)
            return
        }
        if Rx.has(last, words.patterns.meCounted) {
            self = .ours(n)
            return
        }
        // 「나랑 민재 둘이」 — 「나랑 친구 둘이」는 셋일 수도 있다
        if !isCut(last), front.said.dropLast().suffix(n - 1).contains(where: { Rx.has($0.text, words.patterns.withMe) }) {
            guard !PeopleReader.isKin(last, words.people) else { return nil }
            self = .ours(n)
            return
        }
        // 상대 토씨로 끊고 센 수에는 내가 든다(「민재랑 둘이」) — 이름을 댄 사람이 그 수와 꼭 같으면 그들만 센 것이다(「민재랑 지훈이랑 둘이」)
        switch front.lastRow() {
        case n: self = .theirs(n, isNamed: true)
        case ..<n where isCut(last): self = .ours(n)
        case 1: self = .theirs(n, isNamed: false)
        default: return nil
        }
    }

    /// 나를 넣어 센 수 — 뒤에 수를 다시 댔으면 같은 무리여야 하고(「우리 넷이 갔는데 둘이 · 우리 셋이 갔는데 다른 셋이 나눠 냈다」는 nil), 딴 임자(「내가 혼자 · 엄마가」)가 서지 않아야 한다.
    /// 뒤에 댄 사람은 나를 뺀 그 무리와 수가 같을 때만 그 무리다(「우리 셋이 민재랑 지수랑」 — 「우리 셋이 놀러 가서 민재랑 나눠 냈다」는 nil).
    static func ours(in part: String, words: FactWords) -> Int? {
        let all = Rx.all(part, words.patterns.headTold)
        guard let first = all.first, case .ours(let n)? = Headcount(endOf: String(part[..<first.upperBound]), words: words),
              all.dropFirst().allSatisfy({ count(String(part[$0]), words) == n && isAnew(String(part[..<$0.lowerBound]), words) }) else { return nil }
        let rest = PeopleReader(String(part[first.upperBound...]), words: words), names = rest.read().names
        guard !rest.said.contains(where: { isDoer($0.text, words) }) else { return nil }
        let others = rest.said.filter { word in
            let (base, with) = { ($0.base, $0.with) }(PeopleReader.split(word.text, words.people))
            return with != nil && (PeopleReader.personWord(base, words.people) != nil || names.contains(where: base.hasPrefix))
        }.count
        return others == 0 || others == n - 1 ? n : nil
    }

    /// 앞 마디가 끝난 자리인가 — 「우리 셋이 갔는데 (어제) 셋이」의 셋은 같은 무리고 「옆 테이블 셋이」는 아니다.
    private static func isAnew(_ front: String, _ words: FactWords) -> Bool {
        let p = words.patterns
        guard let last = front.split(whereSeparator: { !Hangul.isWord($0) }).last.map(String.init) else { return true }
        return words.adverbs.contains(last) || [p.closes, p.neutralWord, p.meCounted].contains { Rx.has(last, $0) }
    }

    /// 나 하나나 남이 임자로 선 낱말인가(「내가 · 엄마가」) — 「우리는」은 그 무리다.
    private static func isDoer(_ word: String, _ words: FactWords) -> Bool {
        Rx.has(word, words.patterns.meDoer) && !Rx.has(word, words.patterns.usDoer) || PeopleReader.subjectWord(word, words.people) != nil
    }

    private static func count(_ told: String, _ words: FactWords) -> Int? { Rx.groups(told, words.patterns.headTold)?.first { !$0.isEmpty }.flatMap(RoleReader.count) }
}
