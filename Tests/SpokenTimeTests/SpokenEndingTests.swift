import Foundation
import Testing
@testable import SpokenTime

// 말한 끝 읽기(`SpokenReading.ending`) — 끝 날 없이 말한 기간의 끝(길이 · 「지금까지」)과 그 끝을 말했는지.
// 날은 합성 값이다: 기준 날 2040-10-10 · 시간대는 UTC+9 고정 오프셋(`SpokenTimeTests.swift` 의 `zone`).
// 기대 글 — 「끝 날 정밀도 길 」 · 못 읽으면 「nil」.

private let nowDay = day("2040-10-10")

private func ending(_ sentence: String, now: Date = nowDay, in z: TimeZone = zone, direction: SpokenReading.Direction = .past) -> String {
    let start = SpokenReading.day(sentence, now: now, zone: z, direction: direction)
    return SpokenReading.ending(sentence, start: start, now: now, zone: z, direction: direction)
        .map { "\(shown($0.day)) \($0.basis.rawValue)" } ?? "nil"
}

@Suite struct SpokenEndingTests {
    /// 끝 날 없이 말한 길이 — 시작 + 길이 − 1일(기간 안의 마지막 날) · 끝의 정밀도는 시작의 것.
    @Test(arguments: [
        ("2039년에 반년 동안 휴학했다", "2039-06-30 year length"),
        ("2039년 3월부터 반년 동안 휴학했다", "2039-08-31 month length"),
        ("8월 한 달 동안 쉬었다", "2040-08-31 month length"),
        ("2039년 8월 한 달 동안 쉬었다", "2039-08-31 month length"),
        ("2039년에 2년 동안 일했다", "2040-12-31 year length"),
        ("2039년 12월에 석 달 동안 쉬었다", "2040-02-29 month length"),
        ("2039년 3월 1일부터 3개월 동안 쉬었다", "2039-05-31 exact length"),
        ("2039년 3월 1일부터 3일 동안 쉬었다", "2039-03-03 exact length"),
        ("2039년 3월 1일에 2주 동안 앓았다", "2039-03-14 exact length"),
        ("2039년 3월 1일부터 일주일 동안 쉬었다", "2039-03-07 exact length"),
        ("2039년 3월 5일부터 보름 동안 쉬었다", "2039-03-19 exact length"),
        ("2039년 5월 1일부터 열흘 동안 쉬었다", "2039-05-10 exact length"),
        ("2039년에 하루 동안 앓았다", "2039-01-01 year length"),
        ("작년에 넉 달 동안 쉬었다", "2039-04-30 year length"),
        ("2039년 3월 1일부터 3박 4일 동안 여행했다", "2039-03-04 exact length"),
        ("2039년 3월에 3개월 아니 6개월 동안 쉬었다", "2039-08-31 month length"),
        ("2039년 3월 1일부터 삼 개월 동안 쉬었다", "2039-05-31 exact length"),
        ("2039년 3월 1일부터 이 개월 동안 쉬었다", "2039-04-30 exact length"),
        ("2039년 3월 1일부터 이 주일 동안 쉬었다", "2039-03-14 exact length"),
        ("2039년에 일 년 동안 일했다", "2039-12-31 year length"),
        ("2039년 3월 1일부터 열두 달 동안 쉬었다", "2040-02-29 exact length"),
        ("2039년 3월 1일부터 열 두 달 동안 쉬었다", "2040-02-29 exact length"),
        ("2030년 3월 1일부터 십이 년 동안 살았다", "2042-02-28 exact length"),
        ("2039년 3월 1일부터 삼 십 일 동안 쉬었다", "2039-03-30 exact length"),
        ("2039년 6개월 동안 쉬었다", "2039-06-30 year length"),
        ("2039년 3월 한 달 동안 쉬었다", "2039-03-31 month length"),
        ("2039년 3월, 한 달 동안 쉬었다", "2039-03-31 month length"),
        ("2039년에, 반년 동안 휴학했다", "2039-06-30 year length"),
        ("2039년 3월 1일부터, 3개월 동안 쉬었다", "2039-05-31 exact length"),
        ("2039년 3월 1일 한 달 동안 쉬었다", "2039-03-31 exact length"),
        ("2039년 5월 1일 하루 동안 쉬었다", "2039-05-01 exact length"),
        ("2039년 10월 5일 일주일 동안 쉬었다", "2039-10-11 exact length"),
        ("2039년 3월에 이 일 한 달 동안 했다", "2039-03-31 month length"),
        ("2039년 3월 1일에 서울에서 5일 동안 지냈다", "2039-03-05 exact length"),
        ("2039년 3월 1일, 한 달 동안 쉬었다", "2039-03-31 exact length"),
        ("2039년 3월 1일, 반년 동안 휴학했다", "2039-08-31 exact length"),
        ("2039년 3월 1일, 3개월 동안 쉬었다", "2039-05-31 exact length"),
        ("2039년 3월 1일, 이틀 동안 쉬었다", "2039-03-02 exact length"),
        ("2039년 3월 1일에 이 일, 한 달 동안 했다", "2039-03-31 exact length"),
        ("2039년 3월 1일에 이 일에서 한 달 동안 빠졌다", "2039-03-31 exact length"),
        ("2039년 3월 1일에 구에서 5일 동안 봉사했다", "2039-03-05 exact length"),
        ("2039년 3월 1일에 네, 3개월 동안 쉬었어요", "2039-05-31 exact length"),
    ])
    func length(_ s: String, _ expect: String) { #expect(ending(s) == expect, "\(s)") }

    /// 「지금까지」 — 끝은 기준 시각의 날(정확) · 시작이 기준 날 뒤이면 읽지 않는다.
    @Test(arguments: [
        ("10월 5일부터 지금까지 일한다", "2040-10-10 exact now"),
        ("2039년 10월 5일부터 지금까지 일했다", "2040-10-10 exact now"),
        ("2039년부터 지금까지 일한다", "2040-10-10 exact now"),
        ("2039년 3월부터 현재까지 일한다", "2040-10-10 exact now"),
        ("2039년 3월부터 이제까지 일했다", "2040-10-10 exact now"),
        ("2039년 3월부터 아직까지 일한다", "2040-10-10 exact now"),
        ("2039년 3월부터 여태까지 일한다", "2040-10-10 exact now"),
        ("10월 5일부터 오늘까지 일했다", "2040-10-10 exact said"),
        ("내년 3월부터 지금까지", "nil"),
        ("10월 20일부터 지금까지", "nil"),
    ])
    func untilNow(_ s: String, _ expect: String) { #expect(ending(s) == expect, "\(s)") }

    /// 끝 날에 댄 요일은 그 날의 이름이고(「수요일인 2040년 10월 17일까지」), 시작에서 센 끝(「3일 뒤의 모임까지」)은 센 그 날이다.
    @Test func endsNamedOrCounted() {
        #expect(ending("2040년 10월 8일부터 수요일인 2040년 10월 17일까지 쉬었다", now: day("2040-10-20")) == "2040-10-17 exact said")
        #expect(ending("2040년 10월 10일부터 금요일인 10월 19일까지 쉬었다", now: day("2040-10-20")) == "2040-10-19 exact said")
        #expect(ending("2040년 3월 1일부터 3일 뒤의 모임까지 쉰다", now: day("2040-02-20"), direction: .future) == "2040-03-04 exact said")
    }

    /// 달 · 해 더하기는 날짜끼리 — 시작의 날에서 하루를 뺀 날을 그 달에 놓고 그 달에 그날이 없으면 그 달의 마지막 날 · 1일 시작이면 그 앞 달의 마지막 날.
    @Test(arguments: [
        ("2039년 1월 31일부터 한 달 동안 쉬었다", "2039-02-28 exact length"),
        ("2039년 1월 30일부터 한 달 동안 쉬었다", "2039-02-28 exact length"),
        ("2039년 1월 29일부터 한 달 동안 쉬었다", "2039-02-28 exact length"),
        ("2039년 1월 28일부터 한 달 동안 쉬었다", "2039-02-27 exact length"),
        ("2040년 1월 31일부터 한 달 동안 쉬었다", "2040-02-29 exact length"),
        ("2036년 2월 29일부터 1년 동안 쉬었다", "2037-02-28 exact length"),
        ("2039년 12월 31일부터 두 달 동안 쉬었다", "2040-02-29 exact length"),
        ("2038년 12월 31일부터 두 달 동안 쉬었다", "2039-02-28 exact length"),
        ("2039년 2월 28일부터 1년 동안 쉬었다", "2040-02-27 exact length"),
        ("2039년 3월 1일부터 1년 동안 쉬었다", "2040-02-29 exact length"),
        ("2039년 3월 1일부터 한 달 동안 쉬었다", "2039-03-31 exact length"),
        ("2039년 12월 1일부터 한 달 동안 쉬었다", "2039-12-31 exact length"),
        ("2039년 12월 15일부터 한 달 동안 쉬었다", "2040-01-14 exact length"),
        ("2039년 12월 30일부터 3일 동안 쉬었다", "2040-01-01 exact length"),
    ])
    func calendarEdges(_ s: String, _ expect: String) { #expect(ending(s) == expect, "\(s)") }

    /// 읽지 않는 것 — 지어내지 않는다.
    @Test(arguments: [
        "2039년 3월에 몇 달 동안 쉬었다", "2039년 3월에 한두 달 동안 쉬었다", "2039년에 오랫동안 쉬었다", "한동안 쉬었다", "3개월 동안 배웠다",   // 수 없는 길이 · 시작 없음
        "2039년에 6개월 동안 쉬고 2040년에 3개월 동안 쉬었다",                                                                  // 길이가 둘
        "최근 한 달 동안 쉬었다", "90년대에 5년 동안 살았다",                                                                    // 시작이 한 해 넘는 시기
        "2039년 5월 3일 동안 쉬었다", "2039년 3월 3일~8일 동안 쉬었다", "2039년 3월부터 10~20년 동안 살았다", "2039년 3월 1일부터 3~4일 동안 쉬었다",   // 날짜의 일 · 길이의 범위
        "2039년에 6개월 동안 쉬고, 3개월 동안 일했다", "2039년 3월, 6개월 동안 쉬고 3개월 동안 일했다",                                  // 길이가 둘(쉼표가 사이에 있어도)
        "2039년 3월 1일부터 3일에서 5일 동안 쉬었다", "2039년 3월 1일부터 3일 내지 5일 동안 쉬었다", "2039년 3월에 2, 3개월 동안 쉬었다",   // 낱말로 이은 범위 · 수 나열
        "2039년 3월부터 1년하고 6개월 동안 쉬었다", "2039년 3월부터 1년 하고도 6개월 동안 쉬었다", "2039년 3월 1일부터 반년 보름 동안 쉬었다", "2039년 3월 1일부터 반년 3일 동안 쉬었다",   // 이음말이 낀 겹친 길이
        "2039년 3월 1일부터 3 ~ 4일 동안 쉬었다", "2039년 3월 1일부터 3-4일 동안 쉬었다", "2039년 3월 1일부터 3,4일 동안 쉬었다", "2039년 3월 3일 ~ 8일 동안 쉬었다",   // 띄어 쓴 물결 · 하이픈 · 쉼표 범위
        "2039년 3월 1일부터 1.5년 동안 쉬었다", "2039년 3월 1일부터 1,500일 동안 쉬었다",                                        // 소수 · 천 단위 수의 뒷부분
        "2039년 5월 3일이나 8일 동안 쉬었다", "2039년 5월에 3일이나 5일 동안 쉬었다", "2039년 5월 3일, 8일 동안 쉬었다",   // 고름 · 나열한 날짜
        "2039년 3월에 3개월이나 6개월 동안 쉬었다", "2039년 3월에 3개월 혹은 6개월 동안 쉬었다", "2039년 3월에 3, 6개월 동안 쉬었다", "2039년에 2년 또는 3년 동안 살았다",   // 고름 · 달 · 해 길이
        "2039년 3월 1일부터 하루나 이틀 동안 쉬었다", "2039년 3월 1일부터 2주나 3주 동안 쉬었다", "2039년 3월 1일부터 2주 아니면 3주 동안 쉬었다",   // 고름 · 날 · 주 길이
        "2039년 3월부터 1년 6개월 동안 쉬었다", "2039년 3월 1일부터 2주 3일 동안 쉬었다", "2039년 3월 1일부터 한 달 보름 동안 쉬었다",   // 겹친 길이
        "2039년 3월에 이 달 동안 쉬었다", "2039년에 이 해 동안 쉬었다", "2039년 3월 1일부터 이 주 동안 쉬었다", "2039년 3월 1일부터 이 일 동안 고생했다",   // 가리키는 말
        "2039년 3월에 3개월, 혹은 6개월 동안 쉬었다", "2039년 3월에 몇 달 혹은 6개월 동안 쉬었다", "2039년 3월에 며칠이나 일주일 동안 쉬었다", "2039년 3월에 여러 달 또는 석 달 동안 쉬었다",   // 이음말이 겹친 고름 · 흐린 수 뒤의 고름
        "2039년 5월 3일과 8일 동안 쉬었다", "2039년 5월 3일하고 8일 동안 쉬었다", "2039년 5월 3일, 8일 동안 쉬었다", "2039년 3월 1일에 5에서 7일 동안 쉬었다",   // 날짜 나열 · 수의 범위
        "2039년 3월에 3시간 동안 쉬었다", "2039년 3월에 3개월간 쉬었다", "2039년 3월 1일부터 내 일 마칠 때까지 3개월 동안 쉬었다",   // 하루 밑 · 「간」 · 못 읽은 끝
    ])
    func unread(_ s: String) {
        let now = nowDay
        #expect(SpokenReading.ending(s, start: SpokenReading.day(s, now: now, zone: zone), now: now, zone: zone) == nil, "\(s)")
    }

    /// 끝을 읽는 길 — 말한 끝은 `said` · 「N박」과 길이는 `length` · 「지금까지」는 `now` · 말한 것은 `isStated`.
    @Test func basisTellsSaidFromRead() {
        func basis(_ s: String) -> SpokenReading.Ending? { SpokenReading.ending(s, start: SpokenReading.day(s, now: nowDay, zone: zone), now: nowDay, zone: zone) }
        #expect(basis("3월부터 5월까지 일했다")?.basis == .said && basis("3월부터 5월까지 일했다")?.isStated == true)
        #expect(basis("5월 3일부터 5일까지 갔다")?.basis == .said)
        #expect(basis("3월 3일에 2박 3일 다녀왔다")?.basis == .length && basis("3월 3일에 2박 3일 다녀왔다")?.isStated == false)
        #expect(basis("2039년에 반년 동안 쉬었다")?.basis == .length && basis("2039년에 반년 동안 쉬었다")?.isStated == false)
        #expect(basis("3월부터 지금까지 일했다")?.basis == .now && basis("3월부터 지금까지 일했다")?.isStated == true)
        #expect(SpokenReading.Ending.Basis.known.map(\.rawValue) == ["said", "now", "length"])
    }

    /// 이미 끝을 말한 문장 · 한 날 문장 — `end` 의 답과 같은 날이고(끝을 말한 글 · 「N박」) · 길이 · 「지금까지」 글의 `end` 는 그대로 nil 이다.
    @Test func endStaysAsItWas() {
        let stated = ["10월 25일부터 3일까지 쉬었다", "12월 28일부터 1월 3일까지 쉬었다", "3월 3일부터 5일까지 걸었다", "오늘부터 다음 달까지 쉰다", "3월 3일에 2박 3일 다녀왔다",
                      "3월에 2박 다녀왔다", "3월 3일에 귤 2 박스 샀다", "3월 3일부터 한동안 쉬었다", "11월부터 1월까지 텃밭을 쉬었다", "3월부터 5월까지 텃밭을 갈았다",
                      "8월 20일부터 9월 말까지 텃밭을 쉬었다", "5월 3일~8일에 섬에 갔다", "11월~2월에 섬에 살았다", "2081~2084년에 섬에 살았다", "5월 3일부터 6일 아니 8일까지 쉬었다",
                      "오늘부터 내일까지 쉰다", "오늘부터 내 일 마칠 때까지 쉰다", "그저께 5월 3일~8일 뱃길을 잡았다", "3~4일 걸렸다", "10~20년 동안 살았다", "어제 만났다", "2039년 3월 5일에 한 날 쉬었다"]
        for s in stated {
            let start = SpokenReading.day(s, now: nowDay, zone: zone)
            let end = SpokenReading.end(s, start: start, now: nowDay, zone: zone)
            let ending = SpokenReading.ending(s, start: start, now: nowDay, zone: zone)
            #expect(ending?.day == end, "\(s)")
        }
        for s in ["2039년에 반년 동안 휴학했다", "8월 한 달 동안 쉬었다", "10월 5일부터 지금까지 일한다", "2039년 3월 1일부터 3개월 동안 쉬었다", "2039년 3월부터 현재까지 일한다"] {
            #expect(SpokenReading.end(s, start: SpokenReading.day(s, now: nowDay, zone: zone), now: nowDay, zone: zone) == nil, "\(s)")
        }
    }

    /// 시간대 · 서머타임이 날을 바꾸지 않는다 — 같은 글은 어느 시간대에서도 같은 년 · 월 · 일이고 날은 그 시간대의 정오다.
    @Test(arguments: [-39600, -18000, 0, 32400, 46800, 50400])
    func sameDayInEveryZone(_ offset: Int) {
        let id = "UTC\(offset)", z = TimeZone(secondsFromGMT: offset)!
        let now = day("2040-10-10", in: z)
        for (s, expect) in [("2039년 3월 1일부터 반년 동안 쉬었다", "2039-08-31"), ("2039년 3월 10일부터 일주일 동안 쉬었다", "2039-03-16"), ("2039년 10월 30일부터 3일 동안 쉬었다", "2039-11-01"),
                            ("2036년 2월 29일부터 1년 동안 쉬었다", "2037-02-28"), ("2039년 3월부터 지금까지 일했다", "2040-10-10")] {
            let start = SpokenReading.day(s, now: now, zone: z)
            let e = SpokenReading.ending(s, start: start, now: now, zone: z)
            #expect(e?.day.text == expect, "\(id) \(s)")
            if let e { #expect(e.day.date == day(e.day.text, in: z), "\(id) \(s) — 그 시간대의 정오") }
        }
    }

    /// 서머타임이 바뀌는 날에도 날이 어긋나지 않는다 — 이 기계가 아는 시간대마다 2039년의 바뀌는 날과 그 앞 날에서 3일 동안.
    @Test func sameDayAcrossDaylightSaving() {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0)!
        func shifted(_ c: DateComponents, by days: Int) -> DateComponents {
            utc.dateComponents([.year, .month, .day], from: utc.date(byAdding: .day, value: days, to: utc.date(from: DateComponents(year: c.year, month: c.month, day: c.day, hour: 12))!)!)
        }
        var zones = 0
        for id in TimeZone.knownTimeZoneIdentifiers {
            guard let z = TimeZone(identifier: id), let turn = z.nextDaylightSavingTimeTransition(after: day("2039-01-01", in: z)) else { continue }
            var local = Calendar(identifier: .gregorian)
            local.timeZone = z
            let turnDay = local.dateComponents([.year, .month, .day], from: turn)
            guard turnDay.year == 2039 else { continue }
            zones += 1
            let now = day("2040-10-10", in: z)
            for from in [shifted(turnDay, by: -1), turnDay] {
                let s = "\(from.year!)년 \(from.month!)월 \(from.day!)일부터 3일 동안 쉬었다"
                let end = shifted(from, by: 2)
                let expect = String(format: "%04d-%02d-%02d", end.year!, end.month!, end.day!)
                let e = SpokenReading.ending(s, start: SpokenReading.day(s, now: now, zone: z), now: now, zone: z)
                #expect(e?.day.text == expect, "\(id) \(s)")
                if let e { #expect(e.day.date == day(e.day.text, in: z), "\(id) \(s) — 그 시간대의 정오") }
            }
        }
        #expect(zones > 0, "서머타임이 바뀌는 시간대를 하나도 못 찾음")
    }

    /// 「지금까지」의 날은 기준 시각이 그 시간대에서 가리키는 날이다 — 같은 순간도 시간대에 따라 하루가 다르다.
    @Test func nowIsTheDayInTheZone() {
        let instant = day("2040-10-10", hour: 23, in: TimeZone(secondsFromGMT: 0)!)   // 2040-10-10 23:00 UTC
        for (offset, expect) in [(32400, "2040-10-11"), (-18000, "2040-10-10"), (50400, "2040-10-11"), (-39600, "2040-10-10")] {
            let id = "UTC\(offset)", z = TimeZone(secondsFromGMT: offset)!
            let s = "2039년 3월부터 지금까지 일했다"
            #expect(SpokenReading.ending(s, start: SpokenReading.day(s, now: instant, zone: z), now: instant, zone: z)?.day.text == expect, "\(id)")
        }
    }

    /// 시작을 다른 시간대에서 지어도 날이 어긋나지 않는다 — 시작은 그 연 · 월 · 일로 센다.
    @Test func startIsCountedByItsDate() {
        let other = TimeZone(secondsFromGMT: 50400)!
        let start = SpokenReading.Day(year: 2039, month: 3, day: 1, precision: .exact, zone: other)
        let e = SpokenReading.ending("3개월 동안 쉬었다", start: start, now: nowDay, zone: zone)
        #expect(e?.day.text == "2039-05-31" && e?.day.date == day("2039-05-31"))
    }

    /// 길이 낱말 꼴은 낱말 표에서 따라온다 — 토박이 날 낱말 · 수 낱말이 표와 같다.
    @Test func lengthFragmentsFollowTheTables() {
        let w = Words.shared, p = w.patterns
        func parts(_ f: String) -> Set<String> { Set(f.split(separator: "|").map(String.init)) }
        #expect(parts(p.lengthNative) == Set(w.nativeDays.map(\.word)))
        // 겹수 꼴은 낱말 하나가 아니다 — 있는지 보고 빼고 잰다
        #expect(p.lengthNumber.contains(p.compoundNumber + "|"))
        #expect(parts(p.lengthNumber.replacingOccurrences(of: p.compoundNumber + "|", with: "")).subtracting(["\\d{1,3}"]) == Set(w.nativeCount.keys).union(w.sinoCount.keys))
    }

    /// 값 꼴 — 저장 꼴로 오가고 모르는 길의 낱말도 그대로 든다.
    @Test func codable() throws {
        let e = SpokenReading.Ending(day: SpokenReading.Day(year: 2039, month: 8, day: 31, precision: .month, zone: zone)!, basis: .length)
        let back = try JSONDecoder().decode(SpokenReading.Ending.self, from: JSONEncoder().encode(e))
        #expect(back == e)
        let unknown = try JSONDecoder().decode(SpokenReading.Ending.Basis.self, from: Data(#""somethingNew""#.utf8))
        #expect(unknown.rawValue == "somethingNew" && !SpokenReading.Ending.Basis.known.contains(unknown))
    }

    /// 저장 꼴에서 읽은 달력에 없는 시작은 거절한다 — 멈추지 않는다(말한 끝 · 「N박」 · 길이 · 「지금까지」 어느 길이든 `end` 도).
    @Test func startOutsideTheCalendarIsRefused() throws {
        let start = try #require(SpokenReading.Day(year: 2039, month: 3, day: 1, precision: .exact, zone: zone))
        let json = try #require(String(data: JSONEncoder().encode(start), encoding: .utf8))
        for (was, now) in [("\"year\":2039", "\"year\":99999999999"), ("\"month\":3", "\"month\":13"), ("\"day\":1", "\"day\":99")] {
            let broken = try JSONDecoder().decode(SpokenReading.Day.self, from: Data(json.replacingOccurrences(of: was, with: now).utf8))
            for s in ["3개월 동안 쉬었다", "3월 1일부터 5일까지 쉬었다", "3박 4일 다녀왔다", "지금까지 일했다", "3월부터 5월까지 일했다"] {
                #expect(SpokenReading.ending(s, start: broken, now: nowDay, zone: zone) == nil, "\(now) \(s)")
                #expect(SpokenReading.end(s, start: broken, now: nowDay, zone: zone) == nil, "\(now) \(s)")
            }
        }
    }

    /// 방향은 길이를 바꾸지 않는다 — 앞일 문장의 길이도 같은 끝이다.
    @Test func directionDoesNotMoveALength() {
        let s = "내년 3월부터 반년 동안 쉰다"
        #expect(ending(s, direction: .future) == "2041-08-31 month length" && ending(s) == "2041-08-31 month length")
    }
}
