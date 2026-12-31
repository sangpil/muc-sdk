import Foundation
import SpokenBase

// 낱말의 자리 — 때 낱말은 원문의 낱말 경계에서 시작하고 끝난다. 뒤의 손은 빈칸을 뺀 글에서 낱말을 찾으므로, 이웃한 두 낱말에 걸쳐 생긴 때 낱말
//   (「이번 주문 · 올 해변 · 내 일 · 강아지 지난달 · 바쁘다 다음 주」)과 다른 낱말 속에 든 때 낱말(「국내일주 · 언어제한 · 제작년도」)은 여기서 가른다.
//   조각 사이에 빈칸이 있으면 글쓴이가 띄어 쓰는 글이다 — 그 낱말은 거기서 끝나야 하고 뒤에는 토씨 · 이다 꼴 · 때를 좁히는 말(`wordTail`)만 붙는다.
//   조각이 붙어 있으면 뒤를 열어 두고 다른 낱말이 되는 꼬리(`unitOther` · `afterOther`)만 가른다 · 날 낱말의 앞은 낱말의 처음이거나 토씨 · 사람 · 다른 때 낱말(`openHead`)이다.

extension DayReader {
    /// 때 낱말이 아닌 자리에 가름 글자를 끼운 글 — 글자는 그대로 남는다.
    static func edged(_ text: String, _ words: Words) -> String {
        let p = words.patterns
        var s = text
        for (name, pattern) in [("unitEdge", p.unitEdge), ("dayEdge", p.dayEdge), ("deedEdge", p.deedEdge), ("farEdge", p.farEdge)] where words.may(name, s) { s = Rx.replacing(s, pattern, with: SpanReader.gap) }
        // 「판 다음 5월에」의 다음은 「뒤」다 — 달 · 계절에 붙은 말이 아니다
        if words.may("afterDeed", s) {
            var out = "", from = s.startIndex
            for r in Rx.all(s, p.afterDeed) {
                let deed = String(s[r].prefix { $0 != " " })
                guard Rx.has(deed, p.doneWord) || Rx.has(deed, p.timedWord) else { continue }
                out += s[from..<r.upperBound] + SpanReader.gap
                from = r.upperBound
            }
            s = out + s[from...]
        }
        return words.may("countEdge", s) ? Rx.replacing(s, p.countEdge, with: "$1" + SpanReader.gap) : s
    }
}

extension SpanReader {
    /// 가름 글자를 걷은 글 — 글자와 글자 사이의 것은 두 낱말을 가르므로 남긴다.
    static func ungapped(_ s: String) -> String { Rx.replacing(s, #"(?<!\p{L})\||\|(?!\p{L})"#, with: "") }
}
