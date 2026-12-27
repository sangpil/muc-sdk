import Foundation
import SpokenBase

// 앞 사건에서 센 때 — 「결혼하고 세 달 뒤」 · 「이사하기 사흘 전」. 읽기 앞에 「말한 때 … 센 거리」 토막을 자리표 글자 하나로 바꾸고 그 답을 들어 둔다
//   (기준 시각에서 세지 않는다 — 생년 · 기준 사건으로 읽는 때의 자리 `lifeRead` 가 그 답을 낸다).
//   앞 사건의 날을 안다(맥락의 기준 사건)  : 그 날에서 달력으로 센다. 정밀도는 센 단위(날 · 그 주 · 그 달 · 그 해) · 「쯤 · 두세」는 흐림 · 「안에」는 그 날부터의 구간 · 「전」은 거꾸로.
//   앞 사건의 때만 말했다(「작년에 결혼하고」) : 그 구간을 센 거리만큼 민다(흐림). 맥락의 날이 그 때 안이면 그 날에서.
//   같은 키가 둘 이상                        : 말한 때로 하나가 가려지면 그것 · 아니면 저마다 센 구간을 후보로 묻는다(`conflict`).
//   지난 일인데 센 날이 오늘 뒤다            : 묻는다(`conflict`).
//   날을 모른다                              : 그 키를 묻는다(`needsAnchor`). 키가 없는 사건 · 남의 사건은 말한 때가 없으면 날을 내지 않는다.
//   지난 꼴로 이었다(「결혼했고 두 달 뒤」)    : 뒤 마디가 지난 일이면 위와 같고, 앞일이면 지금에서 센다(`CountedTail.swift`).
//   말한 때가 있는데 거리가 이 글의 일이 일어난 때가 아니다(「작년에 결혼했는데 두 달 뒤에 있을 시험」) : 거리만 가리고 말한 때 그대로 읽는다(`aside`).
//   「A로부터 N 뒤」                          : 말한 때 A 에서 센다 — 뒤에 지난 일이 없으면 밝혀 말한 자리라 센 날이 오늘 뒤여도 묻지 않는다.
//   사건에 맞닿지 않은 거리                  : 앞에 말한 때에서 센다(`CountedSaid.swift`).
//   말한 때는 사건 낱말에 맞닿은 것만이다 — 나이 · 학년도 때다(「서른 살에 결혼했고」). 사이에 다른 말이 끼고 그 사건의 날을 모르면
//     거리만 남겨 `CountedSaid.swift` 의 차례가 센다. 「몇」으로 센 것은 건드리지 않는다.
//   이어 센 때(「결혼하고 한 달 뒤에 임신하고 아홉 달 뒤에」 — 두 토막 사이에 풀이말 하나) : 앞 토막의 때를 뒤 토막 앞 사건의 말한 때로 삼아 거리를 더한다.
//     뒤 토막의 앞 사건에 제 말한 때가 있거나 맥락에 그 날이 하나 있으면 그것에서 센다. 정밀도는 가장 굵은 단위 · 흐림은 하나라도 흐리면 흐림 · 묻기는 그대로 잇는다.

extension SpanReader {
    /// 센 토막 하나의 답 — 자리표 글자의 차례가 이 목록의 자리다.
    struct Counted: Sendable {
        enum Answer: Sendable {
            case span(S)
            case ask(SpokenReading.Ask.Reason, String?, [SpokenReading.Span])
        }
        let answer: Answer
        /// 토막의 글(빈칸 없이) — `phrase` 에는 자리표 대신 이 글을 낸다.
        let phrase: String
        /// 센 자리 — 고름으로 이은 뒤 거리(「사흘 뒤인가 열흘 뒤」)도 여기서 센다.
        let from: Base
    }
    /// 첫 자리표 글자(사용자 정의 영역) — 입력에 있던 것은 걷고 읽는다.
    static let markBase: UInt32 = 0xE000
    static func mark(_ i: Int) -> String { String(UnicodeScalar(markBase + UInt32(i))!) }
    static func isMark(_ c: Unicode.Scalar) -> Bool { (markBase..<0xF8FF).contains(c.value) }
    /// 센 자리도 물을 것도 모르는 토막의 자리표 — 다 센 뒤 `lost` 로 바뀐다.
    static let unknownMark = mark(0x18FE)
    /// 날을 낼 수 없는 센 토막의 자리 — 값은 없지만 그 일의 때가 거기 서 있다.
    static let lost = mark(0x18FF)
    /// 가린 토막의 자리 — 둘레의 낱말이 붙지 않는다.
    static let hole = " " + gap + " "
    /// 말한 글자인가 — 글자 · 수 · 센 토막의 자리표.
    static func isSaid(_ c: Character) -> Bool { c.isLetter || c.isNumber || c.unicodeScalars.contains(where: isMark) }

    /// 사건에 맞닿은 토막 하나 — 맞은 자리 · 앞 말의 끝(이어 주는 꼴과 빈칸) · 센 수 · 흐림 낱말 · 방향.
    private struct Found {
        let whole: Range<String.Index>
        let lead: Range<String.Index>
        let count: String
        let soft: Bool
        let way: Way
        /// 돌(「결혼 10주년」)인가 — 그 앞에 말한 때는 돌이 든 때다.
        var yearly = false
        /// 「…한 지 N 만에 · 입사 N 만에」인가 — 그 앞에 말한 때는 이 사건의 때이거나 뒤의 일의 때다.
        var since = false
        /// 차례로 센 날(「사흘째 되는 날」)인가.
        var nth = false
    }

    /// 센 토막 꼴 하나의 다음 자리 — 글을 바꾸지 않고 앞으로만 가므로, 지나지 않은 자리는 다시 찾지 않는다(긴 글에서 남은 글을 거듭 훑지 않는다).
    struct Upcoming {
        let pattern: String
        private var hit: (range: Range<String.Index>, g: [Range<String.Index>?])?
        private var spent = false

        init(_ pattern: String) { self.pattern = pattern }

        mutating func next(_ s: String, from: String.Index) -> (range: Range<String.Index>, g: [Range<String.Index>?])? {
            if spent || hit.map({ $0.range.lowerBound >= from }) == true { return hit }
            hit = Rx.next(s, pattern, from: from)
            spent = hit == nil
            return hit
        }
    }

    private func nextCounted(_ s: String, from: String.Index, _ upcoming: inout [Upcoming]) -> Found? {
        var best: Found?
        for i in upcoming.indices {
            guard let m = upcoming[i].next(s, from: from), m.g.count >= 4, let lead = m.g[0], let count = m.g[1], let way = m.g[3] else { continue }
            if let b = best, b.whole.lowerBound <= m.range.lowerBound { continue }
            let said = String(s[way]), yearly = Rx.has(said, p.countedYearsWay)
            best = Found(whole: m.range, lead: m.range.lowerBound..<lead.upperBound, count: s[count] + (yearly ? words.yearSuffix : ""),
                         soft: m.g[2] != nil || (m.g.count > 4 && m.g[4] != nil),
                         way: said == words.before ? .before : Rx.has(said, p.withinTail) ? .within : .after, yearly: yearly,
                         since: Rx.has(said, p.againWay) && Rx.has(String(s[m.range.lowerBound..<lead.upperBound]), p.sinceLead), nth: Rx.has(said, p.stepNth))
        }
        return best
    }

    /// 토막 바로 뒤에 이어 센 토막들 — 두 토막 사이의 풀이말이 뒤 토막의 것 하나뿐일 때만(둘이면 나란한 두 일이다).
    private func chained(_ s: String, from: String.Index) -> [Found] {
        var out: [Found] = [], at = from
        while out.count < SpanReader.most, let m = Rx.next(s, p.chainNext, from: at), m.g.count >= 4, let lead = m.g[0], let count = m.g[1], let way = m.g[3] {
            // 끝 낱말(차례 말 「나서 · 지 · 뒤」 밖)은 뒤 토막의 것이고 그 앞에는 풀이말 · 꾸밈말이 없어야 한다
            let said = s[lead].split(separator: " ").map { String($0).trimmingCharacters(in: .punctuationCharacters) }.filter { !Rx.has($0, p.chainMarker) }
            guard !said.dropLast().contains(where: { SpanReader.pastPredicate($0) || Rx.has($0, p.chainPredicate) || Rx.has($0, p.chainAdnominal) }) else { break }
            // 고쳐 말한 거리(「두 달 뒤 말고 석 달 뒤에」)와 제 걸음이 있는 일(「사흘 뒤에도 열흘 뒤에도 앓았고 두 주 뒤에」) 뒤는 잇지 않는다
            let within = Rx.has(String(s[way]), p.withinTail), between = String(s[at..<lead.upperBound])
            guard !(within && Rx.has(String(s[count]), p.countedThisWeek)), !Rx.has(between, p.stepInstead), !Rx.has(between, p.stepAfter), !Rx.has(between, p.stepNamed) else { break }
            out.append(Found(whole: m.range, lead: at..<lead.upperBound, count: String(s[count]),
                             soft: m.g[2] != nil || (m.g.count > 4 && m.g[4] != nil),
                             way: within ? .within : .after, nth: Rx.has(String(s[way]), p.stepNth)))
            at = m.range.upperBound
        }
        return out
    }

    /// 센 토막을 자리표 글자로 바꾼 글 — 답은 `counted` 에 든다. 사건에 맞닿은 거리를 먼저 세고, 남은 거리를 앞에 말한 때에서 센다.
    mutating func countFromEvents(_ text: String, now: Date, context: SpokenReading.Context) -> String {
        let s = Rx.oneSpace(String(String.UnicodeScalarView(text.unicodeScalars.filter { !(SpanReader.markBase..<0xF900).contains($0.value) })))
        let counted = countFromSaid(countFromLinked(s, now: now, context: context), now: now, context: context)
        return counted.replacingOccurrences(of: SpanReader.unknownMark, with: " " + SpanReader.lost + " ")
    }

    /// 사건에 맞닿은 거리(「결혼하고 세 달 뒤」)를 세어 바꾼 글 — 사건의 키도 말한 때도 없는 토막은 그대로 둔다.
    private mutating func countFromLinked(_ s: String, now: Date, context: SpokenReading.Context) -> String {
        var upcoming = [("countedAfter", p.countedAfter), ("countedBefore", p.countedBefore), ("countedNoun", p.countedNoun), ("countedYears", p.countedYears)]
            .filter { words.may($0.0, s) }.map { Upcoming($0.1) }
        var start = s.startIndex   // 이 자리 앞은 다 읽었다
        var out = "", kept = s.startIndex   // 바꾼 글 · 원문에서 거기 옮긴 자리
        var passed: String.Index?   // 앞에 말한 때에서 세게 둔 마지막 거리의 끝
        var seen: Seen = (s.startIndex, nil)
        // 토막을 새 글자로 바꾸고 그 뒤부터 읽는다
        func swap(_ piece: Range<String.Index>, _ new: String) {
            out += s[kept..<piece.lowerBound] + new
            kept = piece.upperBound
            start = piece.upperBound
        }
        while counted.count < SpanReader.most, let found = nextCounted(s, from: start, &upcoming) {
            let past = found.whole.upperBound, lead = String(s[found.lead])
            // 「이 주 안에」는 두 주인지 이번 주인지 갈리지 않아 세지 않는다
            guard !(found.way == .within && Rx.has(found.count, p.countedThisWeek)) else { start = past; continue }
            let front = front(s, from: start, found, &seen, now: now, context)
            // 「…기 N 전」의 모르는 말은 「떠나기」인지 「딸기」인지 갈리지 않는다 — 맞닿아 말한 때가 있을 때만 센다
            if front.said == nil, Rx.has(lead, p.anyBefore), !Rx.has(lead, p.knownBefore), front.event == nil, !front.school { start = past; continue }
            let after = Rx.has(lead, p.pastLinkTail) ? linkedTail(s[past...]) : .past
            // 「…하면」은 셀 날을 알 때만 이 셈이다 · 「작년에 결혼 30주년」의 작년은 돌이 든 때라 말한 때 그대로 읽는다
            let known = front.said != nil || front.school || !Rx.has(lead, p.ifLink) || !base(front.event, said: nil, context).days.isEmpty
            // 「이사했고, 퇴사하고 한 달 뒤에」 — 맞닿은 사건의 날을 모르면 그 앞의 기록에서 세지 않는다. 말한 때가 있으면 `countFromSaid` 가 그 때에서 센다
            if front.said == nil, front.event == nil, !front.school, after == .past, let at = strangeEvent(s[start..<front.head]), !saysTime(before: s[start..<at], now: now, context, own: false) {
                swap(at..<past, SpanReader.unknownMark)
                continue
            }
            // 아직 오지 않은 돌(「결혼 10주년을 준비했다」)은 이 글의 때가 아니다
            if found.yearly && (front.told || Rx.has(String(s[found.lead.upperBound...].prefix(SpanReader.tailReach)), p.yearsAhead)) || front.said == nil && !front.school && front.event == nil && after == .past || !known {
                start = past
                continue
            }
            if after == .past || after == .ahead, found.way == .after, !found.yearly, !Rx.has(String(s[past...].prefix(8)), p.stepEnd), leaves(s, front, from: start, after: out.last.flatMap { $0.unicodeScalars.contains(where: SpanReader.isMark) ? ($0, kept) : nil }, passed: passed == start, now: now, context) {
                start = past
                passed = past
                continue
            }
            if let piece = hidden(s, found, front, after, now: now) {
                swap(piece, SpanReader.hole)
                continue
            }
            if front.said == nil, front.school {
                swap(front.start..<past, keep(.ask(.needsBirth, nil, []), s[front.start..<past], from: base(nil, said: nil, context)))
                continue
            }
            let links = chained(s, from: past)
            guard !([found] + links).contains(where: { Rx.has($0.count, p.countedFew) }), let first = words.distance(found.count, nth: found.nth) else {
                // 「몇」으로 센 것은 세지 않는다 — 이어 센 토막이 있으면 그 때도 모르니 함께 가린다(기준 시각에서 세지 않는다) · 말한 때가 있으면 `countFromSaid` 가 가른다
                if let last = links.last, !front.told { swap(front.start..<last.whole.upperBound, SpanReader.unknownMark) } else { start = past }
                continue
            }
            var (from, total, end) = carried(s, found, first, links, front, now: now, context)
            let early = outruns(from, s[end...], now: now)
            from.stated = from.stated && !saysPast(after: s[end...])
            guard let reached = early ? .ask(.conflict, from.key, []) : answer(from, total, phrase: Rx.strip(String(s[front.start..<end])), now: now) else {
                // 남의 사건 · 다시 겪은 사건에 말한 때가 없다 — 날을 내지 않는다
                swap(front.start..<end, SpanReader.unknownMark)
                continue
            }
            // 「어제 헤어진 지 1년 만에 봤다」 — 말한 때에서 세면 앞날이니 그 때는 뒤의 일의 때다
            if found.since, front.told, links.isEmpty, !early, case .ask(.conflict, _, let days) = reached, days.isEmpty {
                swap(front.head..<past, SpanReader.hole)
                continue
            }
            let (answer, more) = narrowed(reached, total, s[end...], now: now)
            let piece = front.start..<s.index(end, offsetBy: more)
            swap(piece, keep(answer, s[piece], from: from))
        }
        return out + s[kept...]
    }

    /// 이 토막을 앞에 말한 때에서 세게 둘 것인가(`countFromSaid`) — 사건의 날도 거기 맞닿은 때도 모르는데 그 앞에 말한 때가 있거나(「작년 3월에 작은 집으로 이사하고 두 달 뒤」)
    ///   그렇게 둔 거리에 이어 센 것이다(`passed` — 「… 두 달 뒤에 취직하고 한 달 뒤에」) · 사건의 때가 앞의 때에서 간 것이면(「… 이사했다. 두 달 뒤에 · 이듬해에 취직하고 1년 뒤에」) 그 걸음부터 센다.
    ///   앞에 센 토막(`last` = 그 자리표와 끝) 뒤의 거리에 이은 것(「결혼하고 한 달 뒤에 바빠서 쉬고 두 달 뒤에 떠나고 한 달 뒤에」)도 그 토막부터 센다.
    ///   그 토막에 열린 채 이어진 사건(「한 달 뒤에 직장을 바꿔서 이사하고」)의 기록이 그 때보다 이르면 그 기록은 이 사건이 아니다 — 앞의 때부터 센다.
    private func leaves(_ s: String, _ front: Front, from start: String.Index, after last: (mark: Character, end: String.Index)?, passed: Bool, now: Date, _ context: SpokenReading.Context) -> Bool {
        if front.stepped { return true }
        let last = last.flatMap { s.index($0.end, offsetBy: SpanReader.originReach, limitedBy: front.start) == nil ? $0 : nil }
        if let said = front.said {
            guard front.told, Rx.has(said.phrase, p.stepAfter) || Rx.has(said.phrase, p.stepNamed) else { return false }
            return last != nil || saysTime(before: s[..<front.start], now: now, context, own: false)
        }
        let before = s[start..<front.start], days = base(front.event, said: nil, context).days
        if let last, let time = answered(last.mark), isEarlier(days, than: time, between: s[last.end..<front.start]) { return true }
        guard !front.school, days.isEmpty || steps(before) else { return false }
        return saysTime(before: before, now: now, context) || passed && !passes(before)
    }

    /// 센 답을 들어 두고 그 자리표를 낸다.
    mutating func keep(_ answer: Counted.Answer, _ said: some StringProtocol, from: Base) -> String {
        counted.append(Counted(answer: answer, phrase: Rx.strip(String(said)), from: from))
        return SpanReader.mark(counted.count - 1)
    }

    /// 센 토막의 앞 말 — 이 문장의 처음부터 센 수 앞까지에서 읽은 사건과 거기 맞닿은 말한 때.
    private struct Front {
        /// 말한 때나 사건 낱말이 시작하는 자리 · 센 수 앞.
        let start, head: String.Index
        let event: (key: String?, again: Bool, end: Bool, at: Int)?
        /// 말한 때 — 없으면 생년에서 센 학교의 때 · 밝혀 말한 때가 끝나는 자리.
        let said: S?, saidEnd: String.Index?
        /// 말한 때를 밝혔는가 · 학교의 처음과 끝인가 · 「A로부터」인가 · 그 때가 걸음이 닿은 때인가(「3월에 이사하고 이듬해에 결혼하고」 · 「이듬해 5월에 결혼하고」).
        let told, school, stated, stepped: Bool
    }
    private func front(_ s: String, from start: String.Index, _ found: Found, _ seen: inout Seen, now: Date, _ context: SpokenReading.Context) -> Front {
        let head = found.lead.upperBound, before = String(s[start..<head])
        let open = Rx.all(before, p.sentenceEnd).last.map { s.index(start, offsetBy: before.distance(from: before.startIndex, to: $0.upperBound)) } ?? start
        let segment = String(s[open..<head]), event = countedEvent(segment)
        // 「A로부터」의 A 는 「로부터」 앞까지다 — 「안에」는 구간이라 앞 낱말의 단위까지만 본다
        let stated = event == nil && found.way != .within ? Rx.first(segment, p.fromWord).map { segment.distance(from: segment.startIndex, to: $0.range.lowerBound) } : nil
        let school = event == nil ? schoolTime(segment, context) : nil
        let at = event.map { wordStart(segment, $0.at) } ?? stated ?? school?.at ?? eventWord(segment, max(0, s.distance(from: open, to: found.lead.lowerBound)))
        // 문장이 아주 길면 사건에 맞닿은 때가 든 끝의 토막만 본다
        let far = wordStart(segment, max(0, at - SpanReader.originReach)), lead = String(segment.prefix(at).dropFirst(far)), near = s.index(open, offsetBy: far)
        var told = saidTime(lead, now: now) ?? (event == nil ? nil : lifeTime(lead, context)), stepped = told?.time.parts.last.map { steps(lead.dropFirst($0.upperBound)) } ?? false
        if let x = told {
            // 바로 앞이 걸음인 작은 때(「그해 5월에 · 이듬해 5월에」)는 그 걸음이 닿은 때 안의 것이다 · 그 밖의 해 없이 말한 때의 해는 앞 문장의 때를 잇는다(「3월에 이사했다. 5월에 취직했고 …」)
            let own = String(lead.dropFirst(x.at)), small = x.time.bare || [p.stepNarrow, p.stepDay, p.stepWeekday].contains { Rx.has(own, $0) }
            if small, steps(lead.prefix(x.at)) { stepped = true } else if x.time.bare, let year = earlier(s, before: near, &seen, now: now, context) { told = saidTime(lead, now: now, after: year) }
        }
        let first = told.map { s.index(near, offsetBy: $0.at) } ?? s.index(open, offsetBy: school.flatMap { $0.time == nil ? nil : $0.at } ?? at)
        return Front(start: first, head: head, event: event, said: told?.time ?? school?.time, saidEnd: told?.time.parts.last.map { s.index(near, offsetBy: $0.upperBound) }, told: told != nil, school: school != nil, stated: stated != nil, stepped: stepped)
    }

    /// 자리 `to` 앞에 말한 가장 가까운 때.
    private typealias Seen = (to: String.Index, time: S?)
    /// 자리 `i` 앞에 말한 가장 가까운 때 — 이미 본 데의 답은 들고 가고 그 뒤만 본다(긴 글을 거듭 훑지 않는다).
    private func earlier(_ s: String, before i: String.Index, _ seen: inout Seen, now: Date, _ context: SpokenReading.Context) -> S? {
        if seen.to < i {
            if let found = lastOrigin(s, seen.to..<i, after: seen.time, now: now, context: context) { seen.time = found.origin?.span }
            seen.to = i
        }
        return seen.time
    }

    /// 세지 않고 가릴 토막 — 셀 것이면 nil.
    ///   말한 때가 곧 「N 되는 날」이거나(`namesTheDay`) 쉼표로 끊은 때면(「2080년 3월, 입사한 지 두 달 만에 그만뒀다」 — 뒤에 말한 일의 때다) 거리만 가린다.
    ///   말한 때가 있는데 거리가 이 글의 일이 일어난 때가 아니면(`aside`) 거리만 가린다 — 앞일의 글이면 지난 때를 가려 지금에서 읽게 한다.
    ///   앞날의 때에서 센 계획 · 맞닿아 센 날이 앞날인 것(「졸업한 지 50년 되는 해에 … 파내기로 했다」)은 그 때에서 센다.
    ///   지난 꼴로 이은 뒤가 앞일이면 앞 마디만 가려 지금에서 읽게 하고, 둘로 읽히면 센 거리까지 가려 때를 내지 않는다.
    private func hidden(_ s: String, _ found: Found, _ front: Front, _ after: LinkedTail, now: Date) -> Range<String.Index>? {
        let past = found.whole.upperBound
        if let end = front.saidEnd, namesTheDay(s, from: end, to: past) || Rx.has(String(s[front.start..<front.head]), p.wholeTime) { return front.head..<past }
        if let said = front.said, let why = aside(s[past...], before: String(s[front.start..<front.head])) {
            let coming = said.from > d(now), ahead = direction == .future && !coming && why != .unreal
            let counts = coming && why == .told || ahead && !Rx.has(String(s[found.lead]), p.pastLinkTail) && reaches(found, from: said, now: now)
            if !counts { return ahead ? front.start..<front.head : front.head..<past }
        }
        return after == .past ? nil : front.start..<(after == .ahead ? front.head : past)
    }

    /// 첫 토막에 이어 센 토막들의 거리를 더한 것 — 재는 곳 · 거리 · 센 데까지의 끝. 뒤 토막의 앞 사건에 제 때가 있으면 그것에서 새로 센다.
    private func carried(_ s: String, _ found: Found, _ first: Distance, _ links: [Found], _ front: Front, now: Date, _ context: SpokenReading.Context) -> (from: Base, total: Total, end: String.Index) {
        var from = base(front.event, said: front.said, context), total = Total(), at = found.whole.upperBound
        from.stated = front.stated
        total.add(first, found.way, soft: found.soft)
        // 이어 센 때는 앞 토막이 세기 시작한 때보다 이르지 않다(「전」으로 센 첫 토막은 닿은 때부터)
        var floor = from.days.first ?? from.said?.from
        if found.way == .before, case .span(let reached)? = answer(from, total, phrase: "", now: now, direct: true) {
            floor = floor.map { min($0, reached.from) }
        }
        for link in links {
            guard let n = words.distance(link.count, nth: link.nth) else { break }
            let between = String(s[at..<link.lead.upperBound]), own = countedEvent(between)
            let bare = Rx.replacing(between, p.countedGap, with: "")
            let ownAt = own.map { wordStart(between, $0.at) } ?? eventWord(bare, bare.count)
            let head = String(between.prefix(ownAt))
            var ownSaid = saidTime(head, now: now)
            // 해 없이 말한 때(「두 달이 지나, 5월에 결혼하고」)는 여기까지 센 때를 잇는다
            if ownSaid?.time.bare == true, case .span(let reached)? = answer(from, total, phrase: "", now: now, direct: true) { ownSaid = saidTime(head, now: now, after: reached) }
            let next = base(own, said: ownSaid?.time, context)
            if ownSaid != nil || next.key != nil && next.days.count == 1 && floor.map({ next.days[0] >= $0 }) ?? true {
                (from, total) = (next, Total())
                floor = from.days.first ?? from.said?.from
            } else if next.days.count > 1, case .span(let reached)? = answer(from, total, phrase: "", now: now, direct: true) {
                // 같은 키가 둘 이상이면 앞 토막의 때 안의 것이 하나일 때 그 날에서
                let inner = next.days.filter { $0 >= reached.from && $0 <= reached.to }
                if inner.count == 1 {
                    (from, total) = (Base(key: next.key, days: inner, said: nil), Total())
                    floor = inner[0]
                }
            }
            total.add(n, link.way, soft: link.soft)
            at = link.whole.upperBound
        }
        return (from, total, at)
    }

    /// 글의 끝 마디가 앞의 때에서 간 걸음(「이듬해에 · 다음 날」)을 말했는가 — 뒤의 사건은 그 때의 일이다.
    func steps(_ s: Substring) -> Bool {
        let text = String(s)
        return Rx.all(text, p.stepNamed).last.map { !passes(text[$0.upperBound...]) } ?? false
    }
    /// 거리에 맞닿은 사건이 기록에 없는 것이고 그 앞에서 다른 일이 끝났으면(「이사했고, 퇴사하고」) 그 사건 낱말의 처음 — `before` = 그 거리 앞의 글. 열린 채 이은 것(「아파서 입원하고」)은 앞의 일부터 한 흐름이다.
    private func strangeEvent(_ before: Substring) -> String.Index? {
        let near = String(before.suffix(SpanReader.near)), t = Rx.strip(near)
        guard let x = Rx.first(t, p.strangeEvent) else { return nil }
        let left = near.distance(from: SpanReader.unstripped(near, x.range, in: t).lowerBound, to: near.endIndex), at = before.index(before.endIndex, offsetBy: -left)
        return ends(before[..<at]) ? at : nil
    }
    /// 글에서 일 하나가 끝났는가 — 지난 꼴로 맺었거나(「이사했고」) 문장이 끝났다.
    private func ends(_ s: Substring) -> Bool { s.split(separator: " ").contains { SpanReader.pastPredicate($0.trimmingCharacters(in: .punctuationCharacters)) } || Rx.has(String(s), p.sentenceEnd) }
    /// 때 `time` 에서 열린 채 이어진 사건(`between` = 그 사이의 글)인데 기록의 날 `days` 가 모두 그 때보다 이른가.
    func isEarlier(_ days: [D], than time: S, between: Substring) -> Bool { !days.isEmpty && days.allSatisfy { $0 < time.from } && !ends(between) }
    /// 자리표 글자에 든 센 답의 구간.
    private func answered(_ mark: Character) -> S? {
        guard let i = mark.unicodeScalars.first.map({ Int($0.value) - Int(SpanReader.markBase) }), counted.indices.contains(i), case .span(let x) = counted[i].answer else { return nil }
        return x
    }
    /// 글이 다른 일이나 다른 문장을 지나는가.
    func passes(_ s: Substring) -> Bool { closes(in: s) || Rx.has(String(s), p.sentenceEnd) }

    /// 말한 때에서 센 날이 오늘 뒤인가.
    private func reaches(_ found: Found, from said: S, now: Date) -> Bool {
        guard let n = words.distance(found.count, nth: found.nth) else { return false }
        var t = Total()
        t.add(n, found.way, soft: false)
        return t.early(from: said.from) > d(now)
    }

    /// 앞 사건과 말한 때에서 재는 곳 — 다시 겪은 사건은 그 키의 날이 하나뿐이면 그 날이 아니다(둘 이상이면 저마다 센 후보로 묻는다).
    func base(_ event: (key: String?, again: Bool, end: Bool, at: Int)?, said: S?, _ context: SpokenReading.Context) -> Base {
        let key = event.flatMap { e in e.again && e.key.map({ anchors($0, context).count }) ?? 0 < 2 ? nil : e.key }
        let end = event?.end ?? false
        let days = (key.map { anchors($0, context) } ?? []).compactMap { end ? $0.end : $0.start }.map(d).sorted()
        let near = said.map { s in days.filter { inside($0, s) } } ?? days
        return Base(key: key, days: near, said: said, again: event?.again ?? false && near.first == days.first)
    }

    /// 앞 말의 끝에 선 사건 — 키(남의 사건이면 nil) · 다시 겪었나 · 끝에서 세는가 · 사건 낱말이 시작하는 글자 자리.
    func countedEvent(_ segment: String) -> (key: String?, again: Bool, end: Bool, at: Int)? {
        let bare = Rx.replacing(segment, p.countedGap, with: ""), e = Rx.strip(bare)
        for (owner, row) in words.afterForms {
            guard let x = Rx.first(e, row.pattern) else { continue }
            let event = SpanReader.unstripped(bare, x.range, in: e)
            let at = bare.distance(from: bare.startIndex, to: event.lowerBound)
            // 다시 겪은 것을 이르는 말은 이 사건에 걸친 것만이다(「둘째를 낳고 이사하고」의 둘째는 이사의 말이 아니다)
            let again = Rx.all(bare, p.countedAgain).contains { $0.lowerBound <= event.lowerBound && event.lowerBound < $0.upperBound }
            let who = String(e[..<x.range.lowerBound])
            let others = belongsToOther(who, shared: owner.shared == true)
            return (others ? nil : owner.key, again, row.end ?? false, at)
        }
        return nil
    }

    /// 글자 자리 `i` 가 든 낱말의 처음.
    private func wordStart(_ s: String, _ i: Int) -> Int {
        let head = s.prefix(i)
        return head.lastIndex(of: " ").map { head.distance(from: head.startIndex, to: $0) + 1 } ?? 0
    }
    /// 키가 없는 사건의 낱말 처음 — 이어 주는 꼴(`i` 부터)이 따로 선 차례 말(「나서 · 뒤」)이면 그 앞 낱말부터다.
    private func eventWord(_ s: String, _ i: Int) -> Int {
        let at = wordStart(s, i)
        guard at > 1, Rx.has(String(s.dropFirst(at)), p.countedMarker) else { return at }
        let before = wordStart(s, at - 1)
        // 「입사 한 지」의 「한」은 앞 낱말에 붙고 「3월에 간 지」의 「간」은 홀로 선 일이다
        let own = Rx.has(String(s.dropFirst(at)), p.goneSince) && Rx.has(Rx.strip(String(s.prefix(at).dropFirst(before))), p.objectWord)
        return own ? at : before
    }

    /// 사건 낱말 앞의 나이 · 학년(「서른 살에 · 고3 때」) — 마지막 것이 사건에 맞닿았을 때만.
    func lifeTime(_ head: String, _ context: SpokenReading.Context) -> (time: S, at: Int)? {
        let near = String(head.suffix(SpanReader.originReach))
        guard let x = lifeTimes(near, context, events: false).last, Rx.has(String(near.dropFirst(x.at.upperBound)), p.countedTight) else { return nil }
        return (x.time, head.count - near.count + x.at.lowerBound)
    }

    /// 사건 낱말 앞의 말한 때 — 마지막 것이 사건에 맞닿았을 때만. `known` = 이 글 앞에서 안 때(해를 잇는다).
    private func saidTime(_ head: String, now: Date, after known: S? = nil) -> (time: S, at: Int)? {
        guard let x = saidTimes(head, now: now, after: known).last, let first = x.parts.first?.lowerBound, let end = x.parts.last?.upperBound, Rx.has(String(head.dropFirst(end)), p.countedTight) else { return nil }
        return (x, first)
    }
}
