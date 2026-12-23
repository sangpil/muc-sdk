import Foundation

// 거리 — 「수 + 단위」 토막의 합(「1년 2개월」 · 「두 달 하고 사흘」 · 「한 달 반」). 지금에서 센 때 · 앞 사건에서 센 때 · 해 수 뒤에 달을 함께 읽는 꼴이 이 한 손으로 읽는다.
//   합은 뒤 토막의 단위가 앞 토막보다 가늘고 앞 단위 하나에 못 미칠 때만이다. 이어지지 않는 자리(단위가 가늘어지지 않는다 · 넘치는 나머지 · 횟수의 「에」 ·
//   해 번호 · 기간을 여는 「지난 · 올」)가 있으면 그 앞은 때나 횟수라 떼고 뒤만 읽는다.
//   지금에서 센 때 : 날 · 주까지 세면 그 날 · 달이면 그 달 · 해면 그 해. 어림수를 더한 합은 이른 쪽의 첫 날 … 늦은 쪽의 끝 날.

/// 거리의 단위 — 가는 것이 정밀도를 정한다.
enum DistanceUnit: Int, Comparable, Sendable {
    case day, week, month, year
    static func < (a: DistanceUnit, b: DistanceUnit) -> Bool { a.rawValue < b.rawValue }

    /// 이 단위 하나에 드는 가는 단위의 수 — 합의 나머지는 이에 못 미친다.
    func holds(_ finer: DistanceUnit) -> Int {
        switch (self, finer) {
        case (.year, .month): 12
        case (.year, .week): 53
        case (.year, .day): 365
        case (.month, .week): 5
        case (.month, .day): 31
        case (.week, .day): 7
        default: 0
        }
    }
}

/// 센 거리(달 · 날) — 어림수면 작은 것과 큰 것이 다르다.
struct Distance: Sendable {
    var lo = (months: 0, days: 0), hi = (months: 0, days: 0)
    var unit = DistanceUnit.year
    var approximate = false
    /// 해를 센 토막이 있는가 — 뒤에 선 달이 그 해의 달이다.
    var yearly = false

    mutating func add(_ low: Int, _ high: Int, _ counted: DistanceUnit) {
        switch counted {
        case .year: lo.months += 12 * low; hi.months += 12 * high
        case .month: lo.months += low; hi.months += high
        case .week: lo.days += 7 * low; hi.days += 7 * high
        case .day: lo.days += low; hi.days += high
        }
        unit = min(unit, counted)
        yearly = yearly || counted == .year
    }
}

/// 글에 선 거리 하나 — 자리(읽은 첫 토막부터 꼴 끝까지) · 방향 낱말 · 흐림 낱말 · 함께 선 달의 자리. 자리는 빈칸 뺀 글의 글자 자리다.
struct Reach {
    let spot: Range<Int>
    let distance: Distance
    let way: String
    let soft: Bool
    let month: Int?
}

extension Words {
    private struct Term {
        let range: Range<String.Index>
        /// 없으면 「반」(앞 단위의 반).
        let unit: DistanceUnit?
        var lo = 0, hi = 0
        var approx: String?
    }

    /// 날 · 주를 세는 낱말이 든 글인가 — 없으면 날 단위의 거리를 찾지 않는다.
    func countsDays(_ text: String) -> Bool { ([dayUnit, dayNoun] + weekUnits + nativeDays.map(\.word)).contains { Rx.holds(text, $0) } }

    /// 거리의 글(「1년 6개월」 · 「한 달 반」 · 「두세 주」 · 「사흘」) → 거리.
    func distance(_ said: String) -> Distance? {
        let terms = terms(said)
        return terms.isEmpty ? nil : sum(terms[start(terms, in: said, head: "")...])
    }

    /// 거리를 품은 꼴(`pattern` — 묶음 1 = 거리 · 2 = 흐림 낱말 · 3 = 방향 · 4 = 달)이 맞은 자리를 앞에서부터 `take` 에 건넨다 — 거짓을 내면 멈춘다. `name` = 그 꼴의 문 낱말 이름.
    ///   `within` = 「안에」의 거리. 토막 하나뿐일 때 — 전 · 뒤 · 후는 어림수를 끝의 셈 낱말로 읽고(「한두 달」 = 두 달 · 그 낱말이 없으면 읽지 않는다) 「석 · 넉」은 읽지 않는다.
    ///   「안에」는 「석 · 넉」을 읽고 어림수 하나는 읽지 않는다. 전 · 뒤 · 후는 띄어 쓴 수 · 단위(`spacedUnit`)를 붙여 맞춘다(빈칸 뺀 글의 자리는 같다).
    private func eachReach(_ raw: String, _ name: String, _ pattern: String, within: Bool, _ take: (Reach) -> Bool) {
        guard may(name, raw) else { return }
        let text = within ? raw : Rx.replacing(raw, patterns.spacedUnit, with: "$1$2$3")
        var at = text.startIndex
        var solid = 0, seen = text.startIndex   // `seen` 앞의 빈칸 아닌 글자 수
        let offset = { (i: String.Index) -> Int in
            solid += text[seen..<i].reduce(0) { $1 == " " ? $0 : $0 + 1 }
            seen = i
            return solid
        }
        while let m = Rx.next(text, pattern, from: at), m.g.count >= 3, let chain = m.g[0], let way = m.g[2] {
            at = m.range.upperBound
            let said = String(text[chain])
            let terms = terms(said)
            guard !terms.isEmpty else { continue }
            let first = start(terms, in: said, head: String(text[..<chain.lowerBound].suffix(8)))
            var found: Distance?
            if terms.count - first == 1, let unit = terms[first].unit, let approx = terms[first].approx {
                if !within, let n = lastCount(approx) {
                    var one = Distance()
                    one.add(n, n, unit)
                    found = one
                }
            } else if within || terms.count - first > 1 || !Rx.has(String(said[terms[first].range]), "^(?:" + patterns.monthCountWord + ")") {
                found = sum(terms[first...])
            }
            guard let distance = found else { continue }
            let lower = offset(text.index(chain.lowerBound, offsetBy: said.distance(from: said.startIndex, to: terms[first].range.lowerBound)))
            let month = m.g.count > 3 ? m.g[3].map { offset($0.lowerBound) } : nil
            let reach = Reach(spot: lower..<offset(m.range.upperBound), distance: distance, way: String(text[way]), soft: m.g[1] != nil, month: month)
            guard take(reach) else { return }
        }
    }

    /// 조건에 맞는 첫 거리.
    func reach(_ text: String, _ name: String, _ pattern: String, within: Bool = false, where fits: (Reach) -> Bool = { _ in true }) -> Reach? {
        var out: Reach?
        eachReach(text, name, pattern, within: within) { r in
            if fits(r) { out = r }
            return out == nil
        }
        return out
    }

    /// 글에 선 거리 모두.
    func reaches(_ text: String, _ name: String, _ pattern: String) -> [Reach] {
        var out: [Reach] = []
        eachReach(text, name, pattern, within: false) { out.append($0); return true }
        return out
    }

    private func terms(_ chain: String) -> [Term] {
        let unit = { (w: String) -> DistanceUnit in
            monthUnits.contains(w) ? .month : weekUnits.contains(w) ? .week : w == dayUnit || w == dayNoun ? .day : .year
        }
        var out: [Term] = [], at = chain.startIndex
        while let m = Rx.next(chain, patterns.distParts, from: at), m.g.count == 7 {
            at = m.range.upperBound
            let g = m.g.map { $0.map { String(chain[$0]) } }
            if let a = g[0], let u = g[1], let v = approxCounts[a], v.count == 2 {
                out.append(Term(range: m.range, unit: unit(u), lo: v[0], hi: v[1], approx: a))
            } else if g[2] != nil {
                out.append(Term(range: m.range, unit: .month, lo: 6, hi: 6))
            } else if let d = g[3].flatMap({ w in nativeDays.first { $0.word == w } }) {
                out.append(Term(range: m.range, unit: .day, lo: d.value, hi: d.value))
            } else if let n = g[4].map(Rx.strip), let u = g[5], let v = number(n) {
                out.append(Term(range: m.range, unit: unit(u), lo: v, hi: v))
            } else if g[6] != nil {
                out.append(Term(range: m.range, unit: nil))
            }
        }
        return out
    }

    /// 합이 서는 첫 토막의 자리. `head` = 거리의 글 앞 글.
    private func start(_ terms: [Term], in chain: String, head: String) -> Int {
        var first = 0
        for i in terms.indices.dropFirst() where !joins(terms[i - 1], terms[i], link: String(chain[terms[i - 1].range.upperBound..<terms[i].range.lowerBound])) {
            first = i
        }
        if first == 0, terms.count > 1, Rx.has(head, patterns.periodLead) { first = 1 }
        return first
    }

    private func joins(_ a: Term, _ b: Term, link: String) -> Bool {
        guard let coarse = a.unit else { return false }
        let rate = Rx.has(link, patterns.rateLink)
        if coarse == .year, a.lo >= (rate ? 100 : 1000) { return false }   // 해 번호
        if rate, a.lo == 1, a.hi == 1 { return false }                     // 「1년에 두 달」은 횟수
        guard let fine = b.unit else { return coarse > .day }
        return fine < coarse && b.hi < coarse.holds(fine)
    }

    private func sum(_ terms: ArraySlice<Term>) -> Distance? {
        var out = Distance(), last: DistanceUnit?
        for t in terms {
            if let unit = t.unit {
                out.add(t.lo, t.hi, unit)
                out.approximate = out.approximate || t.approx != nil
                last = unit
            } else {
                switch last {
                case .year?: out.add(6, 6, .month)
                case .month?: out.lo.days += 15; out.hi.days += 15
                case .week?: out.lo.days += 3; out.hi.days += 3
                default: return nil
                }
            }
        }
        return last == nil ? nil : out
    }

    /// 어림수 낱말 끝의 셈 낱말(「대여섯」의 「여섯」)의 수.
    private func lastCount(_ approx: String) -> Int? {
        (1..<approx.count).lazy.compactMap { nativeCount[String(approx.dropFirst($0))] }.first
    }
}

extension DayReader {
    /// 지금에서 `n`(달 · 날)만큼 간 날 — `back` 이면 거꾸로.
    func moved(_ n: (months: Int, days: Int), back: Bool, from now: Date) -> Date? {
        let k = back ? -1 : 1
        return cal.date(byAdding: .month, value: k * n.months, to: now).flatMap { cal.date(byAdding: .day, value: k * n.days, to: $0) }
    }

    /// `x` 에서 센 때의 첫 날 · 정밀도 — 해를 세었으면 그 해 1월 1일 · 달이면 그 달 1일 · 그 밖은 그 날.
    func opening(_ x: Date, _ unit: DistanceUnit) -> (Date, SpokenReading.Precision) {
        let (y, m, d) = ymd(x)
        switch unit {
        case .year: return (noon(y, 1, 1), .year)
        case .month: return (noon(y, m, 1), .month)
        case .week, .day: return (noon(y, m, d), .exact)
        }
    }

    private func closing(_ x: Date, _ unit: DistanceUnit) -> Date {
        let (y, m, d) = ymd(x)
        switch unit {
        case .year: return noon(y, 12, 31)
        case .month: return noon(y, m + 1, 0)
        case .week, .day: return noon(y, m, d)
        }
    }

    /// 지금에서 센 때.
    func counted(_ r: Reach, now: Date) -> Hit? {
        let back = r.way == words.before, n = r.distance
        guard let a = moved(n.lo, back: back, from: now), let b = moved(n.hi, back: back, from: now) else { return nil }
        let (first, precision) = opening(min(a, b), n.unit)
        var h = Hit(day: make(first, a == b ? precision : .circa), parts: [r.spot])
        h.fuzzy = r.soft
        if a != b { h.span = (first, closing(max(a, b), n.unit)) }
        return h
    }
}
