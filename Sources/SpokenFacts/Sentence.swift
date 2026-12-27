import Foundation
import SpokenBase

/// 글자의 차례로 본 문장 — 돈과 사람을 읽는 두 손이 같은 자리에서 문장을 끊는다.
enum Sentence {
    /// 문장이 끝나는 글자인가 — 마침표 · 느낌표 · 물음표 · 줄바꿈. 소수점은 문장을 끊지 않는다.
    static func ends(_ c: [Character], _ k: Int) -> Bool {
        guard ".!?".contains(c[k]) || c[k].isNewline else { return false }
        return !(c[k] == "." && k > 0 && NumeralLetters.isArabic(c[k - 1]) && k + 1 < c.count && NumeralLetters.isArabic(c[k + 1]))
    }
}

/// 글의 낱말 하나 — 돈을 읽는 손과 사람을 읽는 손이 같은 꼴로 본다.
struct SpokenWord {
    let text: String
    /// 다음 낱말 앞에 벌여 놓는 글자가 섰다.
    var comma = false
    /// 바로 뒤에서 문장이 끝났다. 문장 안의 낱말만 거슬러 내는 손은 늘 false 다.
    var stop = false
    /// 글자의 차례로 센 자리 — 금액의 앞뒤를 보는 손만 든다.
    var range = 0..<0
}

extension [SpokenWord] {
    /// 벌여 놓은 줄을 `start` 에서 `step` 씩 거슬러 간 자리 — 뒤 낱말과 벌여 놓는 글자로 이어지고 `takes` 인 동안이다.
    /// `joins` 면 첫 낱말은 이어지지 않아도 본다. `links` 는 제 토씨로 뒤 낱말과 이어지는 낱말(「민재랑」)인가다.
    func row(from start: Int, step: Int, most: Int, joins: Bool = false, links: (String) -> Bool = { _ in false }, takes: (String) -> Bool) -> [Int] {
        var out: [Int] = [], j = start
        while indices.contains(j), out.count < most, self[j].comma && !self[j].stop || joins && out.isEmpty || links(self[j].text), takes(self[j].text) {
            out.append(j)
            j += step
        }
        return out
    }
}
