import Foundation
import SpokenBase

// 모듈 `SpokenFacts` — 계약 갈래(플랫폼 중립 · iOS · macOS · tvOS). 모듈 지도는 `Docs/SDK.md` §2.
//   무엇       : 말한 사실 읽기 — 한국어 문장 하나에서 돈(금액 · 반복 · 들어왔나 나갔나 — `SpokenMoney`)과 사람(이름 · 관계 낱말 — `SpokenPeople`)을 읽고,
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

    /// 돈이 움직인 쪽. 닫힌 열거다(갈래를 더하면 주 판).
    public enum Direction: String, Sendable, Hashable, Codable, CaseIterable {
        /// 들어왔다(「월급을 받았다」).
        case incoming = "in"
        /// 나갔다(「3만 원 냈다」).
        case outgoing = "out"
        /// 말하지 않았다(「택시비 3만 원」) — 무엇으로 볼지는 부르는 쪽이 정한다.
        case unknown
    }

    /// 처음 말한 금액(원). 말하지 않았거나 하나로 읽히지 않으면(「몇 만 원」 · 「5, 6만 원」) nil.
    ///
    /// 「X원짜리 N개」는 곱하고(개수를 못 읽으면 nil) 치른 값을 따로 말했으면 그것을 읽는다(「3만 원짜리를 2만 원에」).
    /// 「원」 없이는 아라비아 수로 시작해 만 · 억을 말한 것만 읽는다(「월세 95만」).
    public static func amount(_ sentence: String) -> Int? { MoneyReader(sentence).read()?.value }

    /// 말한 되풀이 — 한 단위마다인 것만(「2주마다 · 두 달마다」는 nil).
    public static func cadence(_ sentence: String) -> Cadence? {
        let words = FactWords.shared
        let s = CadenceMask.hide(sentence.precomposedStringWithCanonicalMapping, words)
        return words.cadence.first { Rx.has(s, $0.pattern) }?.cadence
    }

    /// 돈이 움직인 쪽 — `amount` 가 읽은 금액의 것이다. 그 금액부터 다음 금액까지의 말이 먼저이고, 없으면 그 문장, 그래도 없으면 글 전체에서 본다. 한자리에 둘 다 있으면 나간 말이 이긴다.
    /// 가까운 사람이 준 돈(「엄마가 5만 원 줬다」)은 들어온 돈이다.
    public static func direction(_ sentence: String) -> Direction {
        let reader = MoneyReader(sentence)
        guard let about = reader.read()?.about else { return judge(String(reader.c)) ?? .unknown }
        let whole = reader.sentence(about.lowerBound), p = FactWords.shared.patterns
        if Rx.has(String(reader.c[about]), p.given), Rx.has(String(reader.c[whole.lowerBound..<about.lowerBound]), p.giver) { return .incoming }
        return [about, whole, 0..<reader.c.count].lazy.compactMap { judge(String(reader.c[$0])) }.first ?? .unknown
    }

    private static func judge(_ s: String) -> Direction? {
        let p = FactWords.shared.patterns
        if Rx.has(s, p.outgoing) { return .outgoing }
        return Rx.has(s, p.incoming) ? .incoming : nil
    }
}

/// 둘 이상을 단위로 센 되풀이(「2주마다」)를 가린다 — 하나를 센 것(「한 달마다」)은 그대로 둔다.
enum CadenceMask {
    static func hide(_ s: String, _ words: FactWords) -> String {
        var out = s
        for r in Rx.all(s, words.patterns.countedEvery).reversed() {
            guard let n = Rx.groups(String(s[r]), words.patterns.countedEvery)?.first, (Int(n) ?? NumberWords.shared.native(n)) != 1 else { continue }
            out.replaceSubrange(r, with: " ")
        }
        return out
    }
}
