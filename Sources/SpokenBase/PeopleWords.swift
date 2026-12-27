import Foundation

/// 사람을 이르는 낱말 한 벌 — 돈 · 사람을 읽는 모듈과 때를 읽는 모듈이 함께 쓴다(자원 `Resources/people.json`).
///
/// 든 것은 말하는 이도 그 배우자 · 아이도 아닌 사람을 이르는 낱말이다. 때 읽개는 빈칸을 뺀 글의 끝에 선 낱말을 맞대므로,
/// 다른 낱말의 끝이 되는 말(「판매부」 안의 「매부」 · 「경제부」 안의 「제부」)은 들지 않는다. 배우자 · 아이를 이르는 말과 대명사 · 맨 직함은 읽는 모듈이 저마다 든다.
package struct PeopleWords: Decodable, Sendable {
    package let kin: [String]

    /// 꼴에 끼우는 낱말 고름 — `{kin}` 은 긴 낱말이 먼저 선다.
    package var slots: [String: String] { ["kin": NumberWords.any(kin)] }

    /// 이 모듈의 자원 자리(번들 `muc-sdk_SpokenBase` 안).
    package static var resourceURL: URL? { Bundle.module.url(forResource: "people", withExtension: "json") }

    /// 자원에서 한 번 읽은 한 벌 — 읽지 못하면 멈춘다.
    package static let shared: PeopleWords = {
        guard let url = resourceURL else { fatalError("SpokenBase: resource people.json is missing from the module bundle") }
        do { return try JSONDecoder().decode(PeopleWords.self, from: Data(contentsOf: url)) } catch {
            fatalError("SpokenBase: resource people.json does not read: \(error)")
        }
    }()
}
