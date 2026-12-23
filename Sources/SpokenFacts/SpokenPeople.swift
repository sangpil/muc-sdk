import Foundation
import SpokenBase

/// 문장 하나가 말한 사람 — 이름과 사람 낱말(「이모 · 팀장님」).
public enum SpokenPeople {
    /// 말한 차례대로 · 겹치지 않게. 조사 · 호칭을 뗀 이름이다(「지훈이랑」 → 「지훈」 · 「수빈 언니」 → 「수빈」) — 이름이 없으면 사람 낱말 그대로.
    ///
    /// 토씨로 가르는 규칙이라, 상대 토씨(랑 · 와 · 한테 …)가 붙은 사물은 사람으로 읽힐 수 있고 받침 없는 이름에 임자 토씨만 붙은 것(「민지가 왔다」)은 읽지 않는다(「지훈이가」는 읽는다).
    public static func names(_ sentence: String) -> [String] { PeopleReader(sentence).read().names }

    /// 모델이 낸 이름을 문장과 맞댄다 — 조사 · 호칭을 떼고, 문장이 사람으로 말한 것만 남기고, 규칙이 읽은 이름과 겹치면 규칙의 이름으로 바꾼다. 규칙만 읽은 사람은 뒤에 붙는다.
    public static func names(_ sentence: String, model: [String]) -> [String] {
        let reader = PeopleReader(sentence), read = reader.read()
        return (model.compactMap { reader.own(PeopleReader.clean($0), among: read) } + read.names).reduce(into: []) { if !$0.contains($1) { $0.append($1) } }
    }

    /// 낱말 하나가 대는 사람 낱말(「친구랑」 → 「친구」 · 「박팀장님」 → 「박팀장님」) — 상대 토씨와 「들」만 떼고 본다. 사람 낱말이 아니면 nil.
    public static func kin(_ word: String) -> String? {
        let w = FactWords.shared.people, base = PeopleReader.split(PeopleReader.trimmed(word.precomposedStringWithCanonicalMapping), w).base
        return PeopleReader.isKin(base, w) && !base.contains(where: \.isWhitespace) ? base : nil
    }
}
