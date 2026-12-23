import Foundation
import SpokenBase

extension DayReader {
    /// 끝 날 — 말한 끝만: 「A부터 B까지」 = B(빠진 해 · 달은 시작에서 잇고 이은 끝이 시작보다 앞이면 빠진 쪽의 윗 단위를 하나 올린다 — 「D일」 · 「M월 D일」 · 「M월」) ·
    /// 「N박」 = 시작 + N일(시작이 exact 일 때만) · 그 밖은 nil.
    /// 시작은 그 연 · 월 · 일로 센다(다른 시간대에서 지은 날이어도 날이 어긋나지 않게).
    func resolveEnd(_ text: String, start: SpokenReading.Day?, now: Date, future: Bool = false, counted: SpanReader? = nil) -> SpokenReading.Day? {
        statedEnd(text, start: start, now: now, future: future, counted: counted)?.day
    }

    /// 달력에 있는 날인가 — 저장 꼴에서 읽은 시작이 달력 밖(해 0 · 10000 넘음 · 월 13 · 일 99)이면 날을 셈하지 않는다.
    static func inCalendar(_ s: SpokenReading.Day) -> Bool {
        (1...9999).contains(s.year) && (1...12).contains(s.month) && (1...SpanReader.D.last(s.year, s.month).d).contains(s.day)
    }

    /// `resolveEnd` 의 몸 — 읽은 끝과 그것이 「N박」으로 센 끝인가(`nights`) · 달력에 없는 시작은 nil. `counted` = 글의 자리표 답을 든 손.
    func statedEnd(_ text: String, start: SpokenReading.Day?, now: Date, future: Bool, counted: SpanReader? = nil) -> (day: SpokenReading.Day, nights: Bool)? {
        if let s = start, !DayReader.inCalendar(s) { return nil }
        let reader = counted ?? SpanReader(zone: zone, words: words, direction: future ? .future : .past)
        let spaced = reader.settled(text, now: now), t = Rx.strip(spaced)
        let before = { (e: SpokenReading.Day, s: SpokenReading.Day) in (e.year, e.month, e.day) < (s.year, s.month, s.day) }
        let until = Rx.groups(t, p.fromUntil)?.first.map { g -> String in
            let said = Rx.groups(spaced, p.fromUntil)?.first ?? g, bare = reader.bareEnd(said)
            return bare == said ? joined(g, said) : Rx.strip(bare)
        }
        if let end = until ?? reader.tilde(SpanReader.plainSpaces(reader.compared(spaced, now: now)), now: now)?.until {
            var b = end.replacingOccurrences(of: SpanReader.gap, with: "")
            if let s = start, let named = reader.fromStartYear(end, s.year) { b = named.replacingOccurrences(of: SpanReader.gap, with: "").replacingOccurrences(of: " ", with: "") }
            if let s = start, let v = Rx.ints(b, p.endDay), v.count == 1 {
                var e = make(noon(s.year, s.month, v[0]), .exact)
                if before(e, s) { e = make(noon(s.year, s.month + 1, v[0]), .exact) }
                return (e, false)
            }
            if let s = start, let v = Rx.ints(b, p.endMonthDay), v.count == 2 {
                var e = make(noon(s.year, v[0], v[1]), .exact)
                if before(e, s) { e = make(noon(s.year + 1, v[0], v[1]), .exact) }
                return (e, false)
            }
            // 해 없는 달만(「M월」 · 달 안의 때 표지는 붙어도 된다) — 해는 시작에서 잇고, 이은 끝의 달이 시작의 달보다 앞이면 한 해 올린다(방향과 상관없이)
            if let s = start, let v = Rx.ints(b, p.endMonth), v.count == 1, (1...12).contains(v[0]),
               let r = resolve(b, now: now, future: future), r.month == v[0] {
                let y = v[0] < s.month ? s.year + 1 : s.year
                return (make(noon(y, r.month, r.day), r.precision), false)
            }
            // 그 밖의 끝은 끝 쪽 제 꼴 — 날 하나 읽기와 같은 읽음(두 자리 해 · 연대 포함 · 연대 끝은 그 연대 첫 날)
            return reader.storedDay(b, now: now).map { ($0, false) }
        }
        if let s = start, s.precision == .exact, let v = Rx.ints(t, p.nights), v.count == 1 {
            return cal.date(byAdding: .day, value: v[0], to: noon(s.year, s.month, s.day)).map { (make($0, .exact), true) }
        }
        return nil
    }

    /// 기간 신호 — 「N박」(낱말 경계 · 빈칸을 뺀 글에서) · 기간 낱말(빈칸을 하나로 줄인 원문에서 — 낱말 사이 빈칸이 뜻을 가른다) ·
    /// 문장의 때를 여는 달력 물결(「3월 2일~9일」).
    static func spanSignal(_ text: String, words: Words) -> Bool {
        let spaced = Rx.oneSpace(text)
        if Rx.has(Rx.strip(text), words.patterns.nights) || Rx.has(spaced, words.patterns.spanWords) { return true }
        // 달력 물결 — 물결이 문장의 때를 구간으로 여는지는 어느 해 · 어느 달에 없는 날(2월 29일 · 다음 달 31일)에서만 기준 날을 탄다.
        // 29 · 30 · 31일이 선 글만 여러 기준 날로 본다(윤년이 저마다 올해 · 작년 · N년 뒤 …에 들게 네 해씩 둘 — 한쪽이 윤년이 아닌 백 년에 닿아도 다른 쪽이 든다) — 하나에서라도 서면 신호다
        guard Rx.has(spaced, words.patterns.tilde), Rx.has(spaced, words.patterns.calendarTilde) else { return false }
        let utc = TimeZone(secondsFromGMT: 0)!, reader = SpanReader(zone: utc, words: words, direction: .past), plain = SpanReader.plainSpaces(text)
        let years = [(2081, 1), (2079, 12), (2080, 12), (2082, 12), (2087, 12), (2088, 12), (2089, 12), (2090, 12)]
        return years.prefix(Rx.has(spaced, words.patterns.lateDay) ? years.count : 1).contains { y, m in
            let now = reader.day.noon(y, m, 1)
            return reader.tilde(reader.compared(reader.settled(plain, now: now), now: now), now: now) != nil
        }
    }
}

extension SpanReader {
    /// 끝의 「그해 · 같은 해 · 이듬해 · 다음 해」는 오늘이 아니라 시작의 해에서 센다 — 그 낱말을 해로 바꾼 글, 그 낱말로 열지 않으면 nil.
    func fromStartYear(_ b: String, _ year: Int) -> String? {
        for (pattern, shift) in [(p.endYearSame, 0), (p.endYearNext, 1)] {
            if let m = Rx.first(b, pattern) { return "\(year + shift)\(words.yearSuffix)" + String(b[m.range.upperBound...]) }
        }
        return nil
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
