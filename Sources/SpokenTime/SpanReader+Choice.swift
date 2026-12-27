import Foundation
import SpokenBase

extension SpanReader {
    /// 고름 · 사이 — 이어진 둘 사이가 고름 말뿐이면 합친다(맞닿지 않으면 묻기) · 나잇대의 「A에서 B 사이 · A~B」면 A 의 처음 … B 의 끝.
    func merged(_ ms: [Mention], _ raw: String, now: Date, context: SpokenReading.Context) -> (list: [Mention], split: SpokenReading?) {
        var out: [Mention] = []
        for (i, m) in ms.enumerated() {
            guard let last = out.last, let a = last.s, var b = m.s, last.hi <= m.lo else { out.append(m); continue }
            let between = SpanReader.slice(raw, last.hi..<m.lo), after = SpanReader.slice(raw, m.hi..<raw.count)
            if m.life, !solid(m, raw) { out.append(m); continue }   // 「두 살이나 다섯 살 어린 …」은 때가 아니다
            if let g = Rx.groups(between, p.choiceBetween), g.contains(where: { !$0.isEmpty }) {
                if b.bare, !a.bare, let whole = inherited(last, at: m.lo, raw), let x = reread(whole, like: last, now: now, context: context) { b = S(from: x.from, to: x.to, rule: x.rule, soft: x.soft, phrase: b.phrase) }
                if a.bare != b.bare { out.append(m); continue }   // 해를 채운 달은 해가 선 때와 고르는 것이 아니다
                let lo = min(a.from, b.from), hi = max(a.to, b.to)
                let (early, late) = a.from <= b.from ? (a, b) : (b, a)
                var c = last
                c.parts = last.parts + m.parts
                c.mask = last.mask + m.mask
                c.s = S(from: lo, to: hi, rule: SpanReader.named(a.rule, b.rule), soft: true, phrase: a.phrase + b.phrase, parts: c.parts)
                c.merged = true
                guard late.from <= early.to.adding(.day, 1) else {
                    // 고름뿐이면 그 둘을 묻는다 · 다른 때가 더 있으면 아래에서 함께 가른다
                    if out.count == 1, i == ms.count - 1 {
                        var late = m
                        late.s = b
                        late.merged = m.s != nil && m.s!.bare && !a.bare   // 앞의 해를 이은 것은 다시 읽지 않는다
                        return (ms, conflict([last, late], ms, raw, now: now))
                    }
                    var late = m
                    if m.s?.bare == true, !a.bare { late.s = b; late.merged = true }
                    out.append(late)
                    continue
                }
                out[out.count - 1] = c
            } else if last.life, m.life, Rx.has(between, p.rangeTilde) || (Rx.has(between, p.rangeBetween) && Rx.has(after, p.rangeAfter)) {
                guard a.from <= b.to else { out.append(m); continue }
                var c = last
                c.parts = last.parts + m.parts
                c.mask = last.mask + m.mask
                c.s = S(from: a.from, to: b.to, rule: a.rule, soft: a.soft || b.soft, phrase: a.phrase + b.phrase, parts: c.parts)
                c.merged = true
                out[out.count - 1] = c
            } else { out.append(m) }
        }
        return (out.map { ahead($0, raw, now: now) ?? $0 }, nil)
    }
    /// 고름 말 뒤가 작은 단위만이라 때로 서지 않는 것(「작년 여름이나 가을에」 · 「3월 2일이나 3일에」) — 앞 때의 큰 단위를 이어 합친다.
    func ahead(_ m: Mention, _ raw: String, now: Date) -> Mention? {
        guard let (a, b, at, end) = choiceAfter(m, raw, now: now) else { return nil }
        let (early, late) = a.from <= b.from ? (a, b) : (b, a)
        guard SpanReader.touch(early, late) else { return nil }
        var c = m
        c.parts = m.parts + [at..<end]
        c.mask = c.parts
        c.s = S(from: early.from, to: max(a.to, b.to), rule: SpanReader.named(a.rule, b.rule), soft: true, phrase: SpanReader.text(raw, c.parts), parts: c.parts)
        c.merged = true
        return c
    }
    /// 고름 말 뒤의 작은 단위 — 앞 때 · 앞 때의 큰 단위를 이은 뒤 때 · 뒤 때의 자리.
    func choiceAfter(_ m: Mention, _ raw: String, now: Date) -> (S, S, Int, Int)? {
        guard !m.life, let a = m.s, let x = Rx.first(SpanReader.slice(raw, m.hi..<raw.count), p.choiceAhead) else { return nil }
        let at = m.hi + SpanReader.offsets(SpanReader.slice(raw, m.hi..<raw.count), x.range).upperBound
        if let (b, count) = weekday(beside: a, SpanReader.slice(raw, at..<raw.count), today: d(now)) { return (a, b, at, at + count) }
        guard let whole = inherited(m, at: at, raw), let b = absRel(whole, now: now), let end = b.parts.last?.upperBound, end > at else { return nil }
        return (a, b, at, end)
    }
    /// 오늘에서 말한 날 `a` 와 고른 요일(「내일 아니면 화요일에」)과 그 글자 수 — 앞도 요일로 말했으면(「지난주 월요일 아니면 수요일에」) 같은 주의 것이고(지난 일인데 아직 오지 않았으면 그 앞 주의 것), 아니면 앞일은 `a` 뒤 · 지난 일은 `a` 앞의 가까운 그 요일이다.
    private func weekday(beside a: S, _ said: String, today: D) -> (S, Int)? {
        guard a.from == a.to, a.rule == "relative", let m = Rx.first(said, p.endWeekday), let k = words.weekday[m.g[0]] else { return nil }
        var x = a.from.weekStart.adding(.day, (k + 5) % 7)
        if ![p.weekDay, p.thisWeekday, p.lastWeekday].contains(where: { Rx.has(a.phrase, $0) }) {
            if direction == .future, x <= a.from { x = x.adding(.day, 7) }
            if direction == .past, x >= a.from { x = x.adding(.day, -7) }
        } else if direction == .past, x > today {
            x = x.adding(.day, -7)
        }
        let word = String(said[m.range])
        return x == a.from ? nil : (S(from: x, to: x, rule: a.rule, soft: false, phrase: word), word.count)
    }
    /// 떨어진 고름(「3월 2일이나 9일에」) — 문장의 때가 그 둘뿐이면 고르지 않고 묻는다. 뒤가 수를 세는 말(「5일 동안 · 5일 걸렸다」)이면 고름이 아니다.
    func choiceApart(_ m: Mention, _ raw: String, now: Date) -> SpokenReading? {
        guard !m.merged, let (_, b, at, end) = choiceAfter(m, raw, now: now),
              !Rx.has(SpanReader.slice(raw, end..<raw.count), "^\\s*" + p.choiceCount) else { return nil }
        var late = m
        late.parts = [at..<end]
        late.mask = late.parts
        late.s = S(from: b.from, to: b.to, rule: b.rule, soft: b.soft, phrase: SpanReader.text(raw, late.parts), parts: late.parts)
        late.merged = true
        return conflict([m, late], [m, late], raw, now: now)
    }
    /// 저마다 제 해를 말한 고름(「작년 봄이었나 재작년 봄이었나」)의 때들 — 고름 말에서 가른 토막마다 하나씩(말한 차례 · 방향과 상관없이) · 다른 때가 더 있거나 꼴이 아니면 nil.
    func chosen(_ raw: String, now: Date, context: SpokenReading.Context) -> [Mention]? {
        let cuts = Rx.all(raw, p.choiceYear).map { SpanReader.offsets(raw, $0) }
        guard (1..<SpanReader.most).contains(cuts.count) else { return nil }
        var out: [Mention] = []
        for i in 0...cuts.count {
            let own = (i == 0 ? 0 : cuts[i - 1].upperBound)..<(i == cuts.count ? raw.count : cuts[i].lowerBound)
            let said = mentions(SpanReader.slice(raw, own), now: now, context: context)
            guard said.count == 1, var m = said.first, var s = m.s, !m.life, i == 0 || !s.bare, !s.decade, !s.bound else { return nil }
            m.parts = m.parts.map { ($0.lowerBound + own.lowerBound)..<($0.upperBound + own.lowerBound) }
            m.mask = m.parts
            s.parts = m.parts
            m.s = s
            // 해를 말하지 않은 첫 때(「3월이었나 작년 5월이었나」)는 가장 가까운 지난 그달이다 — 앞일이면 읽은 해 그대로다
            if s.bare { (m.s, m.merged) = (lately(m, now: now) ?? s, true) }
            m.s?.bare = false
            // 해에 붙지 않은 계절(「3년 전 봄이었나」)은 그 때의 자리다
            if let w = Rx.first(SpanReader.slice(raw, m.hi..<own.upperBound), "^\\s*" + p.seasonWord) {
                m.parts.append(m.hi..<(m.hi + SpanReader.offsets(SpanReader.slice(raw, m.hi..<own.upperBound), w.range).upperBound))
                m.mask = m.parts
            }
            if let last = out.last {
                guard let g = Rx.groups(SpanReader.slice(raw, last.hi..<m.lo), p.choiceBetween), g.contains(where: { !$0.isEmpty }) else { return nil }
            }
            out.append(m)
        }
        return out
    }
    /// 이은 글의 다시 읽음 — 앞 때가 생년으로 읽은 것이면 그 손으로.
    func reread(_ whole: String, like m: Mention, now: Date, context: SpokenReading.Context) -> S? {
        guard m.life else { return absRel(whole, now: now) }
        if case .span(let s, _)? = lifeRead(Rx.strip(whole), raw: whole, context) { return s }
        return nil
    }
    /// 합친 구간의 규칙 이름 — 같으면 그 이름 · 다르면 절대 > 상대 > 생년.
    static func named(_ a: String, _ b: String) -> String {
        if a == b { return a }
        for head in ["absolute", "relative"] { if let x = [a, b].first(where: { $0.hasPrefix(head) }) { return x.hasPrefix(head + "+") ? head : x } }
        return a
    }
    /// 뒤 때가 앞 때의 해(달)를 잇는 글 — 「작년 3월이나 4월」 = 「작년 4월」 · 잇는 자리가 없으면 nil(자리 수는 그대로).
    func inherited(_ a: Mention, at lo: Int, _ raw: String) -> String? {
        let tail = SpanReader.slice(raw, lo..<raw.count)
        for unit in [p.inheritMonth, p.inheritDay, p.seasonWord] where Rx.has(tail, "^(?:" + unit + ")") {
            guard let at = Rx.all(SpanReader.slice(raw, a.lo..<a.hi), unit).last else { return nil }
            let start = a.lo + SpanReader.offsets(SpanReader.slice(raw, a.lo..<a.hi), at).lowerBound
            return start > a.lo ? SpanReader.blank(raw, [start..<lo]) : nil
        }
        return nil
    }
}
