import Foundation
import SpokenBase

/// 문장 하나가 말한 사람 — 이름과 사람 낱말(「이모 · 팀장님」).
public enum SpokenPeople {
    /// 말한 차례대로 · 겹치지 않게. 조사 · 호칭을 뗀 이름이다(「지훈이랑」 → 「지훈」 · 「수빈 언니」 → 「수빈」) — 이름이 없으면 사람 낱말 그대로.
    /// 벌여 말한 이름은 모두 낸다(「민수 지원 서연 셋이 만났다」). 사람인지 뚜렷하지 않은 것은 내지 않고 뚜렷한 것만 낸다.
    ///
    /// 흔한 이름은 토씨가 없어도 읽고(「민지 만났다」 · 「민지가 왔다」), 그 밖의 이름은 사람이 서는 자리(상대 토씨 · 호칭 · 「이」를 붙여 부름 · 쉼표로 벌이고 그 수를 말함)에서 읽는다 — 자원이 모르는 받침 없는 이름에 임자 토씨만 붙은 것(「로하가 왔다」)은 읽지 않는다.
    /// 「랑 · 와 · 과 · 하고」는 사물과 일에도 붙어(「냉면과 만두」 · 「주유하고 왔다」), 흔한 이름이 아닌 말은 곁에 사람이라는 근거가 있을 때만 읽는다. 받는 이의 토씨가 붙은 사물(「화분한테 물 줬다」)은 사람으로 읽힐 수 있다.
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
