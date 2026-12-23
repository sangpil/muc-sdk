import Foundation
import SpokenBase

// 모듈 `SpokenFacts` — 계약 갈래(플랫폼 중립 · iOS · macOS · tvOS). 모듈 지도는 `Docs/SDK.md` §2.
//   무엇       : 말한 사실 읽기 — 한국어 문장 하나에서 돈(금액 · 반복 · 들어왔나 나갔나 · 내 돈인가 — `SpokenMoney`)과 사람(이름 · 사람 낱말 — `SpokenPeople`)을 읽고,
//                 수 낱말 하나를 수로 바꾼다(`SpokenNumber`). 모델 없이 · 결정적.
//   누가 부르나 : 엔진의 데이터 도구(문장에서 레코드 뽑기) · 프로젝트의 앱(기록 입력의 돈 · 사람 칸 · 말로 적은 수).
//   지키는 것   : 낱말 · 꼴은 모듈 자원 `Resources/words.json` 한 파일에, 수 낱말은 `SpokenBase` 의 표에만 산다(주석 밖 코드에 ASCII 밖 글자 0 — 게이트 `qa-sdk-build` ⑩) ·
//                 원문의 띄어쓰기를 지우지 않는다 · 하나로 읽히지 않으면 지어내지 않고 비운다.
//   시작점     : `SpokenMoney` · `SpokenPeople` · `SpokenNumber`
//
// 말한 때는 이웃 모듈 `SpokenTime` 의 몫이다 — 두 모듈은 서로를 물지 않는다.
// 자원 번들(`muc-sdk_SpokenFacts` · `muc-sdk_SpokenBase`)은 이 모듈과 함께 실려야 한다 — 빠지면 첫 읽기에서 멈춘다.

/// 문장 하나가 말한 돈. 원(₩)만 읽는다.
public enum SpokenMoney {
    /// 되풀이 — 말하지 않았으면 nil. 원문 글(`rawValue`)은 앱의 저장 낱말과 같다. 닫힌 열거다(갈래를 더하면 주 판).
    public enum Cadence: String, Sendable, Hashable, Codable, CaseIterable { case daily, weekly, monthly, yearly }

    /// 돈이 움직인 쪽 — 나를 기준으로 한다. 닫힌 열거다(갈래를 더하면 주 판).
    public enum Direction: String, Sendable, Hashable, Codable, CaseIterable {
        /// 나에게 들어왔다(「월급을 받았다」 · 「이모가 5만 원 줬다」).
        case incoming = "in"
        /// 나에게서 나갔다(「3만 원 냈다」 · 「친구한테 3만 원 빌려줬다」).
        case outgoing = "out"
        /// 말하지 않았거나(「택시비 3만 원」) 내 돈이 아니다(「형이 저녁값 3만 원 냈다」) — 둘은 `isMine` 이 가른다. 무엇으로 볼지는 부르는 쪽이 정한다.
        case unknown
    }

    /// 내가 실제로 치르거나 받은 금액(원). 말하지 않았거나 하나로 읽히지 않으면(「몇 만 원」 · 「5, 6만 원」 · 「3만 원인가 4만 원인가」) nil — 틀린 값을 내느니 비운다.
    ///
    /// 금액마다 글에서 맡은 뜻을 먼저 정하고, 처음 말한 일의 금액들에서 이 차례로 고른다: 제 몫(「셋이 나눠서 만 원씩 냈다」 = 10,000) → 벌여 말한 것을 합한 값 → 치르거나 받은 값(「3만 원짜리를 2만 원에 샀다」 = 20,000)
    /// → 부르는 값에서 깎은 몫을 뺀 값(「3만 원인데 5천 원 깎아 줬다」 = 25,000) → 하나의 값에 물건 · 사람 · 번 · 날 · 달의 수를 곱한 값(「5천원짜리 양말 두 켤레」 = 10,000 · 「엄마 아빠 용돈 10만 원씩 드렸다」 = 200,000) → 처음 말한 금액. 제 몫을 말하지 않으면 나누지 않는다(「친구랑 6만 원 나눠 냈다」 = 60,000).
    ///
    /// 남의 돈과 값만 들은 글도 말한 금액을 낸다 — 내 돈인지는 `isMine` 이 가른다.
    /// 「원」 없이는 만 · 억을 말한 아라비아 수(「월세 95만」)와, 앞이 돈 이름이거나 바로 뒤에서 돈이 움직이는 한글 수(「저녁값 삼만오천 냄」)만 읽는다 — 「원」을 단 금액이 함께 있으면 돈인 것이 뚜렷한 것만이다.
    /// 만으로 말한 값을 흥정한 수는 만을 뺀 값이다(「45만에 올라온 거 40으로 네고해서 샀다」 = 400,000). 부호는 읽지 않는다(「-3만 원」 = 30,000).
    public static func amount(_ sentence: String) -> Int? { MoneyReader(sentence).amount() }

    /// 말한 되풀이 — 한 단위마다인 것만(「2주마다 · 두 달마다」는 nil). `amount` 가 센 달을 모두 합한 값이면(「한 달에 3만 원씩 여섯 달 냈다」 = 180,000) 그 값은 되풀이되지 않으므로 nil 이다.
    public static func cadence(_ sentence: String) -> Cadence? {
        let words = FactWords.shared
        let s = CadenceMask.hide(sentence.precomposedStringWithCanonicalMapping, words)
        guard let every = words.cadence.first(where: { Rx.has(s, $0.pattern) })?.cadence else { return nil }
        return MoneyReader(sentence).isOverPeriods() ? nil : every
    }

    /// 돈이 움직인 쪽 — `amount` 가 읽은 금액의 것이고, 나를 기준으로 한다. 일을 한 사람을 말하지 않았으면 내가 한 일이다.
    /// 남이 나에게 준 돈(「이모가 5만 원 줬다」)과 빌리거나 돌려받은 돈은 들어온 돈이고, 빌려주거나 갚은 돈은 나간 돈이다. 남끼리 주고받은 돈(「이모가 5만 원을 조카한테 줬다」)과 남이 치른 돈은 `unknown` 이다.
    ///
    /// 금액을 여는 말(「받은 돈은 3만 원인데」)이 먼저이고, 없으면 그 금액부터 다음 금액까지의 말 → 같은 일의 다른 금액 → 그 문장의 나머지 → 벌여 말한 다음 금액의 풀이말(「3만 원과 5천 원을 냈다」) → 글의 나머지에서 본다. 다른 일의 금액을 말하는 자리는 보지 않는다.
    /// 한자리에 일이 둘이면 먼저 말한 일이 정하되, 마음만 먹은 일은 뒤에 한 일에 자리를 내준다(「고민하다가 3만 원에 샀다」는 나간 돈이다).
    public static func direction(_ sentence: String) -> Direction { MoneyReader(sentence).movement().direction }

    /// `amount` 가 읽은 금액이 내 돈인가 — 남의 돈이거나(「이모가 5만 원을 조카한테 줬다」 · 「형이 저녁값 3만 원 냈다」) 움직이지 않은 돈이라고(「그 가방 50만 원이래」 · 「5만 원이라 안 샀다」 · 「통장에 12만 원 남았다」) 글에 드러날 때만 false 다.
    /// 모르면 true 다 — 「택시비 3만 원」은 방향만 `unknown` 인 내 돈이다. false 면 `direction` 은 늘 `unknown` 이다. 금액이 없는 글에서는 글 전체의 일을 읽은 값이라 쓰지 않는다.
    public static func isMine(_ sentence: String) -> Bool { MoneyReader(sentence).movement().isMine }
}

/// 둘 이상을 단위로 센 되풀이(「2주마다」)를 가린다 — 하나를 센 것(「한 달마다」)은 그대로 둔다.
enum CadenceMask {
    static func hide(_ s: String, _ words: FactWords) -> String {
        var out = "", at = s.startIndex
        for r in Rx.all(s, words.patterns.countedEvery) {
            guard let n = Rx.groups(String(s[r]), words.patterns.countedEvery)?.first, (Int(n) ?? NumberWords.shared.native(Rx.strip(n))) != 1 else { continue }
            out += s[at..<r.lowerBound] + " "
            at = r.upperBound
        }
        return out + s[at...]
    }
}
