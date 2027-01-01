import Foundation

// 말한 끝 — `SpokenReading.end` 가 말한 끝 날만 내는 것(「A부터 B까지」 · 「N박」)에 더해, 끝 날 없이 말한 기간의 끝(「반년 동안」 · 「10월 5일부터 지금까지」)을 읽고
// 그 끝을 **말했는가 · 읽어 냈는가**를 함께 낸다. `end` 의 답은 그대로다(말한 끝만 — 지어내지 않는다) · 이 손은 그 위에 길이로 센 끝을 얹는다.

extension SpokenReading {
    /// 문장이 말한 기간의 끝 — 끝 날과 그 끝을 어떻게 읽었는지.
    public struct Ending: Sendable, Hashable, Codable {
        /// 끝 날 — 기간 안의 마지막 날(포함). 길이로 센 끝의 정밀도는 시작의 것을 따르고 「지금까지」는 `exact` 다 · 말한 끝은 그 끝의 제 정밀도다.
        public let day: Day
        /// 끝을 어떻게 읽었나.
        public let basis: Basis
        /// 문장이 끝을 말했는가 — 끝 날(`said`)이나 「지금」(`now`)을 말했으면 참이고, 길이로 센 끝(`length`)이면 거짓이다.
        public var isStated: Bool { basis == .said || basis == .now }

        public init(day: Day, basis: Basis) { self.day = day; self.basis = basis }

        /// 끝을 읽은 길 — 열린 꼴(아는 낱말 + 모르는 낱말도 그대로 든다 · 부르는 쪽은 `default` 를 둔다).
        public struct Basis: RawRepresentable, Sendable, Hashable, Codable {
            public let rawValue: String
            public init(rawValue: String) { self.rawValue = rawValue }
            /// 문장이 끝 날을 말했다(「…부터 …까지」 · 「오늘까지」) — `SpokenReading.end` 와 같은 날이다.
            public static let said = Basis(rawValue: "said")
            /// 「…부터 지금까지」 — 끝은 기준 시각의 날이다(앞으로도 이어지는 기간일 수 있다 — 끝 날을 적을지 열어 둘지는 부르는 쪽).
            public static let now = Basis(rawValue: "now")
            /// 말한 길이로 센 끝(「반년 동안」 · 「한 달 동안」 · 「3일 동안」 · 「N박」) — 문장이 끝 날을 말하지 않았다.
            public static let length = Basis(rawValue: "length")
            /// 이 SDK 가 아는 낱말 — 차례 그대로.
            public static let known: [Basis] = [.said, .now, .length]
            public init(from decoder: Decoder) throws { rawValue = try decoder.singleValueContainer().decode(String.self) }
            public func encode(to encoder: Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(rawValue) }
        }
    }

    /// 문장이 말한 기간의 끝 — 끝 날(`end` 가 읽는 것)과 끝 날 없이 말한 기간의 끝:
    /// 「…부터 지금까지」(현재 · 이제 · 여태 · 아직 포함) = 기준 시각의 날(`now`) ·
    /// 「반년 동안」 · 「한 달 동안」 · 「N주일 · N달 · N년 동안」 · 「하루 · 열흘 · 보름 동안」 · 「N일 동안」 = 시작에서 그 길이가 지난 마지막 날(`length` — 시작 + 길이 − 1일).
    /// 달 · 해 길이는 달력 날짜끼리 더한다 — 시작의 날에서 하루를 뺀 날을 그 달에 놓고 그 달에 그날이 없으면 그 달의 마지막 날이다(1월 31일 + 1달 = 2월 28일 ⟂ 29일 · 2월 29일 + 1년 = 2월 28일 · 1일 시작이면 그 앞 달의 마지막 날) · 시간대 · 서머타임이 날을 바꾸지 않는다.
    /// 끝 날의 정밀도는 시작의 것을 그대로 쓰고(「2039년에 반년 동안」 = 2039년 6월 30일 · `year`) · 시작이 한 해 넘는 시기(`period`)이면 길이를 셈하지 않는다.
    /// 지어내지 않는다 — 시작이 없는 길이 · 길이가 둘 이상(「1년 6개월」) · 겹치거나 나열한 길이(「3개월이나 6개월」 · 「2, 3개월」 · 「3일에서 5일」) · 소수 · 천 단위 수 · 가리키는 말(「이 달」) · 수 없는 길이(「몇 달 · 한동안」) · 읽지 못한 끝을 말한 글 · 기준 날이 시작보다 앞선 「지금까지」 ·
    /// 달력에 없는 시작(저장 꼴에서 읽은 해 0 · 10000 넘음 · 월 13 · 일 99 — `end` 도 nil)은 nil.
    /// `end` 가 읽는 문장에서는 같은 날을 내고(`said` · 「N박」은 `length`) · `end` 가 nil 인 문장에서만 새 답이 있다.
    /// - Parameters:
    ///   - start: 시작 날(보통 같은 문장의 `day`) — 그 연 · 월 · 일로 센다. 길이는 시작이 있어야 읽는다.
    ///   - now: 기준 시각 — 「지금까지」가 이 시각의 날(기준 시간대)이다.
    ///   - direction: 방향 — `end` 와 같은 뜻.
    public static func ending(_ sentence: String, start: Day?, now: Date, zone: TimeZone, direction: Direction = .past) -> Ending? {
        ending(sentence, language: TimeReaders.korean, start: start, now: now, zone: zone, direction: direction)
    }

    /// 문장이 그 언어로 말한 기간의 끝 — 읽을 줄 모르는 언어면 nil(그 까닭은 `read` 가 낸다). `language` 는 `read` 와 같은 뜻이다.
    public static func ending(_ sentence: String, language: String, start: Day?, now: Date, zone: TimeZone, direction: Direction = .past) -> Ending? {
        TimeReaders.all[language]?.ending(sentence, start: start, now: now, zone: zone, hint: .direction(direction))
    }
}
