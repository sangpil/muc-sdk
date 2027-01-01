import Foundation
import SpokenBase

extension SpanReader {
    // ── 말 고침
    /// 말 고침을 걷은 글(앞에서부터 · 한 글에 여섯 번까지 — 구간 읽기와 끝 날 읽기가 같은 글을 읽는다).
    func settled(_ text: String, now: Date, context: SpokenReading.Context = .empty) -> String {
        guard words.may("correction", text), Rx.all(text, p.correction).count <= SpanReader.most else { return text }   // 표지가 여섯 넘으면 고치지 않는다
        var s = endCorrected(text)
        for _ in 0..<SpanReader.most { guard let x = corrected(s, now: now, context: context) else { break }; s = x }
        return s
    }
    /// 「A부터 B까지」의 끝만 고친 말(「3월 2일부터 5일 아니 7일까지」) — 시작은 그대로 · 나중 것이 날만이면 앞의 달을 잇는다(「4월 5일 아니 7일까지」 = 4월 7일).
    func endCorrected(_ raw: String) -> String {
        guard let m = Rx.first(raw, p.rangeEndCorrected), m.g.count == 2, let former = raw.range(of: m.g[0], range: m.range),
              let later = raw.range(of: m.g[1], options: .backwards, range: m.range), former.upperBound <= later.lowerBound else { return raw }
        var lo = former.lowerBound
        if !m.g[1].contains(words.monthUnit), let month = raw.range(of: words.monthUnit, range: former) { lo = month.upperBound }
        return SpanReader.gapped(raw, [SpanReader.offsets(raw, lo..<later.lowerBound)])
    }
    /// 정정 표지 앞의 때를 가린 글 — 표지 앞뒤에 다 때가 있을 때만(표지 뒤에 때가 없으면 정정이 아니다 · 뒤가 끝 없는 때여도 때다). 고칠 것이 없으면 nil.
    ///   「아니고 · 아니라」와 앞이 토씨 「이 · 가 · 은 · 는」인 표지는 때에 붙은 것만(「서울이 아니라 부산」은 때의 정정이 아니다) ·
    ///   뒤가 작은 단위만이면 앞의 큰 단위를 잇는다(「작년 3월 아니 4월」 = 작년 4월).
    func corrected(_ raw: String, now: Date, context: SpokenReading.Context) -> String? {
        let all = sentences(raw)
        for mark in Rx.all(raw, p.correction) {
            let at = SpanReader.offsets(raw, mark)
            guard let i = all.firstIndex(where: { $0.contains(at.lowerBound) }) else { continue }
            let own = all[i], silent = { (r: Range<Int>) in SpanReader.text(raw, [r]).allSatisfy { !SpanReader.isSaid($0) } }
            let open = silent(own.lowerBound..<at.lowerBound), shut = silent(at.upperBound..<own.upperBound)
            let from = open && i > 0 ? all[i - 1].lowerBound : own.lowerBound
            let to = shut && open && i + 1 < all.count ? all[i + 1].upperBound : own.upperBound
            let left = SpanReader.gapped(raw, [0..<from, at.lowerBound..<raw.count]), right = SpanReader.gapped(raw, [0..<at.upperBound, to..<raw.count])
            guard let former = mentions(left, now: now, context: context).max(by: { $0.hi < $1.hi }) else { continue }
            // 앞 때는 표지에 붙었거나(「4년 전은 아니고」) 풀이말로 맺은 말(「4년 전에 팠어, 아니 …」)의 때다 — 「어제 밥 아니 빵을」의 어제는 아니다
            let between = SpanReader.slice(raw, former.hi..<at.lowerBound), word = SpanReader.text(raw, [at])
            let bound = Rx.has(between, p.correctionNoun) || Rx.has(word, p.correctionBound)
            guard Rx.has(between, p.correctionAfter) || (!bound && Rx.has(between, p.correctionClause)) else { continue }
            // 나중 때는 표지 바로 뒤에 선다
            let body = Array(raw)
            guard let head = (at.upperBound..<max(at.upperBound, to)).first(where: { SpanReader.isSaid(body[$0]) }) else { continue }
            let later = mentions(right, now: now, context: context).min { $0.lo < $1.lo }
            // 뒤가 작은 단위만이면 앞의 큰 단위를 잇는다
            if later == nil || later?.s?.bare == true, let joined = inherited(former, at: head, raw) { return joined }
            if later?.s?.bare == true, former.s?.bare != true { continue }   // 「작년, 아니 4월에」 — 어느 해의 4월인지 지어내지 않는다
            let words = SpanReader.slice(raw, head..<to).split(separator: " ").prefix(2).map(String.init)
            let heads = words.count == 2 && Rx.has(words[0], p.vagueHead) ? words.joined(separator: " ") : words.first ?? ""
            // 「아니 한 6년 전에」의 「한 · 약」은 거리를 연다
            let rest = SpanReader.slice(raw, head..<to), led = Rx.first(rest, "^" + p.distanceLead + " ").map { head + SpanReader.offsets(rest, $0.range).upperBound }
            guard later?.lo == head || later != nil && later?.lo == led || (later == nil && (vague(heads) != nil || recent(Rx.strip(heads), now: now) != nil)) else { continue }
            return SpanReader.gapped(raw, [former.lo..<at.upperBound])
        }
        return nil
    }

    // ── 견줌
    /// 견주는 때(「작년보다 · 작년에 비해 · 어릴 때보다는」)를 견줌 말까지 가린 글 — 때에 붙은 것만 · 때 · 최근 · 끝 없는 낱말 다.
    func compared(_ raw: String, now: Date, context: SpokenReading.Context = .empty) -> String {
        let marks = words.may("comparedWith", raw) ? Rx.all(raw, p.comparedWith) : []
        guard (1...SpanReader.most).contains(marks.count) else { return raw }   // 여섯 넘으면 가리지 않는다
        var body = Array(raw)
        var last = 0
        for at in marks.map({ SpanReader.offsets(raw, $0) }) {
            // 표지 바로 앞의 짧은 토막만 읽는다(낱말 처음에서)
            var lo = max(last, at.lowerBound - SpanReader.near)
            if lo > last, body[lo - 1] != " " { lo = body[lo..<at.lowerBound].firstIndex(of: " ") ?? lo }
            last = at.upperBound
            let before = String(body[lo..<at.lowerBound])
            // 되받은 말(「작년 오늘, 그때보다 어제」)은 앞의 때까지 견주는 때다 — 쉼표도 없고 뒤에 다른 때도 없으면(「어제 그때보다 더 더웠다」) 앞의 때는 이 글의 때다
            let former = Rx.first(before, p.takenUpLast).flatMap { m in
                Rx.holds(String(before[m.range]), ",") || saysTimeNext(String(body[at.upperBound...]), now: now) ? touching(String(before[..<m.range.lowerBound]), now: now, context: context) : nil
            }
            guard let cut = former ?? Rx.first(before, p.comparedVague).map({ SpanReader.offsets(before, $0.range).lowerBound }) ?? touching(before, now: now, context: context) else { continue }
            let own = Mention(s: nil, parts: [(lo + cut)..<at.lowerBound], mask: [], life: false)
            // 바로 뒤가 작은 단위만이면 큰 단위를 잇는다(「2068년 3월보다 4월이」 = 2068년 4월 · 「3월 2일보다 3일 더」의 3일은 날수다)
            if let next = body[at.upperBound...].firstIndex(where: { $0 != " " }), !Rx.has(String(body[next...].prefix(16)), p.dayCount), let whole = inherited(own, at: next, String(body)) { body = Array(whole); continue }
            for i in (lo + cut)..<at.upperBound { body[i] = " " }
            body[lo + cut] = Character(SpanReader.gap)
        }
        return String(body)
    }
    /// 견줌 뒤의 첫 풀이말까지 다른 때를 말했는가(「그날보다 [어제] 더 더웠다」).
    private func saysTimeNext(_ rest: String, now: Date) -> Bool {
        absRel(rest.prefix(SpanReader.originReach).split(separator: " ").prefix { !closes($0) }.joined(separator: " "), now: now) != nil
    }
    /// 글 끝에 닿은 때의 첫 자리 — 흩어진 토막이면 끝에 닿은 쪽만 · 없으면 nil.
    func touching(_ s: String, now: Date, context: SpokenReading.Context) -> Int? {
        let ends = { (hi: Int) in Rx.has(SpanReader.slice(s, hi..<s.count), self.p.comparedTail) }
        let t = Rx.strip(s)
        var body = s
        if let x = lifeRead(t, raw: s, context) {
            let reach = lifeReach(x, raw: s, t: t)
            if ends(reach.upperBound) { return reach.lowerBound }
            body = SpanReader.blank(body, [reach])
        }
        for _ in 0..<SpanReader.most {
            guard let x = absRel(body, now: now), let tail = x.parts.last else { return nil }
            if ends(tail.upperBound) {
                var head = tail.lowerBound
                for r in x.parts.dropLast().reversed() where SpanReader.text(s, [r.upperBound..<max(r.upperBound, head)]).isEmpty { head = r.lowerBound }
                return head
            }
            body = SpanReader.gapped(body, x.parts)
        }
        return nil
    }
    /// 견줌 표지 앞에서 읽는 글자 수.
    static let near = 24
    // ── 달력 물결
    /// 「3월 2일~9일 · 3월~5월 · 2081~2084년」 = 「A부터 B까지」 — 양쪽이 달력 꼴(년 · 월 · 일)이고 뒤가 「전 · 후 · 뒤 · 동안 · 걸리-」가 아닐 때 ·
    ///   문장의 때가 바로 그 시작일 때만(다른 때가 이기면 그 읽음 그대로). `until` = 끝의 글.
    func tilde(_ raw: String, now: Date, context: SpokenReading.Context = .empty) -> (from: SpokenReading.Span, to: SpokenReading.Span, until: String)? {
        guard Rx.has(raw, p.tilde), (1...SpanReader.most).contains(Rx.all(raw, p.calendarTilde).count), let m = Rx.first(raw, p.calendarTilde), m.g.count == 9 else { return nil }
        let bare = m.g[0].isEmpty && m.g[2].isEmpty   // 단위를 끝과 함께 쓴 시작(「2081~2084년 · 3월 2~9일」)
        let (number, unit) = !m.g[0].isEmpty ? (m.g[0], m.g[1]) : !m.g[2].isEmpty ? (m.g[2], m.g[3])
            : !m.g[4].isEmpty ? (m.g[4], words.yearSuffix) : !m.g[5].isEmpty ? (m.g[5], words.dayUnit) : (m.g[6], words.monthUnit)
        guard let n = Int(number) else { return nil }
        // 끝의 「M월 초 · 중순 · 말」은 끝 날에 싣는다
        let parted = m.g[7] + m.g[8]
        let end = SpanReader.monthPartSaid(parted, p) != nil ? parted : m.g[7]
        // 시작 — 물결부터 끝까지를 걷은 글의 읽음이 그 시작 그대로일 때(끝에 붙은 토씨는 시작에 붙인다)
        let rest = String(raw[m.range.upperBound...]), glued = rest.first?.isLetter == true && Rx.has(rest, p.timeEnd)
        let whole = String(raw[..<m.range.lowerBound]) + (bare ? " " : "") + number + unit + (glued ? "" : " " + SpanReader.gap + " ") + rest
        guard case .span(let first) = readOne(whole, now: now, context: context) else { return nil }
        let (a, until) = start(first, of: whole, to: end, now: now, context: context) { a in
            inheritEnd(end, from: d(a.from)).map { .span(finish($0)) } ?? readOne(end, now: now, context: context)
        }
        let f = d(a.from), e = d(a.to)
        switch unit {
        case words.dayUnit: guard f == e, f.d == n else { return nil }
        case words.monthUnit: guard f.m == n, (f, e) == DateMath.month(f.y, f.m), !Rx.has(end, p.endDay) else { return nil }
        default: guard (f, e) == DateMath.year(n), Rx.has(Rx.strip(end), "^" + p.anyYear) else { return nil }
        }
        guard case .span(let b) = until, a.from <= b.to else { return nil }
        let from = finish(S(from: f, to: e, rule: a.rule, soft: a.soft || !m.g[8].isEmpty, phrase: bare && a.phrase.hasSuffix(unit) ? String(a.phrase.dropLast(unit.count)) : a.phrase))
        return (from, b, Rx.strip(end))
    }
}
