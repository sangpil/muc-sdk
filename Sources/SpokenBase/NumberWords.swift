import Foundation

// 모듈 `SpokenBase` — 계약 갈래(플랫폼 중립). 모듈 지도는 `Docs/SDK.md` §2.
//   무엇       : 말을 읽는 모듈들이 함께 쓰는 밑 — 수 낱말 표(`NumberWords` — 자원 `Resources/numbers.json`) · 수 글자를 쌓는 손(`NumeralStack`) · 사람 낱말 표(`PeopleWords` — 자원 `Resources/people.json`) · 꼴의 끼움(`WordPatterns`) · 정규식 손(`Rx`) · 한글 음절(`Hangul`) · 언어 → 읽개 등록부의 꼴(`LanguageReaders`).
//   누가 부르나 : 이 SDK 의 말 읽는 모듈뿐이다. 제품이 아니다 — 그 모듈을 물면 자원 번들(`muc-sdk_SpokenBase`)이 함께 실린다.
//   시작점     : 없음(공개 이름 0 — 모두 package 접근)
//   지키는 것   : 수 낱말(「한 · 스무 · 십 · 만 · 한두」)의 값은 이 표에서만 온다(어느 낱말이 어느 단위 앞에 서는지는 무는 모듈의 꼴이 고른다) · 두 읽개가 함께 쓰는 사람 낱말은 `people.json` 한 곳에 더한다 · 언어 표지는 `ModelWords` 의 규칙으로 읽는다 · 주석 밖 코드에 ASCII 밖 글자 0(게이트 `qa-sdk-build` ⑩).

/// 수 낱말 한 벌 — 세는 말(우리말 수) · 한자어 수 · 자리 · 어림수.
package struct NumberWords: Decodable, Sendable {
    /// 단위 앞에 서는 우리말 수(「한 · 석 · 열」).
    package let nativeCount: [String: Int]
    /// 우리말 수의 한 자리(「하나 · 한」).
    package let nativeOnes: [String: Int]
    /// 우리말 수의 열 자리(「열 · 스물 · 스무」).
    package let nativeTens: [String: Int]
    /// 한자어 수의 한 글자(「일 … 구 · 십」).
    package let sinoCount: [String: Int]
    /// 한 묶음 안의 자리(「십 · 백 · 천」).
    package let sinoPlaces: [String: Int]
    /// 네 자리씩 끊는 묶음(「만 · 억 · 조」).
    package let sinoGroups: [String: Int]
    /// 어림수 낱말의 작은 수와 큰 수.
    package let approxCounts: [String: [Int]]

    /// 세는 말 → 수(1 이상) — 한 낱말(「한 · 열」)과 열 자리 + 한 자리(「열두 · 서른한」). 그 밖은 nil.
    package func native(_ word: String) -> Int? {
        if let n = nativeCount[word] ?? nativeOnes[word] ?? nativeTens[word] { return n }
        guard let (head, tens) = nativeTens.filter({ word.hasPrefix($0.key) }).max(by: { $0.key.count < $1.key.count }) else { return nil }
        let rest = String(word.dropFirst(head.count))
        return (nativeOnes[rest] ?? nativeCount[rest]).flatMap { $0 < 10 ? tens + $0 : nil }
    }

    /// 꼴에 끼우는 낱말 고름 — `{nativeCount}` 는 단위 앞의 우리말 수 · `{nativeTens}` 는 그 열 자리 · `{approx}` 는 어림수. 긴 낱말이 먼저 선다.
    package var slots: [String: String] {
        ["nativeCount": Self.any(nativeCount.keys), "nativeTens": Self.any(nativeTens.keys), "approx": Self.any(approxCounts.keys)]
    }

    /// 낱말 여럿 가운데 하나 — 긴 낱말이 먼저 선다.
    package static func any(_ words: some Sequence<String>) -> String {
        "(?:" + words.sorted { ($1.count, $0) < ($0.count, $1) }.joined(separator: "|") + ")"
    }

    /// 이 모듈의 자원 자리(번들 `muc-sdk_SpokenBase` 안).
    package static var resourceURL: URL? { Bundle.module.url(forResource: "numbers", withExtension: "json") }

    /// 자원에서 한 번 읽은 한 벌 — 읽지 못하면 멈춘다(낱말 없이 읽은 답은 조용히 틀린다).
    package static let shared: NumberWords = {
        guard let url = resourceURL else { fatalError("SpokenBase: resource numbers.json is missing from the module bundle") }
        do { return try JSONDecoder().decode(NumberWords.self, from: Data(contentsOf: url)) } catch {
            fatalError("SpokenBase: resource numbers.json does not read: \(error)")
        }
    }()
}
