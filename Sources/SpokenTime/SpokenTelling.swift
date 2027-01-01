import Foundation

// 글의 갈래를 받는 부름 — 벌어진 일 · 앞일 · 모름. `Direction` 은 해를 정하는 근거가 아니어서(기본값이 지난 일이다) 1월에 「12월에 이사했다」를 읽으면 아직 오지 않은 12월이 된다.
// 글의 갈래를 아는 쪽은 이 부름으로 읽는다. `direction:` 을 받는 부름의 답은 그대로다.

extension SpokenReading {
    /// What the sentence tells of — something that happened, something ahead, or not known. The caller passes it from its own classification of the sentence.
    /// Unlike `Direction`, it settles the year of a time said without one: a month, a month and day, a season or a named day ("in December · on Children's Day").
    /// 글이 말하는 일의 갈래 — 부르는 쪽이 제 분류로 넘긴다. `Direction` 과 달리 해를 말하지 않은 달 · 달과 날 · 계절 · 이름 있는 날의 해를 정한다. 말한 해(「2085년 12월」)와 「올해 · 작년 · 내년」은 어느 갈래에서도 그대로다.
    /// 열린 꼴이다(아는 낱말 + 모르는 낱말도 그대로 든다) — 모르는 갈래는 `unknown` 으로 읽는다.
    public struct Telling: RawRepresentable, Sendable, Hashable, Codable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        /// It happened. The latest one that has begun: on 1 January "in December" is last December.
        /// 벌어진 일 — 이미 시작한 마지막 그때다(1월 1일의 「12월에 이사했다」 = 지난해 12월 · 구간도 같다 — 「10월 5일부터 지금까지」). 앞날의 일을 잡아 둔 말의 때(「12월 25일 공연을 예약했다 · 5월에 이사하기로 했다」)는 앞날이다.
        public static let happened = Telling(rawValue: "happened")
        /// It is ahead. The same answers as `Direction.future`, except that "this May" said after May is next year's and February 29 is the next one there is.
        /// 앞일 — `Direction.future` 와 같은 답이다. 다만 「이번 5월 · 이번 봄」도 다가오는 것이고(12월의 「이번 5월에 갈 거야」 = 이듬해 5월), 「금년」은 올해, 2월 29일은 그 날이 있는 다음 해다.
        public static let ahead = Telling(rawValue: "ahead")
        /// Not known. This year's, and when that has not come yet and last year's is closer, both are asked about (`conflict`, the past one first).
        /// 모름 — 올해의 그때인데, 아직 오지 않았고 지난해의 것이 더 가까우면 둘을 묻는다(`conflict` · 지난 것 · 앞의 것 차례). 지금 하고 있는 일의 시작(「9월부터 배우고 있다」)은 벌어진 일로 읽는다.
        public static let unknown = Telling(rawValue: "unknown")
        /// 이 SDK 가 아는 낱말 — 차례 그대로.
        public static let known: [Telling] = [.happened, .ahead, .unknown]
        public init(from decoder: Decoder) throws { rawValue = try decoder.singleValueContainer().decode(String.self) }
        public func encode(to encoder: Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(rawValue) }
    }

    /// 문장 하나를 그 언어로, 그 갈래의 글로 읽는다 — 해를 말하지 않은 때의 해를 갈래가 정한다(`Telling`).
    /// 홀로 선 계절(「봄에 이사했다」)과 아직 오지 않은 이름 있는 날(1월의 「어린이날에 놀러 갔다」)도 읽는다. 나머지 인자와 답은 `direction:` 을 받는 `read` 와 같다.
    /// In English a time said without its year keeps only the past candidate (the one under way, when there is one) for `happened` and only what is under way or coming for `ahead`; `unknown` asks about both. A clause that tells of something ahead ("I got a boat and will sail it in May", "the party is Saturday") asks even for `happened`.
    public static func read(_ sentence: String, language: String, now: Date, zone: TimeZone, context: Context = .empty, telling: Telling) -> SpokenReading {
        guard let reader = TimeReaders.all[language] else { return .ask(Ask(reason: .unreadLanguage, anchorKey: nil, rule: "none")) }
        return reader.read(sentence, now: now, zone: zone, context: context, hint: .telling(telling))
    }

    /// 문장 하나를 그 언어로, 그 갈래의 글로 읽은 날 하나 — 같은 갈래의 `read` 가 낸 저장 꼴이다(묻는 글은 nil).
    public static func day(_ sentence: String, language: String, now: Date, zone: TimeZone, telling: Telling) -> Day? {
        TimeReaders.all[language]?.day(sentence, now: now, zone: zone, hint: .telling(telling))
    }

    /// 문장이 그 언어로 말한 끝 날 — 시작과 갈래에 맞춘 것. 빠진 해는 시작에서 잇는다(「12월부터 2월까지」의 2월은 시작 뒤로 처음 오는 2월이다). `start` 가 nil 이면 벌어진 일 · 모름은 같은 갈래의 `day` 에서 잇고, 그 글이 둘을 묻는 글이면 nil 이다.
    public static func end(_ sentence: String, language: String, start: Day?, now: Date, zone: TimeZone, telling: Telling) -> Day? {
        ended(sentence, language, start, now: now, zone: zone, telling) { $0.end(sentence, start: $1, now: now, zone: zone, hint: $2) }
    }

    /// 문장이 그 언어로 말한 기간의 끝 — 시작과 갈래에 맞춘 것. 「지금까지」와 길이는 넘긴 `now` 와 `start` 에서 센다. `start` 가 nil 이면 벌어진 일 · 모름은 같은 갈래의 `day` 에서 잇고, 그 글이 둘을 묻는 글이면 nil 이다.
    public static func ending(_ sentence: String, language: String, start: Day?, now: Date, zone: TimeZone, telling: Telling) -> Ending? {
        ended(sentence, language, start, now: now, zone: zone, telling) { $0.ending(sentence, start: $1, now: now, zone: zone, hint: $2) }
    }

    /// 끝을 잇는 시작을 세우고 읽는다 — 받지 않았으면 벌어진 일 · 모름의 글은 같은 갈래로 읽은 날이고(「12월부터 2월까지」의 2월은 그 12월 뒤의 것이다), 그 글이 둘을 묻는 글이면 끝도 정하지 않는다.
    private static func ended<End>(_ sentence: String, _ language: String, _ start: Day?, now: Date, zone: TimeZone, _ telling: Telling,
                                   by read: (any LanguageTimeReader, Day?, TimeHint) -> End?) -> End? {
        guard let reader = TimeReaders.all[language] else { return nil }
        let hint = TimeHint.telling(telling)
        guard start == nil, telling != .ahead else { return read(reader, start, hint) }
        let day = reader.day(sentence, now: now, zone: zone, hint: hint)
        if day == nil, case .ask(let a) = reader.read(sentence, now: now, zone: zone, context: .empty, hint: hint), a.reason == .conflict { return nil }
        return read(reader, day, hint)
    }
}
