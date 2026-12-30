import Foundation
import SpokenBase

extension SpanReader {

    func range(_ v: [Int]?) -> (Int, Int)? { v.flatMap { $0.count == 2 ? ($0[0], $0[1]) : nil } }

    // ── 생년 · 기준 사건에서(앞 사건에서 센 때 > 인생 사건 > 학년 > 나이 > 나잇대 > 학교급 > 시대)
    //   센 때가 날을 못 정해 사건의 날만 묻는 것은 다른 읽음이 있으면 그것에 진다.
    func lifeRead(_ t: String, raw: String, _ c: SpokenReading.Context) -> Life? {
        let counted = countedRead(t)
        switch counted {
        case .span?: return counted
        case .ask(let why, _, _, _)? where why == .conflict: return counted
        default: break
        }
        if let x = lifeEvent(t, raw: raw, c) { return x }
        // 남의 학년 · 나이 · 학교급 · 시대는 내 생년에서 셈하지 않는다
        // 화제말(「아내는」) 뒤의 때에 만난 것은 내 시절이다
        //   남의 것으로 걸린 때는 가리고 다음 것을 읽는다(「아들이 세 살일 때 저는 서른 살」)
        let own = { (find: (String, String) -> Life?) -> Life? in
            var body = raw
            for _ in 0..<SpanReader.most {
                let s = Rx.strip(body)
                guard let found = find(s, body) else { return nil }
                let head = String(s[..<found.range.lowerBound])
                let met = Rx.has(head, self.p.topicHead) && Rx.has(String(s[found.range.upperBound...]), self.p.metAfter)
                let cut = body.distance(from: body.startIndex, to: SpanReader.unstripped(body, found.range, in: s).lowerBound)
                // 가린 글은 글자 수 · 빈칸이 같다 — 앞의 남의 때는 본디 글에서 본다
                let mine = !self.othersBefore(head, shared: false) && !Rx.has(String(body.prefix(cut)), self.p.personOwned)
                    && !self.othersTime(String(raw.prefix(cut)), c)
                if met || mine {
                    // 가린 글에서 찾은 자리를 본디 글로 옮긴다(빈칸 뺀 글의 글자 수는 같다)
                    let lo = t.index(t.startIndex, offsetBy: s.distance(from: s.startIndex, to: found.range.lowerBound))
                    return found.moved(to: lo..<t.index(lo, offsetBy: s.distance(from: found.range.lowerBound, to: found.range.upperBound)))
                }
                var chars = Array(body)
                for i in self.lifeReach(found, raw: body, t: s) where chars[i] != " " { chars[i] = Character(SpanReader.gap) }
                body = String(chars)
            }
            return nil
        }
        if let x = own({ self.grade($0, raw: $1, c) }) { return x }
        if let x = own({ s, _ in self.age(s, c) }) { return x }
        if let x = own({ self.ageBand($0, raw: $1, c) }) { return x }
        if let x = own({ s, _ in self.stage(s, c) }) { return x }
        return own({ s, _ in self.era(s, c) }) ?? counted
    }

    /// 글에서 생년 · 기록으로 읽는 때들과 그 글자 자리(나온 차례) — 물어야 아는 것(생년을 모르는 나이)은 빠진다.
    func lifeTimes(_ text: String, _ c: SpokenReading.Context, events: Bool) -> [(time: S, at: Range<Int>)] {
        var body = text, out: [(time: S, at: Range<Int>)] = []
        for _ in 0..<SpanReader.most {
            let t = Rx.strip(body)
            guard let found = lifeRead(t, raw: body, c) else { break }
            let at = SpanReader.offsets(body, SpanReader.unstripped(body, found.range, in: t))
            if case .span(let x, _) = found, events || x.rule != "lifeEvent" { out.append((x, at)) }
            guard !at.isEmpty else { break }
            body = SpanReader.gapped(body, [at])
        }
        return out.sorted { $0.at.upperBound < $1.at.upperBound }
    }

    struct Birth {
        let day: D
        var y: Int { day.y }
        /// 1~2월생이고 생년 ≤ 2002 — 한 해 일찍 입학한 마지막 무리까지
        var early: Bool { day.m <= 2 && day.y <= 2002 }
        /// 학교급 구간을 일찍 든 해까지 넓힌다
        func widen(_ s: (D, D)) -> (D, D) { early ? (s.0.adding(.year, -1), s.1) : s }
    }
    func birth(_ c: SpokenReading.Context) -> Birth? { c.birth.map { Birth(day: d($0)) } }

    /// 학년 — 학년도 Y = 생년 + 6 + 학년(초) · + 12(중) · + 15(고) · 대학 n학년은 늦은 입학 · 쉼까지 넓힌다.
    ///   줄임 학년은 빈칸 있는 원문에서 따로 선 낱말일 때만 · 띄운 줄임은 뒤에 학년 · 계절 같은 때 낱말이 올 때만.
    func grade(_ t: String, raw: String, _ c: SpokenReading.Context) -> Life? {
        for g in words.grades {
            guard let m = Rx.first(raw, g.pattern), let n = m.g.lazy.compactMap({ Int($0) }).first, (1...g.last).contains(n) else { continue }
            let r = SpanReader.stripped(raw, m.range, in: t)
            let month = gradeMonth(raw, after: m.range)
            guard let b = birth(c) else { return .ask(.needsBirth, nil, "grade", month.map { r.lowerBound..<SpanReader.stripped(raw, $0.range, in: t).upperBound } ?? r) }
            let y = b.y + g.offset + n
            // 바로 뒤에 맞닿은 해 없는 달 · 날은 그 학년의 것(한 해짜리 학년일 때)
            if let month, !b.early, let x = absRel("\(month.number < 3 ? y + 1 : y)" + words.yearSuffix + " " + month.said, now: D.utc.date(from: DateComponents(year: y, month: 1, day: 1, hour: 12))!, decades: false) {
                let whole = r.lowerBound..<SpanReader.stripped(raw, month.range, in: t).upperBound
                return .span(S(from: x.from, to: x.to, rule: "grade", soft: x.soft, phrase: String(t[whole])), whole)
            }
            return withSeason(t, r, year: y, base: b.widen(SpanReader.schoolYear(y)), rule: "grade", soft: b.early, b: b)
        }
        if let m = Rx.first(t, p.universityGrade) {
            let n = Int(m.g[0]) ?? 1
            guard let b = birth(c) else { return .ask(.needsBirth, nil, "grade", m.range) }
            let s: (D, D)
            if let u = words.universityKey.flatMap(c.anchor).map({ d($0.start) }) {
                // 입학 사건이 있으면 그 해에서 센다 — 늦은 입학 없음 · 쉼 2 는 2학년부터
                let y = u.y + n - 1
                s = (D(y, 3, 1), D.last(y + 1 + (n == 1 ? 0 : 2), 2))
            } else {
                // 한 해 늦은 입학 · 두 해 쉼까지 — 1학년 1 · 2학년 이상 3
                let w = n == 1 ? 1 : 3
                s = b.widen((D(b.y + 18 + n, 3, 1), D.last(b.y + 18 + n + 1 + w, 2)))
            }
            return .span(S(from: s.0, to: s.1, rule: "grade", soft: true, phrase: String(t[m.range])), m.range)
        }
        return nil
    }

    /// 학년 바로 뒤에 맞닿은 해 없는 달 · 날 — 학년 바로 앞에 해가 서면(「2068년 고3 때 5월」) 그 해의 달이다 · 「고3 1월」(때 없이 1월)은 어느 쪽 학년도인지 몰라 보지 않는다.
    func gradeMonth(_ raw: String, after r: Range<String.Index>) -> (range: Range<String.Index>, number: Int, said: String)? {
        guard let m = Rx.first(String(raw[r.upperBound...].prefix(24)), p.gradeMonth), m.g.count >= 3, let n = Int(m.g[2]), (1...12).contains(n), n > 1 || !m.g[0].isEmpty,
              !Rx.has(String(raw[..<r.lowerBound].suffix(12)), p.yearBefore) else { return nil }
        let tail = String(raw[r.upperBound...].prefix(24))
        let end = raw.index(r.upperBound, offsetBy: tail.distance(from: tail.startIndex, to: m.range.upperBound))
        return (r.upperBound..<end, n, m.g[1])
    }
    /// 달이 붙은 학년인가.
    func gradeMonthOf(_ x: Life, in t: String) -> Bool {
        return SpanReader.isGrade(x) && t[x.range].contains(words.monthUnit)
    }
    static func isGrade(_ x: Life) -> Bool {
        switch x {
        case .span(let s, _): s.rule.hasPrefix("grade")
        case .ask(_, _, let rule, _): rule == "grade"
        }
    }

    /// 학년 · 나이 뒤의 계절 — 그 해(학년도) 안으로 좁힌다.
    func withSeason(_ t: String, _ r: Range<String.Index>, year y: Int, base: (D, D), rule: String, soft: Bool, b: Birth) -> Life {
        let tail = String(t[r.upperBound...])
        if let m = Rx.first(tail, p.seasonAfter) {
            let end = t.index(r.upperBound, offsetBy: tail.distance(from: tail.startIndex, to: m.range.upperBound))
            var s = season(m.g[0], in: y)
            if rule == "grade" { s = b.widen(s) }
            return .span(S(from: s.0, to: s.1, rule: rule + "+season", soft: true, phrase: String(t[r.lowerBound..<end])), r.lowerBound..<end)
        }
        return .span(S(from: base.0, to: base.1, rule: rule, soft: soft, phrase: String(t[r])), r)
    }

    /// 나이 — 「만 N세」 = 생일부터 한 해 · 「N살」 = 두 해(세는나이 해 … 만 나이 해) · 첫돌 · 환갑.
    ///   「A살에서 · 부터 B살 사이 · 까지」 = A 의 처음 … B 의 끝(「만」이 붙으면 생일에서 센다).
    func age(_ t: String, _ c: SpokenReading.Context) -> Life? {
        if let m = Rx.first(t, p.ageRange), case let ends = m.g.dropFirst().filter({ !$0.isEmpty }), ends.count == 2,
           let n = words.number(ends[0]), let z = words.number(ends[1]), n <= z {
            guard let b = birth(c) else { return .ask(.needsBirth, nil, "age", m.range) }
            let exact = !m.g[0].isEmpty
            let f = exact ? b.day.adding(.year, n) : D(b.y + n - 1, 1, 1)
            let e = exact ? b.day.adding(.year, z + 1).adding(.day, -1) : D(b.y + z, 12, 31)
            return .span(S(from: f, to: e, rule: "age", soft: !exact, phrase: String(t[m.range])), m.range)
        }
        if let m = Rx.first(t, p.ageExact), let n = words.number(m.g.first { !$0.isEmpty } ?? "") {
            guard let b = birth(c) else { return .ask(.needsBirth, nil, "age", m.range) }
            let f = b.day.adding(.year, n)
            return .span(S(from: f, to: f.adding(.year, 1).adding(.day, -1), rule: "age", soft: false, phrase: String(t[m.range])), m.range)
        }
        if let m = Rx.first(t, p.firstBirthday) {
            guard let b = birth(c) else { return .ask(.needsBirth, nil, "age", m.range) }
            let x = b.day.adding(.year, 1)
            return .span(S(from: x, to: x, rule: "age", soft: false, phrase: String(t[m.range])), m.range)
        }
        if let m = Rx.first(t, p.sixtieth) {
            guard let b = birth(c) else { return .ask(.needsBirth, nil, "age", m.range) }
            let (f, e) = DateMath.year(b.y + 60)
            return .span(S(from: f, to: e, rule: "age", soft: true, phrase: String(t[m.range])), m.range)
        }
        if let m = Rx.first(t, p.age), let n = words.number(m.g.first { !$0.isEmpty } ?? "") {
            guard let b = birth(c) else { return .ask(.needsBirth, nil, "age", m.range) }
            return withSeason(t, m.range, year: b.y + n - 1, base: (D(b.y + n - 1, 1, 1), D(b.y + n, 12, 31)), rule: "age", soft: true, b: b)
        }
        return nil
    }

    /// 나잇대 — 각 끝 나이에 「N살」 규칙. 빈칸 있는 원문에서 · 대로 세는 이름씨가 토씨 없이 맞닿고 때 표지가 없으면 셈이다(「차 20대」).
    func ageBand(_ t: String, raw: String, _ c: SpokenReading.Context) -> Life? {
        let sums = Rx.all(raw, p.counted)
        guard let at = Rx.all(raw, p.ageBand).first(where: { x in !sums.contains { $0.overlaps(x) } }),
              let g = Rx.groups(String(raw[at]), p.ageBand), let k = Int(g[0]) else { return nil }
        let r = SpanReader.stripped(raw, at, in: t)
        guard let b = birth(c) else { return .ask(.needsBirth, nil, "ageBand", r) }
        let (lo, hi) = range(words.parts[g[1]]) ?? (0, 9)
        let a = k * 10 + lo, z = k * 10 + hi
        return .span(S(from: D(b.y + a - 1, 1, 1), to: D(b.y + z, 12, 31), rule: "ageBand", soft: true, phrase: String(t[r])), r)
    }

    /// 학교급 — 단계마다 생년에서 센 학년도 구간(자원의 표 · 표에 없는 단계는 대학).
    func stage(_ t: String, _ c: SpokenReading.Context) -> Life? {
        guard let m = Rx.first(t, p.stage) else { return nil }
        guard let b = birth(c) else { return .ask(.needsBirth, nil, "schoolStage", m.range) }
        let head = String(m.g[0].prefix(2))
        let row = words.stages.first { $0.heads.contains(head) && ($0.band == nil || $0.band == m.g[1]) }
        let (from, to) = row.map { ($0.from, $0.to) } ?? (words.stageRest.from, words.stageRest.to)
        let s = b.widen((D(b.y + from, 3, 1), D.last(b.y + to, 2)))
        return .span(S(from: s.0, to: s.1, rule: "schoolStage", soft: true, phrase: String(t[m.range])), m.range)
    }

    /// 시대 — 어릴 때 = 태어남 … 초등 마지막 학년도 끝 · 학창 시절 = 초1 … 고3.
    func era(_ t: String, _ c: SpokenReading.Context) -> Life? {
        if let m = Rx.first(t, p.childhood) {
            guard let b = birth(c) else { return .ask(.needsBirth, nil, "era", m.range) }
            return .span(S(from: b.day, to: D.last(b.y + 13, 2), rule: "era", soft: true, phrase: String(t[m.range])), m.range)
        }
        if let m = Rx.first(t, p.schoolDays) {
            guard let b = birth(c) else { return .ask(.needsBirth, nil, "era", m.range) }
            let s = b.widen((D(b.y + 7, 3, 1), D.last(b.y + 19, 2)))
            return .span(S(from: s.0, to: s.1, rule: "era", soft: true, phrase: String(t[m.range])), m.range)
        }
        return nil
    }

    /// 사건 뒤 수식 — 사건 낱말 바로 뒤(빈칸 뺀 글 8자 안).
    func modifier(_ t: String, after r: Range<String.Index>) -> (Mod, Range<String.Index>)? {
        let tail = String(t[r.upperBound...].prefix(8))
        for x in words.modifiers {
            if let m = Rx.first(tail, x.pattern) {
                let end = t.index(r.upperBound, offsetBy: tail.distance(from: tail.startIndex, to: m.range.upperBound))
                return (x.kind, r.lowerBound..<end)
            }
        }
        return nil
    }
    static func apply(_ k: Mod, _ e: (D, D)) -> (D, D, Bool) {
        let f = e.0
        switch k {
        case .after3m: return (f, f.adding(.month, 3).adding(.day, -1), true)
        case .before3m: return (f.adding(.month, -3), f.adding(.day, -1), true)
        case .firstYear, .after1y: return (f, f.adding(.year, 1).adding(.day, -1), true)
        case .before1y: return (f.adding(.year, -1), f.adding(.day, -1), true)
        case .thatYear: return (D(f.y, 1, 1), D(f.y, 12, 31), true)
        case .at: return (e.0, e.1, true)
        }
    }

    /// 「뒤 · 전」이 실제로 닿는 폭 — 한 해는 셈의 폭이지 말의 폭이 아니다(겹침은 이 폭으로 잰다).
    static func reach(_ k: Mod, _ e: (D, D)) -> ClosedRange<D>? {
        switch k {
        case .after1y: e.0...D(9999, 12, 31)
        case .before1y: D(1, 1, 1)...e.1
        default: nil
        }
    }

    /// 남의 일 — 바로 앞 글이 다른 사람(낱말 표의 한 목록)이나 「…의」로 끝나면 내 일이 아니다. `shared`(출산)가 아니면 배우자 · 낳은 아이도 남이다.
    func belongsToOther(_ head: String, shared: Bool) -> Bool { othersBefore(head, shared: shared) || otherOwned(head, shared: shared) }
    /// 앞에서 남의 학년 · 나이를 말했고 그 뒤에 내 말이 없으면 뒤의 때도 그 사람의 것이다(「아들이 세 살 때와 다섯 살 때」 · 「엄마가 20살에 결혼하고 30살에」).
    private func othersTime(_ before: String, _ c: SpokenReading.Context) -> Bool {
        let sentence = Rx.all(before, p.sentenceEnd).last.map { String(before[$0.upperBound...]) } ?? before
        let said = sentence.split(separator: " ").suffix(SpanReader.most * 3)
        return said.indices.dropLast().contains { i in
            guard belongsToOther(Rx.strip(said[...i].joined()), shared: false) else { return false }
            let rest = said[(i + 1)...].joined(separator: " "), t = Rx.strip(rest)
            guard !Rx.has(rest, p.selfSaid) else { return false }
            return grade(t, raw: rest, c) != nil || age(t, c) != nil || stage(t, c) != nil
        }
    }
    private func othersBefore(_ head: String, shared: Bool) -> Bool {
        if Rx.has(head, p.others) { return true }
        guard let family = Rx.first(head, p.familyShared) else { return false }
        // 출산이어도 그 배우자 · 아이가 남의 것이면(「친구 아내의 출산」) 남의 일이다
        return !shared || Rx.has(String(head[..<family.range.lowerBound]), p.others)
    }
    /// 「…의」가 앞에 선 일 — 남의 것이다. 배우자 · 낳은 아이의 출산(「아내의 출산」)은 내 일이다.
    private func otherOwned(_ head: String, shared: Bool) -> Bool { Rx.has(head, p.possessive) && !(shared && Rx.has(head, p.familyShared)) }

    /// 그 키의 기준 사건들 — 그 키의 기록이 없으면 그 키로 끝나는 기간 사건(`endKey`)의 끝 날.
    func anchors(_ key: String, _ c: SpokenReading.Context) -> [SpokenReading.Context.Anchor] {
        let own = c.anchors.filter { $0.key == key }
        guard own.isEmpty else { return own }
        let periods = words.atForms.filter { $0.form.endKey == key }.map(\.event.key)
        return c.anchors.filter { periods.contains($0.key) }.compactMap { a in a.end.map { SpokenReading.Context.Anchor(key: key, start: $0) } }
    }

    /// 학교의 처음(3월) · 끝(2월) — 생년에서 센 달 · 일찍 든 무리는 한 해 앞까지 넓힌다. 표에 없는 학교급이면 nil.
    func schoolMonth(_ level: String, entry: Bool, _ b: Birth) -> (D, D)? {
        (entry ? words.school.entry : words.school.graduation)[level].map { b.widen(DateMath.month(b.y + $0, entry ? 3 : 2)) }
    }

    /// 사건 낱말이 처음 선 자리 — 빈칸을 뺀 글에서 이웃 두 낱말에 걸쳐 생긴 것(「시험[이 사]흘 뒤에 · 어[제 대]회 때」)은 그 낱말이 아니다.
    private func event(_ pattern: String, in t: String, raw: String) -> Range<String.Index>? {
        // 이미 본 데의 끝을 두 글에서 함께 들고 가 글을 한 번만 지난다
        var at = t.startIndex, seen = raw.startIndex
        while let r = Rx.next(t, pattern, from: at)?.range {
            let spot = SpanReader.unstripped(raw[seen...], t.distance(from: at, to: r.lowerBound), t.distance(from: r.lowerBound, to: r.upperBound))
            guard Rx.has(String(raw[spot]), p.acrossWords) else { return r }
            (at, seen) = (r.upperBound, spot.upperBound)
        }
        return nil
    }
    /// 인생 사건 — 기준 사건(맥락의 사건) · 생년에서 셈하는 사건(태어남 · 학교의 처음과 끝 · 대입 시험 · 한 해 더 준비).
    func lifeEvent(_ t: String, raw: String, _ c: SpokenReading.Context) -> Life? {
        // 기준 사건 — 없으면 지어내지 않고 묻는다
        for (event, x) in words.atForms {
            guard let at = self.event(x.pattern, in: t, raw: raw), case let (k, r)? = modifier(t, after: at) else { continue }
            let who = String(t[..<at.lowerBound])
            guard !belongsToOther(who, shared: event.shared == true) else { continue }
            guard let a = anchors(event.key, c).min(by: { $0.start < $1.start }) else { return .ask(.needsAnchor, event.key, "lifeEvent", r) }
            let e = d(a.start)
            if let years = x.years {
                return .span(S(from: e, to: e.adding(.year, years).adding(.day, -1), rule: "lifeEvent", soft: true, phrase: String(t[r])), r)
            }
            if let endKey = x.endKey, k == .at {   // 기간 사건의 「그때」 = 시작 … 끝
                guard let end = a.end.map({ d($0) }) ?? c.anchor(endKey).map({ d($0.start) }) else {
                    return .ask(.needsAnchor, endKey, "lifeEvent", r)
                }
                return .span(S(from: e, to: end, rule: "lifeEvent", soft: true, phrase: String(t[r])), r)
            }
            let s = SpanReader.apply(k, (e, e))
            return .span(S(from: s.0, to: s.1, rule: "lifeEvent", soft: s.2, phrase: String(t[r]), reach: SpanReader.reach(k, (e, e))), r)
        }
        // 생년에서 — 태어난 해(흐림) · 태어난 날(생년월일로 아는 날)
        let mine = { (r: Range<String.Index>) in !self.belongsToOther(String(t[..<r.lowerBound]), shared: false) }
        if let m = Rx.first(t, p.bornYear), mine(m.range) {
            guard let b = birth(c) else { return .ask(.needsBirth, nil, "lifeEvent", m.range) }
            return .span(S(from: D(b.y, 1, 1), to: D(b.y, 12, 31), rule: "lifeEvent", soft: true, phrase: String(t[m.range])), m.range)
        }
        if let m = Rx.first(t, p.bornDay), mine(m.range) {
            guard let b = birth(c) else { return .ask(.needsBirth, nil, "lifeEvent", m.range) }
            return .span(S(from: b.day, to: b.day, rule: "lifeEvent", soft: false, phrase: String(t[m.range])), m.range)
        }
        // 학교의 처음 = 3월 · 끝 = 2월 — 대학의 처음 해 = 맥락의 대학 사건의 해 · 없으면 생년 + 19 · 대학의 끝 = 처음 해 + 4 의 2월
        let school = words.school
        if let m = Rx.first(t, p.school), mine(m.range), case let (k, r)? = modifier(t, after: m.range) {
            let lv = String(m.g[0].prefix(1)), isEntry = m.g[1] != school.graduationWord
            guard (isEntry ? school.entry : school.graduation)[lv] != nil else { return nil }
            let uni = lv == school.universityLevel ? words.universityKey.flatMap(c.anchor).map { d($0.start).y } : nil
            guard uni != nil || c.birth != nil, let e = uni.map({ DateMath.month($0 + (isEntry ? 0 : 4), isEntry ? 3 : 2) }) ?? birth(c).flatMap({ schoolMonth(lv, entry: isEntry, $0) }) else {
                return .ask(.needsBirth, nil, "lifeEvent", r)
            }
            let s = SpanReader.apply(k, e)
            return .span(S(from: s.0, to: s.1, rule: "lifeEvent", soft: s.2, phrase: String(t[r]), reach: SpanReader.reach(k, e)), r)
        }
        // 대입 시험 = 고3 학년도의 11월(「끝나고」 = 시험 … 고3 학년도 끝)
        if let at = event(p.examDay, in: t, raw: raw), mine(at), case let (k, r)? = modifier(t, after: at) {
            guard let b = birth(c) else { return .ask(.needsBirth, nil, "lifeEvent", r) }
            let y = b.y + 18
            var s: (D, D)
            switch k {
            case .after1y: s = (D(y, 11, 1), D.last(y + 1, 2))
            case .at: s = DateMath.month(y, 11)
            default: let a = SpanReader.apply(k, DateMath.month(y, 11)); s = (a.0, a.1)
            }
            s = b.widen(s)
            return .span(S(from: s.0, to: s.1, rule: "lifeEvent", soft: true, phrase: String(t[r]), reach: SpanReader.reach(k, b.widen(DateMath.month(y, 11)))), r)
        }
        // 고3 다음 학년도
        if let at = event(p.gapYear, in: t, raw: raw), mine(at) {
            guard let b = birth(c) else { return .ask(.needsBirth, nil, "lifeEvent", at) }
            let s = b.widen(SpanReader.schoolYear(b.y + 19))
            return .span(S(from: s.0, to: s.1, rule: "lifeEvent", soft: true, phrase: String(t[at])), at)
        }
        return nil
    }
}
