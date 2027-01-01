import Foundation
import SpokenBase

extension SpanReader {

    /// 되풀이 낱말의 마디 — 되풀이가 문장 때를 바꾸는 것은 그 낱말이 사건을 말하는 마디(문장의 끝 풀이말)에 걸릴 때뿐이다.
    ///   낱말마다 제 문장(끝 표지 `sentenceEnd` 로 가른다 — 수 뒤 마침표는 아니다) 안에서 뒤를 본다 — 꾸밈 풀이말 + 이름씨가 서면 꾸미는 마디(관형절):
    ///   「-던」(「런던」 밖 · 사이 낱말 둘까지 — 사이 낱말이 임자말 · 토씨 「은 · 는 · 도」 · 이음 · 맺음 꼴(`clauseLink`)이거나 때 표현이면 그 낱말은 마디 밖이라 꾸밈이 아니다) = 굳은 꾸밈 ·
    ///   「-는」(되풀이 낱말 바로 뒤 낱말만 · 줄기가 풀이말 꼴일 때만 — 받침 있는 줄기 · 풀이말 줄기 끝 `verbStemEnd` · 이름씨 + 토씨 `topicStem` 밖) = 무른 꾸밈 ·
    ///   뒤가 매인 이름씨(것 · 거 · 중 · 편 · 적 · 때 · 데 · 모양 …)면 끝 풀이말의 한 꼴이라 꾸밈이 아니다.
    ///   받침 ㄴ · ㄹ 관형은 받침 ㄴ · ㄹ 이름씨(돈 · 서울)와 꼴로 갈리지 않아 보지 않는다(끝 풀이말 마디로 남는다).
    ///   꾸미는 마디는 그 낱말(앞에 붙은 수 · 단위의 수 · 해 없는 달 · 날 · 계절 — 「4년마다」 · 「5월 3일마다」 · 「4월에 매년」 — 포함)부터 꾸밈 풀이말까지 가른다(가름 글자 —
    ///   빈칸을 뺀 글에서도 둘레가 붙지 않는다) · 문장 때는 나머지에서 — 굳은 꾸밈뿐이면 그 읽음 그대로(때가 없으면 묻기) · 무른 꾸밈이 끼면 구간이 설 때만.
    ///   끝 풀이말 마디의 되풀이가 있는 문장은 되풀이 문장 — 지금 손이 그 글에서 구간을 세우면(「1987년부터 매일 달렸다」) 그 답을 지키고, 아니면 다른 문장(여러 문장일 때)을 읽어 구간이 서면 그 구간.
    ///   nil = 되풀이 갈래(둘레 구간 · 생년 · 기준 사건 묻기 · 되풀이 — 부르는 쪽의 지금 손).
    func clauseRead(_ raw: String, now: Date, context: SpokenReading.Context, rangeStart: Bool) -> SpokenReading? {
        let t = Rx.strip(raw)
        let chars = Array(raw)
        let solid = chars.indices.filter { chars[$0] != " " }   // 빈칸 뺀 글의 자리 → 원문 자리
        var ends = SpanReader.ends(raw, Rx.all(raw, p.sentenceEnd))[...], opened = 0
        // 낱말은 앞에서부터 오니 지난 문장은 다시 보지 않는다
        let sentence = { (i: Int) -> Range<Int> in
            while let end = ends.first, end <= i { opened = end; ends = ends.dropFirst() }
            return opened..<(ends.first ?? chars.count)
        }
        var hidden: [Range<Int>] = [], spoken: [Range<Int>] = [], loose = false
        var at = t.startIndex, seen = 0   // 앞 낱말부터 이어 센다
        for r in Rx.all(t, p.recurringWhen) {
            let first = seen + t.distance(from: at, to: r.lowerBound), past = first + t.distance(from: r.lowerBound, to: r.upperBound)
            (at, seen) = (r.upperBound, past)
            let lo = solid[first], hi = solid[past - 1] + 1
            let s = sentence(lo)
            guard hi <= s.upperBound else { continue }   // 빈칸을 빼며 자모가 앞 글자에 붙으면 자리가 어긋난다 — 그 낱말은 건넌다
            let after = String(chars[hi..<min(hi + SpanReader.tailReach, s.upperBound)])
            var end: Int?
            if let m = Rx.first(after, p.recurringModifies), !isTime(m.g[0], now: now) {
                end = hi + after.distance(from: after.startIndex, to: m.range.upperBound)
            } else if let m = Rx.first(after, p.recurringModifiesWeak), verbStem(m.g[0]) {
                end = hi + after.distance(from: after.startIndex, to: m.range.upperBound)
                loose = true
            }
            guard let e = end else {
                if spoken.last != s { spoken.append(s) }
                continue
            }
            hidden.append(lead(chars, lo, in: s)..<e)
        }
        if spoken.isEmpty {
            guard !hidden.isEmpty else { return nil }
            return ungap(read(SpanReader.gapped(raw, hidden), now: now, context: context, rangeStart: rangeStart), loose: loose)
        }
        // 되풀이 문장의 제 구간(「…부터」 · 최근 · 생년으로 읽는 때)은 지금 손 그대로 — 가린 꾸미는 마디가 있으면 가린 글의 읽음이다
        let current = readOne(withoutEvery(hidden.isEmpty ? raw : SpanReader.gapped(raw, hidden)), now: now, context: context)
        let kept = hidden.isEmpty ? nil : current
        // 남은 글에서도 구간이 서지 않으면 — 생년 · 기준 사건 묻기는 그대로 · 그 밖은 되풀이(가린 마디의 때를 다시 읽지 않는다)
        let otherwise = kept.map { x -> SpokenReading in
            if case .ask(let a) = x, a.reason == .needsBirth || a.reason == .needsAnchor { return x }
            return .recurring
        }
        switch current {
        case .span: return kept
        case .ask(let a) where a.reason == .conflict: return kept
        default: break
        }
        // 되풀이 문장을 뺀 다른 문장 — 구간이 설 때만(남은 글이 없으면 묻기라 nil)
        return ungap(read(SpanReader.gapped(raw, spoken), now: now, context: context, rangeStart: rangeStart), loose: true) ?? otherwise   // 남은 문장의 꾸미는 마디는 다시 읽는 손이 가른다
    }

    /// 가른 글의 읽음 — 구간이 아니면 `loose` 일 때 nil(지금 손으로).
    func ungap(_ x: SpokenReading, loose: Bool) -> SpokenReading? {
        switch x {
        case .span: return x
        case .ask(let a) where a.reason == .conflict: return x
        default: return loose ? nil : x
        }
    }
    /// 꾸미는 마디의 왼쪽 끝 — 되풀이 낱말 앞에 붙은 수(「4년마다」의 4) · 그 앞의 해 없는 달 · 날 · 계절(「5월 3일마다」 · 「4월에 매년」)도 마디다.
    func lead(_ chars: [Character], _ lo: Int, in s: Range<Int>) -> Int {
        var lo = lo
        for pattern in [p.numberLead, p.dateLead] {
            let from = max(s.lowerBound, lo - SpanReader.near), before = String(chars[from..<lo])
            if let m = Rx.first(before, pattern) { lo = from + before.distance(from: before.startIndex, to: m.range.lowerBound) }
        }
        return lo
    }
    /// 사이 낱말에 해가 선 때 · 최근 · 끝 없는 때가 있는가(「매주 예전에 살던 동네에 간다」 — 그 되풀이는 마디 밖이다 · 해 없는 달 · 요일은 되풀이의 마디 안 낱말 「매년 4월에 열던」).
    func isTime(_ s: String, now: Date) -> Bool {
        let t = Rx.strip(s)
        return !t.isEmpty && (yearIsSet(s, now: now) || recent(t, now: now) != nil || vague(s) != nil)
    }
    /// 「-는」 앞 줄기가 풀이말 꼴인가 — 받침 있는 줄기(이름씨 뒤 토씨는 「은」) · 풀이말 줄기 끝 · 이름씨 + 토씨 꼴 밖.
    func verbStem(_ stem: String) -> Bool {
        guard !Rx.has(stem, p.topicStem), let coda = SpanReader.coda(stem[...]) else { return false }
        return coda != 0 || Rx.has(stem, p.verbStemEnd)
    }
}
