import Foundation
import SpokenBase

extension SpanReader {
    /// 「A부터 N 뒤」 = A 를 기준 시각으로 삼아 읽은 거리 — 거리가 「부터」 바로 뒤에 서고 때 A 가 「부터」에 맞닿을 때만이다.
    ///   A 가 오늘이면 오늘에서 센 것과 같고 「…뒤까지」는 구간의 끝(`distanceEnd`)이라 그대로 둔다. 이 거리보다 먼저 읽는 다른 날 낱말이 선 글도 그대로다.
    func sinceStart(_ raw: String, now: Date) -> S? {
        guard Rx.holds(raw, words.from), let said = sinceDistance(raw) else { return nil }
        let chars = Array(raw)
        guard let a = sinceHead(String(chars[..<said.cut]), now: now), !a.bound, let head = a.parts.first?.lowerBound, let tail = a.parts.last?.upperBound,
              Rx.has(Rx.strip(String(chars[tail..<said.cut])), p.startTail), (a.from, a.to) != (d(now), d(now)) else { return nil }
        let rest = SpanReader.blank(raw, [head..<said.piece.upperBound])
        if day.dayRelative(rest, now: now) != nil {
            let other = Rx.strip(rest)
            if said.unit >= .month || [p.weekDay, p.thisWeekday, p.lastWeekday].contains(where: { Rx.has(other, $0) }) { return nil }
        }
        let piece = String(chars[said.piece])
        // 고름 말로 이은 거리(「사흘 뒤인가 나흘 뒤」)는 한 마디의 읽음으로 센다
        let counted = { (from: D) -> S? in
            guard said.choice else { return self.absRel(piece, now: self.date(from), since: false) }
            guard case .span(let s) = self.readOne(piece, now: self.date(from), context: .empty) else { return nil }
            return S(from: self.d(s.from), to: self.d(s.to), rule: s.rule, soft: s.soft, phrase: s.phrase, parts: [0..<piece.count])
        }
        guard let x = counted(a.from) else { return nil }
        var (from, to) = (x.from, x.to)
        let unit = SpanReader.unit(a.from, a.to)
        if let unit {
            if !said.month { (from, to) = SpanReader.coarsened(from, to, to: unit) }
        } else {
            // 달의 토막 · 계절처럼 한 단위가 아닌 A 는 두 끝에서 센다
            guard let y = counted(a.to) else { return nil }
            to = max(to, y.to)
        }
        return S(from: from, to: to, rule: "relative", soft: a.soft || x.soft || unit == nil, phrase: a.phrase + words.from + x.phrase,
                 parts: a.parts + [tail..<(said.piece.lowerBound + (x.parts.last?.upperBound ?? piece.count))], bare: a.bare)
    }

    /// 「부터」 바로 뒤의 거리 — `cut` = 「부터」의 첫 자리 · `piece` = 거리 토막(원문의 글자 자리).
    private func sinceDistance(_ raw: String) -> (cut: Int, piece: Range<Int>, unit: DistanceUnit, month: Bool, choice: Bool)? {
        let t = Rx.strip(raw)
        var lead: Range<Int>?   // 빈칸 뺀 글에서 「부터」로 시작해 거리 앞에서 끝나는 자리
        let found = words.reach(raw, "fromNow", p.fromNow) { r in
            guard r.way != words.before else { return false }
            let head = SpanReader.slice(t, 0..<r.spot.lowerBound)
            lead = Rx.first(head, p.startLead).map { SpanReader.offsets(head, $0.range) }
            return lead != nil
        }
        guard let reach = found, let lead, !Rx.has(SpanReader.slice(t, reach.spot.upperBound..<t.count), p.startRange) else { return nil }
        let chars = Array(raw), solid = chars.indices.filter { chars[$0] != " " }
        // 「3년 후임」처럼 「뒤 · 후」로 시작하는 다른 낱말은 거리가 아니다
        let next = solid[reach.spot.upperBound - 1] + 1
        guard next == chars.count || Rx.has(String(chars[next...]), p.startBound) else { return nil }
        // 「N년 뒤 M월」은 거리와 달이 한 토막이다(해로 센 거리만 — 「두 달 뒤 1월」의 달은 따로다)
        let month = words.reaches(raw, "agoMonth", p.agoMonth).first { $0.spot.lowerBound == reach.spot.lowerBound && $0.distance.yearly }
        var upper = (month ?? reach).spot.upperBound, choice = false
        for other in words.reaches(raw, "fromNow", p.fromNow) where other.spot.lowerBound >= upper {
            guard let g = Rx.groups(SpanReader.slice(t, upper..<other.spot.lowerBound), p.choiceBetween), g.contains(where: { !$0.isEmpty }) else { break }
            (upper, choice) = (other.spot.upperBound, true)
        }
        // 바로 뒤의 흐림 낱말(「쯤 · 무렵」)도 거리 토막의 것이다
        let after = SpanReader.slice(t, upper..<t.count)
        if let m = Rx.first(after, p.startSoft) { upper += SpanReader.offsets(after, m.range).upperBound }
        return (solid[lead.lowerBound], solid[reach.spot.lowerBound]..<(solid[upper - 1] + 1), reach.distance.unit, month != nil, choice)
    }

    /// 「부터」 앞의 때 — 가장 뒤의 것 · 해 없는 때는 앞서 말한 해를 잇는다(「2080년에 3월 5일부터」).
    private func sinceHead(_ text: String, now: Date) -> S? {
        var body = text, said: [S] = []
        for _ in 0..<SpanReader.most {
            guard let x = absRel(body, now: now, since: false), !x.parts.isEmpty else { break }
            said.append(x)
            body = SpanReader.gapped(body, x.parts)
        }
        guard var a = said.max(by: { $0.parts.last!.upperBound < $1.parts.last!.upperBound }) else { return nil }
        let earlier = said.last { !$0.bare && SpanReader.unit($0.from, $0.to) == .year && $0.parts.last!.upperBound <= a.parts.first!.lowerBound }
        guard a.bare, let year = earlier,
              let whole = absRel(SpanReader.text(text, year.parts) + " " + SpanReader.text(text, a.parts), now: now, since: false),
              !whole.bare, SpanReader.unit(whole.from, whole.to) == SpanReader.unit(a.from, a.to) else { return a }
        (a.from, a.to, a.bare) = (whole.from, whole.to, false)
        a.phrase = whole.phrase
        return a
    }

    /// 구간이 꼭 한 단위(하루 · 월요일부터의 주 · 달 · 해)면 그 단위 — 달의 토막 · 계절 · 연대 같은 다른 폭은 nil.
    static func unit(_ from: D, _ to: D) -> DistanceUnit? {
        [DistanceUnit.day, .week, .month, .year].first { whole(from, $0) == (from, to) }
    }
    /// 구간을 `base` 단위보다 곱지 않게 넓힌다 — 달 · 해까지만 말한 때에서 센 답은 없는 날을 짓지 않는다.
    static func coarsened(_ from: D, _ to: D, to base: DistanceUnit) -> (D, D) {
        if let own = unit(from, to), own >= base { return (from, to) }
        return (whole(from, base).0, whole(to, base).1)
    }
}
