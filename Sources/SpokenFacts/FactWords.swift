import Foundation
import SpokenBase

// 규칙 낱말 한 벌 — 모듈 자원 `Resources/words.json`(이 모듈의 낱말 · 꼴의 **정본**)을 한 번 읽어 든다.
//   꼴 안의 `{이름}` 은 같은 `patterns` 의 다른 꼴이나 수 낱말 표(`NumberWords.slots`)의 고름으로 바꿔 끼운다.
//   읽기가 실패하면 그 자리에서 멈춘다 — 낱말 없이 읽은 답은 조용히 틀린다.
//   표는 참조로 든다 — 값이면 꼴 하나를 짚을 때마다 글자 백여 개의 표가 통째로 복사된다.

final class FactWords: Decodable, Sendable {
    /// 이름 붙은 꼴 — 칸 이름이 곧 JSON 의 키다(빠진 키는 읽기 실패 · 남는 키는 시험이 잡는다).
    final class Patterns: Decodable, Sendable {
        let end, particle, unitEnd, nativeOne, native, number, numberEnd, numberTail, numberedNoun: String
        let vagueLead, rangeLead, rangeTail, wanting, wonWord, wonNoun, notMoney, otherUnit, unitAlone, countLead, costNoun, costLead, moneyLead, tagged, jointly, listed, besides: String
        let tag, paid, settled, used, resold, adjusted, half, piece, pieceApart, pieceWord, pieceApartWord, notPiece, countedNoun, vagueCount, clauseStop: String
        let countedEvery, each, wonAhead: String
        let paidOut, outgoing, moneyNoun, gained, incoming, me, near, giver, giverToOther, givenBy, given, toOther, linked: String
        let hangulName, notWord, notGiven, comeVerb, doingNext, alike, social, loneLead, kinTail, role, roleIs, titleIs, ownEvent, home: String
    }
    struct Every: Decodable, Sendable { let cadence: SpokenMoney.Cadence; let pattern: String }
    final class People: Decodable, Sendable {
        let kin: Set<String>
        /// 사람 낱말 앞에 붙어 한 낱말이 되는 말(「큰이모 · 막내딸 · 친언니」).
        let kinHeads: [String]
        /// 풀이말의 임자로 서면 다른 뜻이 흔한 사람 낱말(「동기」) — 상대 토씨나 맨몸일 때만 사람이다.
        let bareKinOnly: Set<String>
        /// 다른 사람 낱말과 이어 서면 저 하나가 사람인 말(「사촌 언니 · 아빠 친구」).
        let aside: Set<String>
        /// 바로 뒤의 이름을 부르는 사람 낱말(「조카 민지」) — 「아빠 민지랑」은 두 사람이다.
        let introducers: Set<String>
        /// 앞 이름을 부르는 호칭(「수빈 언니」).
        let titles: Set<String>
        /// 이름에 붙여 쓰는 호칭(「민수씨 · 수빈언니 · 지훈이형」).
        let attached: [String]
        let honorific, mister, plural, calling, household, doing: String
        /// 벌여 놓는 말 사이의 부호.
        let list: String
        /// 말을 감싸는 부호 — 낱말을 가르지 않는다.
        let quotes: String
        /// 사물도 자주 잇는 상대 토씨(「와 · 과」).
        let joining: Set<String>
        /// 상대 토씨 — 긴 것이 먼저다.
        let with: [String]
        /// 토씨 뒤에 덧붙는 토씨(「지훈이랑은」).
        let after: [String]
        /// 사람 낱말 뒤의 토씨(「할머니가」).
        let `case`: [String]
        /// 받침 없는 말 뒤의 토씨(「지훈이가」 — 이름의 「이」 뒤).
        let caseOpen: [String]
        /// 수이기도 이름이기도 한 낱말.
        let oneOrName: String
        let notName, notPerson, modifiers, actions: Set<String>
        /// 이름의 끝 글자로 흔한 음절.
        let nameEnds: String
        /// 성씨 — 세 글자 이름은 한 글자 성으로, 네 글자 이름은 두 글자 성으로 연다.
        let surnames: String
        let longSurnames: Set<String>
    }

    let won, over, this, dayMark: String
    let patterns: Patterns
    let cadence: [Every]
    let people: People

    /// 이 모듈의 자원 자리(번들 `muc-sdk_SpokenFacts` 안).
    static var resourceURL: URL? { Bundle.module.url(forResource: "words", withExtension: "json") }

    static let shared: FactWords = {
        guard let url = resourceURL else { fatalError("SpokenFacts: resource words.json is missing from the module bundle") }
        do { return try decode(Data(contentsOf: url)) } catch {
            fatalError("SpokenFacts: resource words.json does not read: \(error)")
        }
    }()

    enum Failure: Error, Equatable { case shape(String) }

    static func decode(_ data: Data) throws -> FactWords {
        guard var object = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let raw = object["patterns"] as? [String: String] else { throw Failure.shape("patterns") }
        guard let rows = object["cadence"] as? [[String: String]] else { throw Failure.shape("cadence") }
        guard let kin = (object["people"] as? [String: Any])?["kin"] as? [String] else { throw Failure.shape("people") }
        let given = NumberWords.shared.slots.merging(["kin": NumberWords.any(kin)]) { own, _ in own }
        let expanded = try WordPatterns.expand(raw, with: given)
        object["patterns"] = expanded
        object["cadence"] = try rows.map { row in
            guard let p = row["pattern"] else { throw Failure.shape("cadence") }
            return row.merging(["pattern": try WordPatterns.fill(p, from: given.merging(expanded) { _, own in own })]) { _, new in new }
        }
        return try JSONDecoder().decode(FactWords.self, from: JSONSerialization.data(withJSONObject: object))
    }
}
