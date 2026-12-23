import Foundation
import Testing
@testable import SpokenTime

// 거리(「수 + 단위」의 합) — 지금에서 센 때 · 앞 사건에서 센 때 · 해 수 뒤의 달이 같은 길이를 낸다.
// 기준 날 2096-10-10(수) · 시간대 UTC+9 고정 오프셋 · 기대 글은 `CountedFromEventTests` 와 같은 꼴.

private func span(_ sentence: String, now: String, anchor: String? = nil, direction: SpokenReading.Direction = .past) -> SpokenReading.Span? {
    let context = anchor.map { SpokenReading.Context(birth: nil, anchors: [.init(key: "wedding", start: day($0))]) } ?? .empty
    guard case .span(let s) = SpokenReading.read(sentence, now: day(now), zone: zone, context: context, direction: direction) else { return nil }
    return s
}

private let ones = ["", "한", "두", "세", "네", "다섯", "여섯", "일곱", "여덟", "아홉"]
private let tens = ["", "열", "스물", "서른", "마흔", "쉰", "예순", "일흔", "여든", "아흔"]
private let digits = ["", "일", "이", "삼", "사", "오", "육", "칠", "팔", "구"]
private func native(_ n: Int) -> String { n == 20 ? "스무" : tens[n / 10] + ones[n % 10] }
private func sino(_ n: Int) -> String { (n >= 20 ? digits[n / 10] : "") + (n >= 10 ? "십" : "") + digits[n % 10] }

/// 수를 낱말로 말하는 꼴 — 때가 아닌 짝은 내지 않는다(「이 일」 · 「세 일」 · 「쉰 날 · 주 · 달」 · 「한 날 · 열 날」).
private func inWords(_ n: Int, _ unit: String) -> [String] {
    var out: [String] = []
    let rested = n == 50 && !["년", "해"].contains(unit)
    if !rested, !(unit == "일" && n < 5), !(unit == "날" && (n == 1 || n == 10)) { out.append(native(n)) }
    if ["일", "주", "주일", "개월", "년"].contains(unit), !(unit == "일" && n < 3) { out.append(sino(n)) }
    return out
}

private let units = ["일", "날", "주", "주일", "달", "개월", "년", "해"]

@Suite struct DistanceTests {
    /// 낱말로 말한 수는 숫자와 같게 읽는다 — 하나 … 아흔아홉 × 단위 여덟.
    @Test(arguments: units)
    func wordsReadAsDigits(_ unit: String) {
        for n in 1...99 {
            let plain = reading("\(n)\(unit) 뒤")
            #expect(!plain.hasPrefix("ask:"), "\(n)\(unit) 뒤")
            for word in inWords(n, unit) { #expect(reading("\(word) \(unit) 뒤") == plain, "\(word) \(unit) 뒤") }
        }
    }

    /// 같은 거리는 기준이 달라도 같은 길이다 — 지금에서 센 날이 그 날의 앞 사건에서 센 구간에 든다(주는 그 주 · 달 · 해는 구간의 첫 날).
    @Test(arguments: units)
    func sameLengthFromNowAndFromAnEvent(_ unit: String) {
        let base = "1950-06-15"
        for n in [1, 2, 3, 5, 10, 11, 12, 19, 20, 21, 30, 40, 50, 60, 70, 80, 90, 99] {
            for word in ["\(n)"] + inWords(n, unit) {
                let distance = "\(word) \(unit)"
                for (now, event) in [("\(distance) 뒤", "결혼하고 \(distance) 뒤에 이사했다"), ("\(distance) 전", "결혼하기 \(distance) 전에 이사했다")] {
                    guard let a = span(now, now: base), let b = span(event, now: "2096-10-10", anchor: base) else { Issue.record("읽지 못함 — \(distance)"); continue }
                    if ["주", "주일"].contains(unit) { #expect(b.from <= a.from && a.from <= b.to, "\(now)") } else { #expect(a.from == b.from && a.to == b.to, "\(now)") }
                }
                let after = span("결혼하고 \(distance) 뒤에 이사했다", now: "2096-10-10", anchor: base)
                for way in ["후에", "만에"] {
                    let same = span("결혼하고 \(distance) \(way) 이사했다", now: "2096-10-10", anchor: base)
                    #expect(after != nil && same?.from == after?.from && same?.to == after?.to, "\(distance) \(way)")
                }
            }
        }
    }

    /// 여러 토막의 합도 기준과 상관없이 같은 길이다.
    @Test(arguments: [
        "1년 2개월", "일 년 하고 두 달", "두 달 하고 사흘", "두 달 사흘", "2개월 하고 3일", "1년 반", "두 달 반", "반년", "한 달 보름",
        "1년 2주", "3주 사흘", "1년 1개월 1일", "서른 해 두 달", "석 달 하고 사흘", "2년에 6개월",
    ])
    func sumsAreTheSameLength(_ distance: String) {
        let base = "1950-06-15"
        for (now, event) in [("\(distance) 뒤", "결혼하고 \(distance) 뒤에 이사했다"), ("\(distance) 전", "결혼하기 \(distance) 전에 이사했다")] {
            guard let a = span(now, now: base), let b = span(event, now: "2096-10-10", anchor: base) else { Issue.record("읽지 못함 — \(distance)"); continue }
            // 가장 가는 단위가 주면 앞 사건에서 센 때는 그 주다
            if distance.hasSuffix("주") { #expect(b.from <= a.from && a.from <= b.to, "\(now)") } else { #expect(a.from == b.from && a.to == b.to, "\(now): \(text(a.from)) · \(text(b.from))") }
        }
    }

    /// 해를 센 거리 뒤의 달은 그 거리가 닿는 해의 달이다.
    @Test(arguments: [
        ("열두 해 전 3월", "2084-03-01..2084-03-31 month relative none"),
        ("세 해 전 3월", "2093-03-01..2093-03-31 month relative none"),
        ("서른 년 전 3월", "2066-03-01..2066-03-31 month relative none"),
        ("1년 2개월 전 3월", "2095-03-01..2095-03-31 month relative none"),
        ("1년 반 전 3월", "2095-03-01..2095-03-31 month relative none"),
        ("2년 뒤 3월", "2098-03-01..2098-03-31 month relative none"),
        ("3개월 전 5월", "2096-05-01..2096-05-31 month absolute none"),
        ("반년 전 3월", "2096-03-01..2096-03-31 month absolute none"),
        ("우리는 서른 해 전 3월에 결혼했다", "2066-03-01..2066-03-31 month relative none"),
        ("우리는 스무 년 전 3월에 이사 왔다", "2076-03-01..2076-03-31 month relative none"),
    ])
    func monthAfterYears(_ s: String, _ expect: String) { #expect(reading(s) == expect, "\(s)") }

    @Test(arguments: [
        ("1년 2개월 뒤", "2097-12-01..2097-12-31 month relative none"),
        ("일 년 하고 두 달 뒤", "2097-12-01..2097-12-31 month relative none"),
        ("두 달 하고 사흘 뒤", "2096-12-13..2096-12-13 exact relative none"),
        ("두 달 사흘 뒤", "2096-12-13..2096-12-13 exact relative none"),
        ("2개월 하고 3일 뒤", "2096-12-13..2096-12-13 exact relative none"),
        ("1년 2개월 전", "2095-08-01..2095-08-31 month relative none"),
        ("1년 반 전", "2095-04-01..2095-04-30 month relative none"),
        ("두 달 반 뒤", "2096-12-01..2096-12-31 month relative none"),
        ("두 주 반 뒤", "2096-10-27..2096-10-27 exact relative none"),
        ("반년 전", "2096-04-01..2096-04-30 month relative none"),
        ("한 달 보름 뒤", "2096-11-25..2096-11-25 exact relative none"),
        ("3주 사흘 뒤", "2096-11-03..2096-11-03 exact relative none"),
        ("1년 2주 뒤", "2097-10-24..2097-10-24 exact relative none"),
        ("1년 두세 달 뒤", "2097-12-01..2098-01-31 circa relative soft"),
        ("서른 해 전", "2066-01-01..2066-12-31 year relative none"),
        ("스무 해 전", "2076-01-01..2076-12-31 year relative none"),
        ("쉰 해 전", "2046-01-01..2046-12-31 year relative none"),
        ("스무 날 뒤", "2096-10-30..2096-10-30 exact relative none"),
        ("열두 날 뒤", "2096-10-22..2096-10-22 exact relative none"),
        ("열한 날 뒤", "2096-10-21..2096-10-21 exact relative none"),
        ("다섯 날 뒤", "2096-10-15..2096-10-15 exact relative none"),
        ("석 달 뒤", "2097-01-01..2097-01-31 month relative none"),
        ("넉 달 전", "2096-06-01..2096-06-30 month relative none"),
        ("석 주 전", "2096-09-19..2096-09-19 exact relative none"),
        ("한두 달 뒤", "2096-11-01..2096-12-31 circa relative soft"),
        ("서너 달 뒤", "2097-01-01..2097-02-28 circa relative soft"),
        ("두세 주 전", "2096-09-19..2096-09-26 circa relative soft"),
        ("여남은 날 뒤", "2096-10-20..2096-10-22 circa relative soft"),
        ("두어 해 전", "2093-01-01..2094-12-31 period relative soft"),
        ("한두 해 전", "2094-01-01..2095-12-31 period relative soft"),
        ("두세 해 뒤", "2098-01-01..2099-12-31 period relative soft"),
    ])
    func fromNow(_ s: String, _ expect: String) { #expect(reading(s) == expect, "\(s)") }

    /// 띄어 쓴 수 · 단위는 붙여 쓴 것과 같게 읽는다.
    @Test(arguments: [("이 십 년 전", "이십 년 전"), ("일 주 일 전", "일주일 전"), ("일주 일 뒤", "일주일 뒤"), ("3 개 월 전", "3개월 전"), ("두 주 일 뒤", "두 주일 뒤"), ("삼 십 일 뒤", "30일 뒤"), ("십일주 뒤", "11주 뒤"), ("이십이 주 뒤", "22주 뒤"), ("열 두 날 뒤", "12날 뒤"), ("스물 한 날 뒤", "21날 뒤")])
    func spacedWordsReadTheSame(_ spaced: String, _ joined: String) {
        #expect(!reading(joined).hasPrefix("ask:"), "\(joined)")
        #expect(reading(spaced) == reading(joined), "\(spaced)")
    }

    /// 흐림 낱말이 붙은 거리는 흐리다 — 정밀도는 그대로.
    @Test func softWordsBlurTheReading() {
        #expect(reading("세 달쯤 뒤") == "2097-01-01..2097-01-31 circa relative soft")
        #expect(reading("3일 정도 전") == "2096-10-07..2096-10-07 exact relative soft")
    }

    /// 해 센 거리 뒤의 달도 흐림 낱말 · 어림수를 옮긴다 · 문장 가운데의 십 단위는 숫자와 같다.
    @Test func blurAndRoundTensInsideASentence() {
        #expect(reading("4년 정도 전 3월") == reading("4년쯤 전 3월"))
        #expect(reading("4년 정도 전 3월").hasSuffix("circa relative soft"))
        #expect(reading("1년 두세 달 전 3월").hasSuffix("circa relative soft"))
        #expect(reading("우리는 30년 전에 90년대 노래를 들었다").hasSuffix("year relative none"))
        #expect(reading("우리는 서른 해 전에 90년대 노래를 들었다") == reading("우리는 30년 전에 90년대 노래를 들었다"))
        let since = { (s: String) in SpokenReading.day(s, now: day("2096-10-10"), zone: zone)?.text }
        #expect(since("우리는 30년 전부터 매년 모인다") != nil)
        #expect(since("우리는 서른 해 전부터 매년 모인다") == since("우리는 30년 전부터 매년 모인다"))
    }

    /// 합이 아닌 말 — 횟수 · 기간 · 다른 때에 붙은 수는 더하지 않는다.
    @Test(arguments: [
        ("1년에 두 달 뒤", "2096-12-01..2096-12-31 month relative none"),
        ("작년 두 달 뒤", "2095-01-01..2095-12-31 year relative none"),
        ("지난 1년 두 달 전", "2096-08-01..2096-08-31 month relative none"),
        ("올 한 해 두 달 전", "2096-08-01..2096-08-31 month relative none"),
        ("3일 이틀 뒤", "2096-10-12..2096-10-12 exact relative none"),
        ("100일 1년 뒤", "2097-01-01..2097-12-31 year relative none"),
        ("2096년 3일 뒤", "2096-10-13..2096-10-13 exact relative none"),
        ("5월 3일 두 달 뒤", "2096-05-03..2096-05-03 exact absolute none"),
        ("일 년 365일 전", "2095-10-11..2095-10-11 exact relative none"),
        ("사람들이 모여든 두 달 뒤", "2096-12-01..2096-12-31 month relative none"),
    ])
    func notAddedUp(_ s: String, _ expect: String) { #expect(reading(s) == expect, "\(s)") }

    /// 거리가 아닌 말 — 날을 내지 않는다.
    @Test(arguments: [
        "3일 2시간 뒤에", "1년에 두 달", "두 달 동안 사흘씩", "쉰 날 뒤", "쉰 주 뒤", "쉰 달 뒤", "푹 쉰 해 뒤", "모여든 해 뒤",
        "이사 날 전에", "친구 날 뒤", "이 날 뒤", "그 날 전", "3일날 전", "생일 날 전", "3년 만에", "열두어 달 뒤", "수십 년 전",
        "한 날 뒤에", "열 날 뒤에", "약속한 날 전에 갚았다", "도착한 날 뒤에 비가 왔다", "도착한 날 뒤풀이를 했다", "문 열 날 전에", "계약한 날 후회했다", "열두 날 후기를 썼다",
    ])
    func givesNoDay(_ s: String) { #expect(reading(s).hasPrefix("ask:"), "\(s) → \(reading(s))") }

    /// 「석 · 넉」은 「세 · 네」와 같은 답이다 — 지금에서 센 때와 앞 사건에서 센 때 모두.
    @Test(arguments: ["날", "주", "주일", "달", "개월", "년", "해"])
    func threeAndFourReadAsTheOtherForms(_ unit: String) {
        for (short, plain) in [("석", "세"), ("넉", "네")] {
            for tail in ["뒤", "전", "전쯤", "후에", "안에"] {
                let direction: SpokenReading.Direction = tail == "안에" ? .future : .past
                #expect(!reading("\(plain) \(unit) \(tail)", direction: direction).hasPrefix("ask:"), "\(plain) \(unit) \(tail)")
                #expect(reading("\(short) \(unit) \(tail)", direction: direction) == reading("\(plain) \(unit) \(tail)", direction: direction), "\(short) \(unit) \(tail)")
            }
            let event = { (n: String) in span("결혼하고 \(n) \(unit) 뒤에 이사했다", now: "2096-10-10", anchor: "1950-06-15")?.from }
            #expect(event(short) != nil && event(short) == event(plain), "\(short) \(unit)")
        }
    }

    /// 「안에」의 합은 상한이다.
    @Test func withinTakesTheSum() {
        #expect(reading("두 달 사흘 안에", direction: .future) == "2096-12-13..2096-12-13 exact relative soft")
        #expect(reading("1년 2개월 안에", direction: .future) == "2097-12-01..2097-12-31 circa relative soft")
        #expect(reading("두세 달 안에", direction: .future).hasPrefix("ask:"))
    }

    /// 합의 차례는 달 먼저 · 날 나중 — 달 끝 · 윤년 · 해 넘김 · 시간대.
    @Test func calendarEdges() {
        #expect(reading("1개월 1일 뒤", now: "2096-01-31") == "2096-03-01..2096-03-01 exact relative none")
        #expect(reading("1년 1일 뒤", now: "2096-02-29") == "2097-03-01..2097-03-01 exact relative none")
        #expect(reading("1개월 1일 전", now: "2096-03-31") == "2096-02-28..2096-02-28 exact relative none")
        #expect(reading("2개월 3일 뒤", now: "2096-11-30") == "2097-02-02..2097-02-02 exact relative none")
        let west = TimeZone(secondsFromGMT: -10 * 3600)!
        guard case .span(let s) = SpokenReading.read("한 달 이틀 뒤", now: day("2096-10-10", hour: 1), zone: west, context: .empty) else { Issue.record("읽지 못함"); return }
        #expect(text(s.from, in: west) == "2096-11-11")
    }

    /// 말한 글자는 거리의 첫 토막부터다.
    @Test func phraseStartsAtTheSum() {
        for (sentence, phrase) in [("우리 두 달 하고 사흘 뒤에 보자", "두달하고사흘뒤"), ("지난 1년 두 달 전", "두달전")] {
            guard case .span(let s) = SpokenReading.read(sentence, now: day("2096-10-10"), zone: zone, context: .empty) else { Issue.record("읽지 못함"); continue }
            #expect(s.phrase == phrase, "\(sentence)")
        }
    }
}
