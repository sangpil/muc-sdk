import Foundation
import SpokenBase

extension DayReader {
    /// 끝 날 — 말한 끝만: 「A부터 B까지」 = B(빠진 해 · 달은 시작에서 잇고 이은 끝이 시작보다 앞이면 빠진 쪽의 윗 단위를 하나 올린다 — 「D일」 · 「M월 D일」 · 「M월」) ·
    /// 「N박」 = 시작 + N일(시작이 exact 일 때만) · 그 밖은 nil.
    /// 시작은 그 연 · 월 · 일로 센다(다른 시간대에서 지은 날이어도 날이 어긋나지 않게).
    func resolveEnd(_ text: String, start: SpokenReading.Day?, now: Date, by reader: SpanReader) -> SpokenReading.Day? {
        statedEnd(text, start: start, now: now, by: reader)?.day
    }

    /// 달력에 있는 날인가 — 저장 꼴에서 읽은 시작이 달력 밖(해 0 · 10000 넘음 · 월 13 · 일 99)이면 날을 셈하지 않는다.
    static func inCalendar(_ s: SpokenReading.Day) -> Bool {
        (1...9999).contains(s.year) && (1...12).contains(s.month) && (1...SpanReader.D.last(s.year, s.month).d).contains(s.day)
    }

    /// 말한 달 · 날의 수가 달력의 것인가 — 밖의 수(「99월」 · 「0일」)는 날짜로 맞은 것이 아니다 · 그 달에 없는 날(2월 30일)은 달력이 굴린다.
    static func isMonthDay(_ m: Int, _ d: Int = 1) -> Bool { (1...12).contains(m) && (1...31).contains(d) }

    /// `resolveEnd` 의 몸 — 읽은 끝과 그것이 「N박」으로 센 끝인가(`nights`) · 달력에 없는 시작은 nil. `reader` = 글의 자리표 답과 해 고르기를 든 손.
    func statedEnd(_ text: String, start: SpokenReading.Day?, now: Date, by reader: SpanReader) -> (day: SpokenReading.Day, nights: Bool)? {
        if let s = start, !DayReader.inCalendar(s) { return nil }
        let spaced = reader.settled(text, now: now), t = Rx.strip(spaced)
        let until = (Rx.groups(spaced, p.fromUntil) ?? Rx.groups(t, p.fromUntil))?.first.map(reader.bareEnd)
        if let end = until ?? reader.tilde(SpanReader.plainSpaces(reader.compared(spaced, now: now)), now: now)?.until {
            // 달력의 수는 빈칸을 뺀 글에서 · 그 밖은 띄어 쓴 글에서 읽는다 — 「올해 말 우리 모임」의 말은 빈칸이 있어야 말이다
            let said = start.flatMap { reader.fromStartYear(end, $0.year)?.text } ?? end
            if let s = start {
                let from = SpanReader.D(s.year, s.month, s.day), last = reader.startLast(spaced, from: from, exact: s.precision == .exact, now: now)
                if let r = reader.distanceEnd(said, from: from, through: last, now: now, context: .empty) {
                    guard case .span(let x) = r else { return nil }
                    return (make(x.anchor, x.precision), false)
                }
                if let e = calendarEnd(said, from: s, now: now, by: reader) { return (e, false) }
            }
            return plainEnd(said, from: start, now: now, by: reader).map { ($0, false) }
        }
        if let s = start, s.precision == .exact, let v = Rx.ints(t, p.nights), v.count == 1 {
            return cal.date(byAdding: .day, value: v[0], to: noon(s.year, s.month, s.day)).map { (make($0, .exact), true) }
        }
        return nil
    }

    /// 끝 「D일」 · 「M월 D일」 · 「M월」 · 갈래를 받은 글의 계절 — 빠진 해 · 달을 시작에서 잇고 이은 끝이 시작보다 앞이면 한 칸 올린다(방향과 상관없이).
    private func calendarEnd(_ said: String, from s: SpokenReading.Day, now: Date, by reader: SpanReader) -> SpokenReading.Day? {
        let b = SpanReader.ungapped(Rx.strip(said))
        let before = { (e: SpokenReading.Day) in (e.year, e.month, e.day) < (s.year, s.month, s.day) }
        if let v = Rx.ints(b, p.endDay), v.count == 1, DayReader.isMonthDay(s.month, v[0]) {
            let e = make(noon(s.year, s.month, v[0]), .exact)
            return before(e) ? make(noon(s.year, s.month + 1, v[0]), .exact) : e
        }
        if s.precision == .exact, let e = weekdayEnd(b, from: SpanReader.D(s.year, s.month, s.day)) { return make(noon(e), .exact) }
        if let v = Rx.ints(b, p.endMonthDay), v.count == 2, DayReader.isMonthDay(v[0], v[1]) {
            let e = make(noon(s.year, v[0], v[1]), .exact)
            return before(e) ? make(noon(s.year + 1, v[0], v[1]), .exact) : e
        }
        if let e = reader.seasonEnd(b, from: SpanReader.D(s.year, s.month, s.day)) { return make(noon(e.from), .circa) }
        // 해 없는 달만(달 안의 때 표지는 붙어도 된다)
        guard let v = Rx.ints(b, p.endMonth), v.count == 1, (1...12).contains(v[0]), let r = resolve(said, now: now, year: reader.year), r.month == v[0] else { return nil }
        let last = SpanReader.monthPart(s.year, v[0], in: said, p).1
        let y = (last.y, last.m, last.d) < (s.year, s.month, s.day) ? s.year + 1 : s.year
        return make(noon(y, r.month, r.day), r.precision)
    }

    /// 끝의 홀로 선 요일(「다음 주 월요일부터 수요일까지」) — 날까지 선 시작 뒤로 처음 오는 그 요일이다. 하루의 때를 말한 같은 요일(「월요일 아침부터 월요일 저녁까지」)은 그 날이고,
    ///   날짜를 함께 말했으면(「금요일인 10월 19일까지」) 요일은 그 날짜를 꾸밀 뿐이다.
    func weekdayEnd(_ b: String, from a: SpanReader.D) -> SpanReader.D? {
        guard let m = Rx.first(b, p.endWeekday), let k = words.weekday[m.g[0]], !Rx.has(b, p.endWeekdayDate) else { return nil }
        let here = a.weekStart.adding(.day, (k + 5) % 7)
        return a < here || a == here && Rx.has(String(b[m.range.upperBound...]), p.endDayPart) ? here : here.adding(.day, 7)
    }

    /// 그 밖의 끝 — 끝 쪽 제 꼴(두 자리 해 · 연대 포함 · 연대 끝은 그 연대 첫 날). 시작보다 앞서 끝나는 때는 끝이 아니다(구간을 읽는 손과 같은 판정).
    ///   띄어 써서 못 읽는 해(「98 년에」)는 빈칸을 뺀 글에서 읽는다.
    private func plainEnd(_ said: String, from start: SpokenReading.Day?, now: Date, by reader: SpanReader) -> SpokenReading.Day? {
        for text in [said, SpanReader.ungapped(Rx.strip(said))] {
            guard case .span(let x) = reader.read(text, now: now, context: .empty, rangeStart: true) else { continue }
            if let s = start, reader.d(x.to) < SpanReader.D(s.year, s.month, s.day) { return nil }
            return make(x.anchor, x.precision)
        }
        return nil
    }

    /// 기간 신호 — 「N박」(낱말 경계 · 빈칸을 뺀 글에서) · 기간 낱말(빈칸을 하나로 줄인 원문에서 — 낱말 사이 빈칸이 뜻을 가른다) ·
    /// 문장의 때를 여는 달력 물결(「3월 2일~9일」).
    static func spanSignal(_ text: String, words: Words) -> Bool {
        let spaced = Rx.oneSpace(text)
        if Rx.has(Rx.strip(text), words.patterns.nights) || Rx.has(spaced, words.patterns.spanWords) { return true }
        // 달력 물결 — 물결이 문장의 때를 구간으로 여는지는 「3월 2일~오늘」(한 해의 끝에서 보면 지난 날)과 어느 해 · 어느 달에 없는 날(2월 29일 · 다음 달 31일)에서만 기준 날을 탄다 — 해의 처음과 끝에서 본다.
        // 29 · 30 · 31일이 선 글만 여러 기준 날로 본다(윤년이 저마다 올해 · 작년 · N년 뒤 …에 들게 네 해씩 둘 — 한쪽이 윤년이 아닌 백 년에 닿아도 다른 쪽이 든다) — 하나에서라도 서면 신호다
        guard Rx.has(spaced, words.patterns.tilde), Rx.has(spaced, words.patterns.calendarTilde) else { return false }
        let utc = TimeZone(secondsFromGMT: 0)!, reader = SpanReader(zone: utc, words: words, direction: .past), plain = SpanReader.plainSpaces(text)
        let years = [(2081, 1), (2079, 12), (2080, 12), (2082, 12), (2087, 12), (2088, 12), (2089, 12), (2090, 12)]
        return years.prefix(Rx.has(spaced, words.patterns.lateDay) ? years.count : 2).contains { y, m in
            let now = reader.day.noon(y, m, 1)
            return reader.tilde(reader.compared(reader.settled(plain, now: now), now: now), now: now) != nil
        }
    }
}

extension SpanReader {
    /// 끝 「M월 D일」 · 「D일」 · 「M월」 · 요일(해 · 상대 낱말 없음) — 시작의 해 · 달을 잇고, 이은 끝이 시작보다 앞이면 한 칸 올린다. `exact` = 시작이 날까지 섰다.
    func inheritEnd(_ bRaw: String, from a: D, exact: Bool = false) -> S? {
        let said = bareEnd(bRaw), b = SpanReader.ungapped(Rx.strip(said))
        let matched = { (pattern: String) -> String in Rx.first(b, pattern).map { String(b[$0.range]) } ?? b }
        if exact, let e = day.weekdayEnd(b, from: a) { return S(from: e, to: e, rule: "relative", soft: false, phrase: matched(p.endWeekday)) }
        if let v = Rx.ints(b, p.endMonthDay), v.count == 2, DayReader.isMonthDay(v[0], v[1]) {
            // 그 달에 없는 날은 굴린 뒤의 날로 시작과 견준다 — `end` 와 같은 판정
            var e = D(a.y, v[0], v[1]).adding(.day, 0); if e < a { e = D(a.y + 1, v[0], v[1]).adding(.day, 0) }
            return S(from: e, to: e, rule: "absolute", soft: false, phrase: matched(p.endMonthDay))
        }
        if let v = Rx.ints(b, p.endDay), v.count == 1, DayReader.isMonthDay(a.m, v[0]) {
            var e = D(a.y, a.m, v[0]); if e < a { e = D(a.y, a.m, 1).adding(.month, 1); e = D(e.y, e.m, v[0]) }
            return S(from: e, to: e, rule: "absolute", soft: false, phrase: matched(p.endDay))
        }
        if let v = Rx.ints(b, p.endMonth), v.count == 1, (1...12).contains(v[0]) {
            // 「M월 초 · 중순 · 말」의 끝은 그 토막의 끝 날이다 · 시작보다 앞서 끝나면 이듬해다
            let y = SpanReader.monthPart(a.y, v[0], in: said, p).1 < a ? a.y + 1 : a.y
            let (first, last) = SpanReader.monthPart(y, v[0], in: said, p)
            let part = SpanReader.monthPartSaid(b, p)?.end
            return S(from: first, to: last, rule: "absolute", soft: day.isFuzzy(said), phrase: part.map { String(b[..<$0]) } ?? matched(p.endMonth))
        }
        return seasonEnd(b, from: a)
    }
    /// 계절만 말한 끝(「봄부터 가을까지」) — 시작 `a` 뒤로 처음 오는 그 계절이다. 갈래를 받은 지난 일 · 모름의 글에서만 본다(앞일은 `hit` 이 다가오는 계절로 읽는다).
    func seasonEnd(_ b: String, from a: D) -> S? {
        guard year.isTold, direction == .past, let s = words.seasons.first(where: { b.hasPrefix($0.word) }), case let tail = String(b.dropFirst(s.word.count)), tail.isEmpty || Rx.has(tail, "^" + p.countedSoft + "$") else { return nil }
        let (first, last) = [a.y - 1, a.y, a.y + 1].lazy.map { self.season(s.word, in: $0) }.first { $0.1 >= a }!
        return S(from: first, to: last, rule: "relative+season", soft: true, phrase: b)
    }
    /// 끝이 거리로 연 말이면 그 읽음(달의 날이 아니다) — 「N 뒤(의 모임)」는 시작(`a` … `last`)에서 세고 시작이 말한 폭보다 곱게 내지 않는다 ·
    /// 「N일째」는 날까지 선 시작에서 · 「N 전」은 지금에서 센다. 거리뿐인 말이 아니면 nil.
    func distanceEnd(_ said: String, from a: D, through last: D?, now: Date, context: SpokenReading.Context) -> SpokenReading? {
        let b = SpanReader.ungapped(Rx.strip(said))
        let unit = last.flatMap { SpanReader.unit(a, $0) }
        if unit == .day, let g = Rx.groups(b, p.endNthDay), let n = words.distance(g[0]), n.unit == .day {
            let nth = a.adding(.day, n.hi.days - 1)
            return .span(finish(S(from: nth, to: nth, rule: "absolute", soft: false, phrase: b)))
        }
        let since = Rx.has(SpanReader.plainSpaces(SpanReader.ungapped(said)), p.endSince)
        guard since || Rx.has(b, p.endAgo) else { return nil }
        let counted = { (at: D) in self.readOne(said, now: self.day.noon(at.y, at.m, at.d), context: context) }
        guard since else { return readOne(said, now: now, context: context) }
        let read = counted(a)
        guard let last, case .span(let s) = read else { return read }
        var (from, to) = (d(s.from), d(s.to))
        if let unit {
            (from, to) = SpanReader.coarsened(from, to, to: unit)
        } else if case .span(let late) = counted(last) {
            // 달의 토막 · 계절처럼 한 단위가 아닌 시작은 두 끝에서 센다
            to = max(to, d(late.to))
        }
        guard unit == nil || (from, to) != (d(s.from), d(s.to)) else { return read }
        return .span(finish(S(from: from, to: to, rule: s.rule, soft: s.soft || unit == nil, phrase: s.phrase)))
    }

    /// 끝 손이 보는 시작의 마지막 날 — 날까지 선 시작이면 그 날 · 아니면 「부터」 앞 글이 말한 폭으로(못 읽으면 nil).
    /// 부른 쪽의 시작 `a` 가 글의 읽음과 다르면 글의 단위(주 · 달 · 해)만 `a` 에 입힌다 — 글의 날을 섞지 않는다.
    func startLast(_ text: String, from a: D, exact: Bool, now: Date) -> D? {
        if exact { return a }
        guard let head = Rx.groups(text, p.range)?.first, case .span(let s) = readOne(head, now: now, context: .empty) else { return nil }
        if d(s.from) == a { return d(s.to) }
        return SpanReader.unit(d(s.from), d(s.to)).map { DateMath.whole(a, $0).1 }
    }
    /// 끝의 「그해 · 같은 해 · 이듬해 · 다음 해」와 달 · 계절 앞의 「N년 뒤(인)」는 오늘이 아니라 시작의 해에서 센다 — 그 말을 네 자리 해로 바꾼 글(`text`) ·
    /// 바꾼 해(`read`)와 말한 낱말(`said` · 빈칸 없이 — `phrase` 에 되돌린다). 그 말로 열지 않으면 nil.
    func fromStartYear(_ b: String, _ year: Int) -> (text: String, read: String, said: String)? {
        let named = { (m: Range<String.Index>, shift: Int) -> (text: String, read: String, said: String) in
            let read = String(format: "%04d", year + shift) + words.yearSuffix
            return (read + String(b[m.upperBound...]), read, Rx.strip(String(b[m])))
        }
        for (pattern, shift) in [(p.endYearSame, 0), (p.endYearNext, 1)] {
            if let m = Rx.first(b, pattern) { return named(m.range, shift) }
        }
        // 어림수(「두세 해 뒤」)는 한 해로 정해지지 않는다
        guard let m = Rx.first(b, p.endYearCounted), let n = words.distance(m.g[0]), n.unit == .year, !n.approximate, n.lo == n.hi else { return nil }
        return named(m.range, n.hi.months / 12)
    }

    /// 끝 「… M월 D일」 · 「… D일」 · 「… M월」의 앞말이 날을 꾸미기만 하면 날부터의 글, 아니면 그대로 — 앞말에 때 낱말 · 수 · 센 토막이 없고
    /// 마지막 낱말이 ㄴ · ㄹ 받침(「내 생일인 · 처음 만난 · 결혼기념일」)일 때다. 그래야 빠진 해 · 달을 꾸밈말이 없는 끝처럼 시작에서 잇는다.
    func bareEnd(_ b: String) -> String {
        guard let date = Rx.first(b, p.endDateTail) else { return b }
        let lead = Rx.replacing(String(b[..<date.range.lowerBound]), p.endDateFiller, with: "")
        guard let last = lead.split(separator: " ").last, [4, 8].contains(SpanReader.coda(last) ?? 0),
              !lead.unicodeScalars.contains(where: SpanReader.isMark), !Rx.has(lead, p.timeWord), !Rx.has(lead, p.endDateKeeps) else { return b }
        return String(b[date.range.lowerBound...])
    }
}
