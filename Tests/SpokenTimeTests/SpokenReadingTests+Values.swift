import Foundation
import Testing
@testable import SpokenTime

// 말한 때 읽기 — 해의 세기 · 긴 수 · 저장 꼴 · 방향 · 시간대 · 정밀도.

extension SpokenReadingTests {
    /// 두 자리 해 · 두 자리 연대 — 기준 해의 세기에 붙인다. 지난 일(기본): 기준 해보다 뒤면 한 세기 앞 · 앞일: 기준 해 이상 가장 가까운 해.
    /// 기준 날은 기준 해의 끝 두 자리가 26 인 해 — 날 글자를 적지 않고 해만 견준다.
    @Test(arguments: [
        ("97년에 시작했다", SpokenReading.Direction.past, 1997, 1997),
        ("26년에 시작했다", .past, 2026, 2026),       // 끝 두 자리가 기준 해와 같으면 이번 세기
        ("27년에 시작했다", .past, 1927, 1927),       // 기준 해보다 뒤면 앞 세기 — 앞일은 방향 힌트로
        ("27년에 시작했다", .future, 2027, 2027),
        ("97년에 시작했다", .future, 2097, 2097),
        ("90년대에 시작했다", .past, 1990, 1999),
        ("30년대에 시작했다", .past, 1930, 1939),
        ("30년대에 시작했다", .future, 2030, 2039),
    ])
    func twoDigitYears(_ s: String, _ direction: SpokenReading.Direction, _ from: Int, _ to: Int) throws {
        let now = calendar().date(from: DateComponents(year: 2026, month: 6, day: 15, hour: 12))!
        guard case .span(let x) = SpokenReading.read(s, now: now, zone: zone, direction: direction) else { Issue.record("구간이 아니다 — \(s)"); return }
        #expect(calendar().component(.year, from: x.from) == from && calendar().component(.year, from: x.to) == to, "\(s) · \(direction)")
    }

    /// 앞일 힌트 — 수식 없는 달 · 달과 날은 오늘 이후(오늘 · 이번 달 포함 · 어제는 다음 해) 가장 가까운 것 · 수식 없는 계절은 아직 끝나지 않은 가장 가까운 것
    /// (오늘이 든 계절 포함) · 수식어(지난 · 작년 …)가 힌트를 이긴다 · 지난 일(기본)이면 그대로. 기준 날 2040-05-14.
    @Test(arguments: [
        ("3월에 옮기고 싶다", "2040-03-01..2040-03-31 month absolute none", "2041-03-01..2041-03-31 month absolute none"),
        ("5월에 텃밭을 갈 거다", "2040-05-01..2040-05-31 month absolute none", "2040-05-01..2040-05-31 month absolute none"),
        ("5월 13일에 화분을 사러 간다", "2040-05-13..2040-05-13 exact absolute none", "2041-05-13..2041-05-13 exact absolute none"),
        ("5월 14일에 전시를 보러 간다", "2040-05-14..2040-05-14 exact absolute none", "2040-05-14..2040-05-14 exact absolute none"),
        ("봄에 꽃씨를 뿌릴 거다", "ask:noExpression", "2040-03-01..2040-05-31 circa relative+season soft"),
        ("여름에 그늘막을 칠 거다", "ask:noExpression", "2040-06-01..2040-08-31 circa relative+season soft"),
        ("가을에 마당을 정리할 거다", "ask:noExpression", "2040-09-01..2040-11-30 circa relative+season soft"),
        ("겨울에 난로를 들일 거다", "ask:noExpression", "2040-12-01..2041-02-28 circa relative+season soft"),
        ("지난 3월에 옮겼다", "2040-03-01..2040-03-31 month absolute none", "2040-03-01..2040-03-31 month absolute none"),
        ("작년 여름에 갔다", "2039-06-01..2039-08-31 circa relative+season soft", "2039-06-01..2039-08-31 circa relative+season soft"),
    ])
    func futureHint(_ s: String, _ past: String, _ future: String) {
        let now = "2040-05-14"
        #expect(said(s, now: now) == past, "\(s) · 지난 일")
        #expect(said(s, now: now, direction: .future) == future, "\(s) · 앞일")
        let d = SpokenReading.day(s, now: day(now), zone: zone, direction: .future)
        #expect(d.map { text($0.date) } == (future.hasPrefix("ask") ? nil : String(future.prefix(10))), "\(s) · 날 하나 앞일")
    }

    /// 해 없는 달 끝은 시작에서 해를 잇는다 — 앞일에서 시작이 다음 해로 가면 끝도 따라간다(끝만 따로 앞일로 풀지 않는다) · 구간 읽기도 같은 끝.
    @Test func endMonthFollowsStart() {
        let now = day("2040-11-20")
        let s = "9월부터 11월까지 도자기를 배우려 한다"
        let start = SpokenReading.day(s, now: now, zone: zone, direction: .future)
        #expect(start?.text == "2041-09-01")
        let e = SpokenReading.end(s, start: start, now: now, zone: zone, direction: .future)
        #expect(e.map { "\($0.text) \($0.precision.rawValue)" } == "2041-11-01 month")
        #expect(said(s, now: "2040-11-20", direction: .future) == "2041-09-01..2041-11-30 year absolute none")
        #expect(said("11월부터 1월까지 텃밭을 쉬었다") == "2040-11-01..2041-01-31 year absolute none")
    }

    /// 네 자리 해는 더 긴 수의 끝 네 자리가 아니다 — 앞이 숫자면 해로 읽지 않는다 · 네 자리 그 자체는 해.
    @Test func yearNotInsideLongerNumber() {
        let now = day("2040-10-10")
        for s in ["34567년 전에 묻힌 화석", "560000년 전 빙하 이야기"] {
            #expect(SpokenReading.day(s, now: now, zone: zone) == nil, "\(s)")
            #expect(said(s) == "ask:noExpression", "\(s)")
        }
        #expect(SpokenReading.day("2345년에 떠날 배", now: now, zone: zone).map { "\($0.text) \($0.precision.rawValue)" } == "2345-01-01 year")
        #expect(said("2345년에 떠날 배") == "2345-01-01..2345-12-31 year absolute none")
    }

    /// 해가 아닌 긴 수(다섯 자리 이상 · 쉼표 수)는 해 자리를 차지한다 — 수와 꼬리(년 · 년도 · 년의 · 년 전 + 달 · 날 · 계절 + 그것으로 여는 구간)를
    /// 덩이째 가리고 남은 문장을 평소대로 읽는다(가린 달 · 계절을 기준 해로 채우지 않는다 · 방향 상관없이) · 네 자리 그 자체는 그 해.
    @Test func longNumberBlockIsMasked() {
        let now = day("2040-10-10")
        let none = "ask:noExpression"
        // 덩이뿐인 문장 — 손 셋 모두 때 없음(지난 일 · 앞일)
        for s in ["45678년 7월에 별이 진다는 소설", "230000년 11월 9일 우주선 일지", "45678년 7월부터 9월까지 연재한 소설",
                  "56,789년 4월 별자리 기사", "45678년도 4월 별자리 기사", "45678년의 4월 별자리 기사", "45678년 전 4월 별자리 기사", "45678년 가을 별자리 기사"] {
            for dir in [SpokenReading.Direction.past, .future] {
                #expect(SpokenReading.day(s, now: now, zone: zone, direction: dir) == nil, "\(s) \(dir)")
                #expect(SpokenReading.end(s, start: SpokenReading.day(s, now: now, zone: zone, direction: dir), now: now, zone: zone, direction: dir) == nil, "\(s) · 끝")
                #expect(said(s, direction: dir) == none, "\(s) \(dir)")
            }
        }
        #expect(!SpokenReading.hasSpanSignal("45678년 7월부터 9월까지 연재한 소설"))   // 가린 구간은 기간 신호도 아니다
        // 네 자리 해는 그대로
        let y = "2345년 7월부터 9월까지 연재한 소설"
        let ys = SpokenReading.day(y, now: now, zone: zone)
        #expect(ys.map { "\($0.text) \($0.precision.rawValue)" } == "2345-07-01 month")
        #expect(SpokenReading.end(y, start: ys, now: now, zone: zone).map { "\($0.text) \($0.precision.rawValue)" } == "2345-09-01 month")
        #expect(SpokenReading.day("2345년 11월 9일 우주선 일지", now: now, zone: zone).map { "\($0.text) \($0.precision.rawValue)" } == "2345-11-09 exact")
        #expect(said("2345년 7월에 별이 진다는 소설") == "2345-07-01..2345-07-31 month absolute none")
        // 덩이 밖 때 표현은 평소대로 — 날 단위 상대 · 절대 날짜 · 되풀이 · 나이 · 기준 사건 · 덩이가 끝인 구간의 시작
        for (s, d) in [("어제 45678년 7월 별자리 기사를 봤다", "2040-10-09"), ("5일 전에 230000년 11월 우주선 일지를 펼쳤다", "2040-10-05")] {
            #expect(SpokenReading.day(s, now: now, zone: zone).map { "\($0.text) \($0.precision.rawValue)" } == "\(d) exact", "\(s)")
            #expect(said(s) == "\(d)..\(d) exact relative none", "\(s)")
        }
        let abs = "2035년 5월에 쓴 45678년 7월 별자리 기사"
        #expect(SpokenReading.day(abs, now: now, zone: zone).map { "\($0.text) \($0.precision.rawValue)" } == "2035-05-01 month")
        #expect(said(abs) == "2035-05-01..2035-05-31 month absolute none")
        #expect(said("주말마다 45678년 7월 별자리 기사를 읽는다") == "recurring")
        #expect(said("스무 살 때 45678년 7월 별자리 기사를 읽었다", "early") == said("스무 살 때 별자리 기사를 읽었다", "early"))
        #expect(said("결혼하고 나서 45678년 7월 별자리 기사를 읽었다", "full", now: "2090-01-01") == said("결혼하고 나서 별자리 기사를 읽었다", "full", now: "2090-01-01"))
        let tail = "1월부터 45678년 7월까지 연재한 소설"
        #expect(SpokenReading.day(tail, now: now, zone: zone).map { "\($0.text) \($0.precision.rawValue)" } == "2040-01-01 month")
        #expect(SpokenReading.end(tail, start: SpokenReading.day(tail, now: now, zone: zone), now: now, zone: zone) == nil)
        // 「N박」은 남은 문장에서 — 날 단위 시작 뒤면 시작에서 세고 · 시작이 덩이뿐이면 시작 없음
        let nights = "어제 떠나 2박, 45678년 7월 별자리 기사를 읽었다"
        #expect(SpokenReading.end(nights, start: SpokenReading.day(nights, now: now, zone: zone), now: now, zone: zone).map { "\($0.text) \($0.precision.rawValue)" } == "2040-10-11 exact")
        let alone = "45678년 7월 9일에 떠나 2박 했다는 소설"
        #expect(SpokenReading.day(alone, now: now, zone: zone) == nil)
        #expect(SpokenReading.end(alone, start: SpokenReading.day(alone, now: now, zone: zone), now: now, zone: zone) == nil)
    }

    /// 수는 네 자리까지 — 넘치는 수는 때가 아니다(멈추지 않는다).
    @Test func hugeNumbersAreNotTimes() {
        let now = day("2040-10-10")
        #expect(SpokenReading.day("9000000000000000000주 전에 시작했다", now: now, zone: zone) == nil)
        #expect(said("9000000000000000000주 전에 시작했다") == "ask:noExpression")
        #expect(SpokenReading.day("12345일 전에 시작했다", now: now, zone: zone) == nil)
        #expect(SpokenReading.day("9999일 전에 시작했다", now: now, zone: zone) != nil)
        let start = SpokenReading.day("3월 3일에 떠났다", now: now, zone: zone)
        #expect(SpokenReading.end("3월 3일에 12345박 했다", start: start, now: now, zone: zone) == nil)
    }

    /// 날 하나를 짓는 손 · 다른 시간대에서 지은 시작도 그 연 · 월 · 일로 센다 · 안의 값 꼴은 JSON 으로 오간다(결과 열거는 Codable 이 아니다).
    @Test func dayValues() throws {
        let west = TimeZone(secondsFromGMT: -10 * 3600)!
        let s = try #require(SpokenReading.Day(year: 2040, month: 3, day: 3, precision: .exact, zone: west))
        #expect(s.text == "2040-03-03" && calendar(west).component(.hour, from: s.date) == 12)
        #expect(SpokenReading.Day(year: 2040, month: 2, day: 30, precision: .exact, zone: zone)?.text == "2040-03-01")
        let e = SpokenReading.end("3월 3일부터 5일까지 걸었다", start: s, now: day("2040-10-10"), zone: zone)
        #expect(e?.text == "2040-03-05")
        #expect(SpokenReading.end("2박 3일 다녀왔다", start: s, now: day("2040-10-10"), zone: zone)?.text == "2040-03-05")
        guard case .span(let r) = SpokenReading.read("2030년 봄에 시작했다", now: day("2040-10-10"), zone: zone) else { Issue.record("구간이 아니다"); return }
        #expect(try JSONDecoder().decode(SpokenReading.Span.self, from: JSONEncoder().encode(r)) == r)
        guard case .ask(let a) = SpokenReading.read("고3 때 공부했다", now: day("2040-10-10"), zone: zone) else { Issue.record("묻기가 아니다"); return }
        #expect(try JSONDecoder().decode(SpokenReading.Ask.self, from: JSONEncoder().encode(a)) == a)
        #expect(try JSONDecoder().decode(SpokenReading.Day.self, from: JSONEncoder().encode(s)) == s)
    }

    /// 방향의 기본은 지난 일 — 힌트 없이 부르면 지난 일과 같다.
    @Test func directionDefaultsToPast() {
        let now = calendar().date(from: DateComponents(year: 2026, month: 6, day: 15, hour: 12))!
        #expect(SpokenReading.read("27년에 시작했다", now: now, zone: zone) == SpokenReading.read("27년에 시작했다", now: now, zone: zone, direction: .past))
        #expect(SpokenReading.read("27년에 시작했다", now: now, zone: zone) != SpokenReading.read("27년에 시작했다", now: now, zone: zone, direction: .future))
        #expect(SpokenReading.Direction.allCases.map(\.rawValue) == ["past", "future"])
    }

    /// 시간대가 날을 정한다 — 같은 순간이라도 시간대의 날에서 센다 · 낸 날은 그 시간대의 정오.
    @Test func zoneDecidesTheDay() throws {
        let instant = day("2040-10-10", hour: 0)   // UTC+9 의 10일 0시 = UTC 의 9일 15시
        let utc = TimeZone(secondsFromGMT: 0)!
        guard case .span(let a) = SpokenReading.read("어제 만났다", now: instant, zone: zone),
              case .span(let b) = SpokenReading.read("어제 만났다", now: instant, zone: utc) else { Issue.record("구간이 아니다"); return }
        #expect(text(a.from) == "2040-10-09")
        #expect(text(b.from, in: utc) == "2040-10-08")
        #expect(calendar().component(.hour, from: a.anchor) == 12)
        #expect(calendar(utc).component(.hour, from: b.anchor) == 12)
    }

    /// 저장 정밀도의 낱말 — 다섯이고 차례가 그대로다.
    @Test func precisionWords() {
        #expect(SpokenReading.Precision.allCases.map(\.rawValue) == ["exact", "month", "year", "circa", "period"])
        #expect(SpokenReading.Ask.Reason.known.map(\.rawValue) == ["noExpression", "unbounded", "needsBirth", "needsAnchor", "conflict"])
        #expect(SpokenReading.Ask.Reason(rawValue: "laterWord").rawValue == "laterWord")   // 열린 꼴 — 모르는 낱말도 그대로 든다
    }

    /// 같은 키의 기준 사건이 여럿이면 가장 이른 것.
    @Test func earliestEventOfAKey() {
        let c = SpokenReading.Context(birth: nil, anchors: [.init(key: "move", start: day("2035-01-01")), .init(key: "move", start: day("2031-01-01"))])
        #expect(c.anchor("move").map { text($0.start) } == "2031-01-01")
        guard case .span(let s) = SpokenReading.read("이사하고 나서 바빴다", now: day("2040-10-10"), zone: zone, context: c) else { Issue.record("구간이 아니다"); return }
        #expect(text(s.from) == "2031-01-01")
    }
}
