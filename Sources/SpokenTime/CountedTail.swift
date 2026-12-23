import Foundation
import SpokenBase

extension SpanReader {
    /// 지난 꼴로 이은 앞 사건 뒤의 마디 — 지난 일 · 앞일 · 둘로 읽히는 말.
    enum LinkedTail: Sendable { case past, ahead, unsure }

    /// 센 거리 뒤의 글(그 문장 안)이 무엇을 말하는가. 지난 풀이말이 앞일 말보다 먼저면 지난 일이고, 뒤에 오면(「하려고 했어」) 둘로 읽힌다.
    ///   앞일 말도 지난 풀이말도 없이 「…해 · 한다」로 끝나면 둘로 읽힌다. 그 밖(명사 끝 · 「…함」)은 지난 일이다.
    func linkedTail(_ rest: String) -> LinkedTail {
        let s = Rx.first(rest, p.sentenceEnd).map { String(rest[..<$0.range.lowerBound]) } ?? rest
        if Rx.has(s, p.unsureTail) { return .unsure }
        let past = { (part: Substring) in part.split(separator: " ").contains { SpanReader.pastPredicate($0.trimmingCharacters(in: .punctuationCharacters)) } }
        // 「거 · 게 · 수」는 앞 글자의 받침이 ㄹ 일 때만 앞일 말이다(「할 거야」 · 「갈게」)
        let afterRieul = Rx.all(s, p.futureAfterRieul).first { r in
            s[..<r.lowerBound].last(where: { $0 != " " }).map { SpanReader.coda(Substring(String($0))) == 8 } ?? false
        }
        guard let mark = [Rx.first(s, p.futureTail)?.range, afterRieul].compactMap({ $0?.lowerBound }).min() else {
            return Rx.has(s, p.presentTail) && !past(s[...]) ? .unsure : .past
        }
        if past(s[..<mark]) { return .past }
        return past(s[mark...]) ? .unsure : .ahead
    }
}
