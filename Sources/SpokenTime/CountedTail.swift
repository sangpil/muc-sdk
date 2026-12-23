import Foundation
import SpokenBase

extension SpanReader {
    /// 지난 꼴로 이은 앞 사건 뒤의 마디 — 지난 일 · 앞일 · 둘로 읽히는 말.
    enum LinkedTail: Sendable { case past, ahead, unsure }

    /// 뒤 마디를 보는 글자 수 — 거리 뒤의 마디를 넉넉히 덮는다. 센 토막마다 남은 글을 다 훑으면 읽는 시간이 글 길이의 제곱이 된다.
    static let tailReach = 160

    /// 센 거리 뒤의 글(그 문장 안 · `tailReach` 까지)이 무엇을 말하는가. 지난 풀이말이 앞일 말보다 먼저면 지난 일이고, 뒤에 오면(「하려고 했어」) 둘로 읽힌다.
    ///   「…기로」는 그 앞에 지난 풀이말이 없을 때만 둘로 읽힌다(「이사했고 집은 팔기로 했어」의 이사는 지난 일) · 이름씨를 꾸미는 「…기로 한」은 보지 않는다.
    ///   앞일 말도 지난 풀이말도 없이 「…해 · 한다」로 끝나면 둘로 읽힌다. 그 밖(명사 끝 · 「…함」)은 지난 일이다.
    ///   이름씨를 꾸미는 지난 꼴(「살았던 집」)은 끝난 일로 치지 않는다.
    func linkedTail(_ rest: Substring) -> LinkedTail {
        let near = String(rest.prefix(SpanReader.tailReach))
        let close = Rx.first(near, p.sentenceEnd)
        let s = close.map { String(near[..<$0.range.lowerBound]) } ?? near
        let whole = close != nil || rest.dropFirst(SpanReader.tailReach).isEmpty   // 마디의 끝까지 보았다
        let past = { (part: Substring) in
            Rx.replacing(String(part), p.adnominalPast, with: "").split(separator: " ").contains { SpanReader.pastPredicate($0.trimmingCharacters(in: .punctuationCharacters)) }
        }
        if let u = Rx.first(s, p.unsureTail), !past(s[..<u.range.lowerBound]) { return .unsure }
        // 「거 · 게 · 수」는 앞 글자의 받침이 ㄹ 일 때만 앞일 말이다(「할 거야」 · 「갈게」)
        let afterRieul = Rx.all(s, p.futureAfterRieul).first { r in
            s[..<r.lowerBound].last(where: { $0 != " " }).map { SpanReader.coda(Substring(String($0))) == 8 } ?? false
        }
        guard let mark = [Rx.first(s, p.futureTail)?.range, afterRieul].compactMap({ $0?.lowerBound }).min() else {
            return whole && Rx.has(s, p.presentTail) && !past(s[...]) ? .unsure : .past
        }
        if past(s[..<mark]) { return .past }
        return past(s[mark...]) ? .unsure : .ahead
    }
}
