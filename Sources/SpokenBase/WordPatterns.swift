import Foundation

/// 자원의 꼴(정규식) 안 `{이름}` 을 같은 표의 다른 꼴로 바꿔 끼운다 — 정규식의 수량자(`{1,2}`)와 글자 갈래(`\\p{L}`)는 끼움이 아니다.
package enum WordPatterns {
    package enum Failure: Error, Equatable {
        case unknownSlot(String)
        case cycle(String)
    }

    /// 꼴 한 벌을 푼다. `given` 은 표 밖에서 오는 꼴(수 낱말의 고름)이다 — 같은 이름이면 표의 것이 이긴다.
    package static func expand(_ raw: [String: String], with given: [String: String] = [:]) throws -> [String: String] {
        let all = given.merging(raw) { _, own in own }
        return try raw.mapValues { try fill($0, from: all) }
    }

    private static let slot = try! NSRegularExpression(pattern: #"(?<!(?<!\\)\\[pPN])\{([A-Za-z]+)\}"#)

    package static func fill(_ pattern: String, from raw: [String: String], seen: Set<String> = []) throws -> String {
        var out = pattern
        while let m = slot.firstMatch(in: out, range: NSRange(out.startIndex..., in: out)),
              let whole = Range(m.range, in: out), let name = Range(m.range(at: 1), in: out) {
            let key = String(out[name])
            guard !seen.contains(key) else { throw Failure.cycle(key) }
            guard let inner = raw[key] else { throw Failure.unknownSlot(key) }
            out.replaceSubrange(whole, with: try fill(inner, from: raw, seen: seen.union([key])))
        }
        return out
    }
}
