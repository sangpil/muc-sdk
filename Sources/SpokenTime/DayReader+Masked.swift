import Foundation
import SpokenBase

extension DayReader {
    /// 때가 아닌 것을 가린 글 — 공개 손 다섯이 읽기 전에 한 번(가린 토막 밖 글은 그대로).
    ///   해가 아닌 긴 수의 덩이는 빈칸으로 · 이름 · 인용(낫표 · 따옴표 안 · 「X(이)라는 · (이)란 · (이)라고」 앞의 때 낱말)과
    ///   「식을 올리」 앞에 다른 낱말이 맞닿은 「식」(「소식 · 휴식」 — 혼인 낱말 밖) · 풀이말 「매달다」의 「매달」(「매달아 · 매달고」 — 되풀이가 아니다) ·
    ///   뒤에 낱말이 이은 「전」 앞의 햇수(「20년 전통」) · 붙여 쓴 「어제오늘」 · 해 없는 「N월생」 · 나이 차(「두 살 어린 · 두 살 터울 · 두 살짜리」)는 가름 글자로 ·
    ///   「N일 · 주 · 달 · 년」과 「후」로 시작하는 낱말(「후배 · 후기 · 후회」 — 닫힌 목록) 사이는 가른다 · 다른 낱말의 첫 글자인 「전」(「세 달 전시」)도 가른다 ·
    ///   앞 사건에서 센 때(「결혼하고 세 달 뒤」 · 「이사하기 사흘 전」)는 `counting` 이 세고 남은 것은 가름 글자로 · 두 주가 아닌 「이 주 · 일주」(「이 주 전체」 · 「매일 주전자」 · 앞말이 맞닿은 「섬 일주 후」)는 가름 글자로 · 「이 달 · 이 주 · 이 해 안에」는 「이번 달 · 이번 주 · 올해」로 바꾼다. 문장 전체가 따옴표로 싸였으면 벗기고 읽는다.
    static func masked(_ text: String, words: Words, counting: (String) -> String = { $0 }) -> String {
        var s = hidden(text, words: words, counting: counting)
        if words.may("thisWithin", s) { s = thisNamed(s, words) }
        return words.may("longNumberBlock", s) ? Rx.replacing(s, words.patterns.longNumberBlock, with: " ") : s
    }

    /// `masked` 의 앞 걸음 — 이름 · 인용 · 때가 아닌 토막을 가른 글(낱말을 바꾸기 전).
    static func hidden(_ text: String, words: Words, counting: (String) -> String = { $0 }) -> String {
        let p = words.patterns
        var s = text
        if let m = Rx.first(s, p.quotedWhole), let inner = m.g.first(where: { !$0.isEmpty }) { s = inner }
        // 겹수가 아닌 「열 · 쉰」(「진열 두 달」 · 「문을 열 두 달 전」)은 뒤의 수와 가르고, 띄어 쓴 겹수(「열 두 달」 · 「삼 십 년」)는 붙인다 —
        // 빈칸 있는 글을 읽는 손(「안에」 · 「동안」 · 센 때)이 뒤 글자만 읽지 않는다
        s = Rx.replacing(s, p.splitTens, with: "$1$2$3$4 " + SpanReader.gap + " ")
        // 붙여 쓴 「친구십년」 · 「입사십년」은 낱말과 수를 띄운다(맨 뒤에서 그 빈칸을 가른다)
        s = Rx.replacing(s, p.splitGlued, with: " ")
        s = Rx.replacing(Rx.replacing(s, p.joinNative, with: "$1"), p.joinSino, with: "$1$2$3")
        for (name, pattern) in [("quoted", p.quoted), ("otherCeremony", p.otherCeremony), ("hangingVerb", p.hangingVerb), ("namedTime", p.namedTime), ("yearsCount", p.yearsCount), ("daysTogether", p.daysTogether), ("bornInMonth", p.bornInMonth), ("ageApart", p.ageApart), ("weekNoun", p.weekNoun)]
        where words.may(name, s) { s = Rx.replacing(s, pattern, with: " " + SpanReader.gap + " ") }
        if words.may("weekTouching", s) { s = touchingWeek(s, p) }
        if words.may("ageEach", s) { s = eachAge(s, p) }
        if words.may("afterWord", s) { s = Rx.replacing(s, p.afterWord, with: "$1 " + SpanReader.gap + " ") }
        // 「전」이 다른 낱말의 첫 글자면(「세 달 전시」) 그 글자만 가른다 — 앞의 날(「5월 3일 전시」)은 남는다
        if words.may("agoWord", s) { s = Rx.replacing(s, p.agoWord, with: "$1 " + SpanReader.gap + " ") }
        // 앞 사건에서 센 때(「결혼하고 세 달 뒤」 · 「이사하기 사흘 전」)는 기준 시각에서 세지 않는다 — 읽는 손(`read` · `day`)은 `counting` 이 그 날을 센다 ·
        // 남은 토막(끝 날 · 기간 신호의 손 · 세지 않은 것)은 가르고 앞 사건의 읽음만 남긴다
        s = counting(s)
        // 앞 사건에서 한 해 넘게 센 때는 앞 사건의 구간도 그 때가 아니다(「결혼하고 3년 뒤」) — 사건 낱말까지 가른다
        if words.may("anchoredFar", s) { s = Rx.replacing(s, p.anchoredFar, with: " " + SpanReader.gap + " ") }
        for (name, pattern) in [("anchoredOffset", p.anchoredOffset), ("anchoredBefore", p.anchoredBefore), ("anchoredNoun", p.anchoredNoun)]
        where words.may(name, s) { s = Rx.replacing(s, pattern, with: "$1 " + SpanReader.gap + " ") }
        // 낱말 끝의 「이 · 구 · 사」(「동생이 십 년」)는 빈칸을 뺀 글에서 겹수가 되지 않게 가른다 — 사건 낱말을 읽는 앞 걸음 뒤에서
        s = SpanReader.splitSino(s, p)
        // 흐린 겹수(「열두어 달」 · 「수십 년」)는 뒤 글자만 읽지 않는다 — 수를 가린다
        return Rx.replacing(s, p.vagueUnit, with: " " + SpanReader.gap + " ")
    }

    /// 「일주 · 이주」 바로 앞에 이름씨나 「…로」가 토씨 없이 맞닿으면 때가 아니다(「섬 일주 후」 · 「제주로 이주 후」) — 가른다.
    ///   앞에 아무것도 없거나 문장 부호가 서거나, 앞 낱말이 때를 여는 말 · 앞 사건 · 토씨 · 이음으로 끝난 것이면 그대로다(`weekKeeps`).
    static func touchingWeek(_ s: String, _ p: Words.Patterns) -> String {
        var out = s
        for r in Rx.all(s, p.weekTouching).reversed() {
            let head = s[..<r.lowerBound].reversed().drop { $0 == " " }
            let word = String(head.prefix { $0.isLetter }.reversed())
            guard !word.isEmpty, !Rx.has(word, p.weekKeeps) else { continue }
            out.replaceSubrange(r, with: " " + SpanReader.gap + " ")
        }
        return out
    }

    /// 「이 달 · 이 주 · 이 해 안에」의 때 낱말을 「이번 달 · 이번 주 · 올해」로 바꾼 글 — 「이」는 수 2 가 아니다.
    static func thisNamed(_ s: String, _ words: Words) -> String {
        var out = "", end = s.startIndex
        for r in Rx.all(s, words.patterns.thisWithin) {
            out += s[end..<r.lowerBound]
            out += words.thisWords[String(s[r].suffix(1))] ?? String(s[r])
            end = r.upperBound
        }
        return out + s[end...]
    }

    /// 바꾼 낱말과 말한 낱말(빈칸 없이) — `phrase` 에 말한 글자를 되돌린다. 가르지 않은 글이 바꾼 낱말도 따로 말했으면 두지 않는다.
    static func renamed(_ text: String, words: Words) -> [(read: String, said: String)] {
        guard words.may("thisWithin", text) else { return [] }
        let s = hidden(text, words: words), whole = Rx.strip(s)
        return Rx.all(s, words.patterns.thisWithin).compactMap { r in
            let said = Rx.strip(String(s[r]))
            guard let read = words.thisWords[String(said.suffix(1))].map(Rx.strip), !whole.contains(read) else { return nil }
            return (read, said)
        }
    }

    /// 「N살짜리」를 가린 글 — 뒤의 같은 문장에 때 말(때 · 적 · 시절 · 무렵 · 즈음)이 서거나 바로 뒤가 나이면 그 나이의 때라 두고(「세 살짜리 아이였을 때」),
    ///   바로 뒤가 남을 일컫는 이름씨(닫힌 목록) + 토씨면 때 말이 있어도 가린다(「세 살짜리 조카가 왔을 때」). 문장 끝 · 때 말을 뒤에서 한 번만 훑는다.
    static func eachAge(_ s: String, _ p: Words.Patterns) -> String {
        let found = Rx.all(s, p.ageEach)
        guard !found.isEmpty else { return s }
        var ends = Rx.all(s, p.sentenceEnd).map(\.lowerBound), whens = Rx.all(s, p.ageWhen).map(\.lowerBound)
        var end = s.endIndex, when: String.Index?   // 이 자리 뒤의 첫 문장 끝 · 첫 때 말
        var hidden: [Range<String.Index>] = []
        for r in found.reversed() {
            while let x = ends.last, x >= r.upperBound { end = x; ends.removeLast() }
            while let x = whens.last, x >= r.upperBound { when = x; whens.removeLast() }
            let near = String(s[r.upperBound...].prefix(16))
            let still = Rx.has(near, p.ageEachAge) || (when.map { $0 < end } ?? false && !Rx.has(near, p.ageEachKin))
            if !still { hidden.append(r) }
        }
        var out = "", from = s.startIndex
        for r in hidden.reversed() { out += s[from..<r.lowerBound] + " " + SpanReader.gap + " "; from = r.upperBound }
        return out + s[from...]
    }
}
