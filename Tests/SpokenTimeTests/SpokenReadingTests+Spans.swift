import Foundation
import Testing
@testable import SpokenTime

// 말한 때 읽기 — 끝 날 · 기간 신호 · 「안에」 · 주.

extension SpokenReadingTests {
    /// 끝 날 — 「A부터 B까지」 = B(빠진 해 · 달은 시작에서 · 이은 끝이 시작보다 앞이면 윗 단위를 하나 올림) · 「N박」 = 시작 + N일(시작이 exact · 낱말 경계).
    @Test(arguments: [
        ("10월 25일부터 3일까지 쉬었다", "2040-11-03 exact"),
        ("12월 28일부터 1월 3일까지 쉬었다", "2041-01-03 exact"),
        ("3월 3일부터 5일까지 걸었다", "2040-03-05 exact"),
        ("오늘부터 다음 달까지 쉰다", "2040-11-01 month"),
        ("3월 3일에 2박 3일 다녀왔다", "2040-03-05 exact"),
        ("3월에 2박 다녀왔다", "nil"),
        ("3월 3일에 귤 2 박스 샀다", "nil"),
        ("3월 3일부터 한동안 쉬었다", "nil"),
        ("11월부터 1월까지 텃밭을 쉬었다", "2041-01-01 month"),     // 해 없는 달 끝 — 해는 시작에서 · 앞이면 한 해 올림
        ("3월부터 5월까지 텃밭을 갈았다", "2040-05-01 month"),
        ("8월 20일부터 9월 말까지 텃밭을 쉬었다", "2040-09-21 circa"),
    ])
    func endDay(_ s: String, _ expect: String) {
        let now = day("2040-10-10")
        let e = SpokenReading.end(s, start: SpokenReading.day(s, now: now, zone: zone), now: now, zone: zone)
        #expect((e.map { "\($0.text) \($0.precision.rawValue)" } ?? "nil") == expect, "\(s)")
    }

    /// 기간 신호 — 「N박」(낱말 경계) · 「동안」 · 「…부터 …까지」.
    @Test(arguments: [("2박 3일 여행", true), ("한 달 동안 배웠다", true), ("3일부터 5일까지 쉬었다", true), ("귤 2 박스 샀다", false), ("어제 만났다", false),
                      ("어제 운동 안 했다", false)])   // 낱말 사이 빈칸이 뜻을 가른다 — 「동안」이 아니다
    func spanSignal(_ s: String, _ expect: Bool) { #expect(SpokenReading.hasSpanSignal(s) == expect, "\(s)") }

    /// 「석 · 넉」은 셋 · 넷이다 — 「안에 · 이내」(앞일)에서도. 네 자리 수의 「안에」도 읽는다.
    @Test(arguments: [
        ("석 달 안에 끝낸다", SpokenReading.Direction.future, "2041-01-01..2041-01-31 circa relative soft"),
        ("넉 달 이내에 갚는다", .future, "2041-02-01..2041-02-28 circa relative soft"),
        ("석 주 안에 끝낸다", .future, "2040-10-31..2040-10-31 exact relative soft"),
        ("1000일 안에 끝낸다", .future, "2043-07-07..2043-07-07 exact relative soft"),
    ])
    func threeAndFourWithin(_ s: String, _ direction: SpokenReading.Direction, _ expect: String) { #expect(said(s, direction: direction) == expect, "\(s)") }

    /// 「석 · 넉」은 「전 · 뒤 · 후」에서도 「세 · 네」와 같다(앞 사건 · 말한 때에서 세는 것까지) — 다른 낱말의 글자(「전시 · 후기 · 출석 달력 · 좌석 일」)는 때가 아니다.
    @Test(arguments: [
        ("석 달 전에 이사했다", "none", "2040-07-01..2040-07-31 month relative none"),
        ("석 달 전시를 봤다", "none", "ask:noExpression"),
        ("보석 달 전시를 봤다", "none", "ask:noExpression"),
        ("결혼하고 석 달 뒤에 이사했다", "none", "ask:needsAnchor:wedding"),
        ("90년대에 입원했다가 석 달 뒤에 퇴원했다", "none", "1990-04-01..2000-03-31 period relative soft"),
        ("90년대에 입원했다가 세 달 뒤에 퇴원했다", "none", "1990-04-01..2000-03-31 period relative soft"),
        ("작년 출석 달력을 지난달에 버렸다", "none", "2040-09-01..2040-09-30 month relative none"),
        ("석 달 후기를 남겼다", "none", "ask:noExpression"),
        ("「석 달 전」이라는 노래를 들었다", "none", "ask:noExpression"),
        ("참석일 전까지 알린다", "none", "ask:noExpression"),
        ("좌석 일 전부 팔렸다", "none", "ask:noExpression"),
        ("넉 달 뒤에 본다", "none", "2041-02-01..2041-02-28 month relative none"),
        ("석 달 후에 다시 온다", "none", "2041-01-01..2041-01-31 month relative none"),
    ])
    func threeAndFourKeepOtherReadings(_ s: String, _ context: String, _ expect: String) { #expect(said(s, context) == expect, "\(s)") }

    /// 낱말 속의 글자는 수가 아니다 — 「석 · 넉」과 「해」 앞의 「한 · 두 · 세 · 네 · 열」은 앞이 띄었거나 셈을 잇는 말일 때만 수이고, 홀로 선 한자 수는 해를 세지 않는다.
    @Test(arguments: [
        "참석해 뒤에 앉았다", "분석해 전에 끝냈다", "넉넉해 뒤에 말렸다", "보석 달 뒤에 판다", "출석 주 전에 냈다", "수석 년 전에 뽑혔다",
        "자세해 뒤에 설명했다", "제한해 뒤에 풀었다", "치열해 뒤에 쉬었다", "오해 뒤에 화해했다", "벽을 칠해 뒤에 말렸다", "방을 구해 전에 옮겼다",
    ])
    func lettersInsideAWordAreNotCounts(_ s: String) { #expect(said(s) == "ask:noExpression", "\(s)") }

    /// 셈을 잇는 말 · 겹수 뒤에 붙어 쓴 수는 띄어 쓴 것과 같다.
    @Test(arguments: [("지금부터석달뒤", "지금부터 석 달 뒤"), ("지금부터세해뒤", "지금부터 세 해 뒤"), ("열세해 전", "13년 전"), ("스물두해 전", "22년 전")])
    func gluedAfterAConnectorIsACount(_ glued: String, _ spaced: String) {
        #expect(!said(spaced).hasPrefix("ask:"), "\(spaced)")
        #expect(said(glued) == said(spaced), "\(glued)")
    }

    /// 「이 달 · 이 주 · 이 해 안에」는 「이번 달 · 이번 주 · 올해 안에」다 — 「이」는 수 2 가 아니다. 맞은 토막에는 말한 글자가 남는다.
    @Test(arguments: [("이 달", "이번 달"), ("이달", "이번 달"), ("이 주", "이번 주"), ("이 해", "올해")])
    func thisUnitWithinReadsAsThisOne(_ a: String, _ b: String) {
        for tail in ["안에", "안엔", "안으로", "이내에"] {
            // 「부터 · 하고」 뒤의 「이 주」는 가릴 수 없는 꼴이라 따로다
            for frame in a == "이 주" ? ["% 끝낸다", "보고서는 % 냈다"] : ["% 끝낸다", "작년 3월부터 % 끝냈다", "결혼하고 % 끝낸다"] {
                let (x, y) = (frame.replacingOccurrences(of: "%", with: "\(a) \(tail)"), frame.replacingOccurrences(of: "%", with: "\(b) \(tail)"))
                for direction in [SpokenReading.Direction.past, .future] { #expect(said(x, direction: direction) == said(y, direction: direction), "\(x)") }
            }
        }
        guard case .span(let s) = SpokenReading.read("\(a) 안에 끝낸다", now: day("2040-10-10"), zone: zone) else { Issue.record("\(a) 안에"); return }
        #expect(s.phrase == a.replacingOccurrences(of: " ", with: ""), "\(s.phrase)")
    }

    /// 「이 · 일」 뒤의 달 · 해 · 일과 「한 · 두 · 세 · 네 · 석 · 넉」 뒤의 「일」은 수가 아니다 — 가릴 수 없으면 읽지 않는다.
    @Test(arguments: [
        "이 달 전에 샀다", "이달 전에 샀다", "이 일 전에 만났다", "이 해 전에 갔다", "이 달 후에 본다", "이주 안에 끝낸다", "이해 안에 끝낸다", "일 달 안에 끝낸다",
        "세일 전에 샀다", "네일 전에 예약했다", "세일 안에 산다", "세 일 전에 왔다", "한 일 전에 일어났다", "한일 전 봤다", "두 일 뒤에 본다", "석 일 안에 끝낸다", "세일 동안 많이 샀다",
    ])
    func demonstrativesAndShortDayWordsAreNotCounts(_ s: String) {
        for direction in [SpokenReading.Direction.past, .future] { #expect(said(s, direction: direction) == "ask:noExpression", "\(s)") }
    }

    /// 길이를 여는 말 뒤의 「이 주」는 두 주인지 이번 주인지 가릴 수 없다 — 읽지 않는다.
    @Test(arguments: [
        "앞으로", "향후", "지난", "남은", "마지막", "처음", "다음", "대략", "불과", "겨우", "한", "약", "단", "딱", "채", "첫", "수술 후", "수술 후에", "그 후로", "그 뒤",
        "입사한 지", "입사한지", "개강부터", "퇴원하고", "퇴원하고 나서", "와서", "시작해서", "보자마자",
    ])
    func thisWeekAfterADurationLeadIsUnread(_ lead: String) {
        for direction in [SpokenReading.Direction.past, .future] {
            for gap in [" ", "    "] { #expect(said("\(lead)\(gap)이 주 안에 걸었다", direction: direction) == "ask:noExpression", "\(lead)") }
        }
    }

    /// 그 밖의 말 뒤의 「이 주 안에」는 이번 주다 — 끝 글자가 여는 말과 같은 낱말도.
    @Test(arguments: ["", "보고서는", "나는", "가능한", "회사에서", "그리고", "할아버지", "오후", "내일까지"])
    func thisWeekAfterAnyOtherWordIsThisWeek(_ lead: String) {
        #expect(said("\(lead) 이 주 안에 끝낸다", direction: .future) == said("\(lead) 이번 주 안에 끝낸다", direction: .future), "\(lead)")
    }

    /// 「세일 · 네일」 뒤의 길이는 나열한 길이가 아니다 — 끝 날이 그 낱말 없는 문장과 같다.
    @Test(arguments: [("3월 1일에 % 3일 동안 했다", "2040-03-03"), ("3월 1일에 % 3개월 동안 했다", "2040-05-31")])
    func shortDayWordsAreNotAListedLength(_ frame: String, _ expect: String) {
        let now = day("2040-10-10")
        for word in ["", "세일", "네일"] {
            let s = frame.replacingOccurrences(of: "%", with: word)
            #expect(SpokenReading.ending(s, start: SpokenReading.day(s, now: now, zone: zone), now: now, zone: zone)?.day.text == expect, "\(s)")
        }
    }

    /// 인용 · 제목 속의 「이번 달」은 말한 글자를 되돌리는 데 끼지 않는다.
    @Test(arguments: ["‘이번 달’이라고 적었고 이 달 안에 끝낸다", "「이번 달」이라고 적었고 이 달 안에 끝낸다", "이번 달이라는 노래를 듣고 이 달 안에 끝낸다"])
    func aQuotedThisMonthDoesNotHideTheSaidLetters(_ s: String) {
        guard case .span(let span) = SpokenReading.read(s, now: day("2040-10-10"), zone: zone) else { Issue.record("\(s)"); return }
        #expect(span.phrase == "이달", "\(span.phrase)")
    }

    /// 「이주 · 이 주 · 일주」 + 전 · 후 · 뒤는 두 주 · 한 주다 — 「일주 안에」도.
    @Test(arguments: [
        ("이주 전에 갔다", "2040-09-26..2040-09-26 exact relative none"),
        ("이 주 전에 갔다", "2040-09-26..2040-09-26 exact relative none"),
        ("이주 뒤에 간다", "2040-10-24..2040-10-24 exact relative none"),
        ("이 주 뒤에 간다", "2040-10-24..2040-10-24 exact relative none"),
        ("이 주 후에 간다", "2040-10-24..2040-10-24 exact relative none"),
        ("일주 전부터 아팠다", "2040-10-03..2040-10-03 exact relative none"),
        ("일주 뒤에 간다", "2040-10-17..2040-10-17 exact relative none"),
        ("일주 안에 끝낸다", "2040-10-17..2040-10-17 exact relative soft"),
        ("일주 이내에 갚는다", "2040-10-17..2040-10-17 exact relative soft"),
        ("2주 전에 갔다", "2040-09-26..2040-09-26 exact relative none"),
        ("이주일 전에 갔다", "2040-09-26..2040-09-26 exact relative none"),
        ("일주일 뒤에 간다", "2040-10-17..2040-10-17 exact relative none"),
        ("이 주 전이었다", "2040-09-26..2040-09-26 exact relative none"),
        ("이 주 전인데 아직이다", "2040-09-26..2040-09-26 exact relative none"),
        ("이 주 전서부터 아팠다", "2040-09-26..2040-09-26 exact relative none"),
        ("이 주 전 친구를 만났다", "2040-09-26..2040-09-26 exact relative none"),
        ("이 주 뒤로 미뤘다", "2040-10-24..2040-10-24 exact relative none"),
        ("이 주 후가 마감이다", "2040-10-24..2040-10-24 exact relative none"),
        ("서울로 이 주 후에 간다", "2040-10-24..2040-10-24 exact relative none"),
        ("바로 이주 전에 샀다", "2040-09-26..2040-09-26 exact relative none"),
        ("앞으로 이주 뒤에 간다", "2040-10-24..2040-10-24 exact relative none"),
        ("그일주 뒤에 간다", "2040-10-17..2040-10-17 exact relative none"),
    ])
    func weekFormsKeepReading(_ s: String, _ expect: String) { #expect(said(s, direction: s.contains("안에") || s.contains("이내") ? .future : .past) == expect, "\(s)") }

    /// 「전 · 후 · 뒤」가 다른 낱말의 첫 글자이거나 「이 · 일」이 앞 낱말의 끝이면 두 주 · 한 주가 아니다 — 「세계 일주」도.
    @Test(arguments: [
        "이 주 전체를 쉬었다", "이 주 전부 바빴다", "이 주 전시를 봤다", "이 주 전화를 걸었다", "이 주 전주에 간다", "이 주 후반에 갔다", "이 주 뒤풀이에 갔다",
        "일주 전시회에 갔다", "매일 주전자에 물을 끓인다", "아이 주 전부터 아팠다", "친구들이 주 전부터 모였다",
        "세계 일주 후에 귀국했다", "전국 일주 전에 샀다", "세계 일주 안에 끝내겠다",
    ])
    func wordsThatOnlyLookLikeWeeksAreUnread(_ s: String) {
        for direction in [SpokenReading.Direction.past, .future] { #expect(said(s, direction: direction) == "ask:noExpression", "\(s)") }
    }

    /// 수로 말한 꼴은 그대로 읽는다 — 숫자 · 「이 개월」 · 「이 주일」 · 「이 년」 · 다섯부터의 「일」 · 「한 일주일」.
    @Test(arguments: [
        ("2달 안에 끝낸다", "2040-12-01..2040-12-31 circa relative soft"),
        ("이 개월 안에 끝낸다", "2040-12-01..2040-12-31 circa relative soft"),
        ("이 주일 안에 끝낸다", "2040-10-24..2040-10-24 exact relative soft"),
        ("이 년 안에 끝낸다", "2042-01-01..2042-12-31 circa relative soft"),
        ("삼 일 전에 왔다", "2040-10-07..2040-10-07 exact relative none"),
        ("다섯 일 전에 왔다", "2040-10-05..2040-10-05 exact relative none"),
        ("2 일 전에 왔다", "2040-10-08..2040-10-08 exact relative none"),
        ("한 일주일 전에 왔다", "2040-10-03..2040-10-03 exact relative none"),
        ("세 달 전에 이사했다", "2040-07-01..2040-07-31 month relative none"),
    ])
    func countedFormsKeepReading(_ s: String, _ expect: String) { #expect(said(s, direction: s.contains("안에") ? .future : .past) == expect, "\(s)") }

    /// 고유어 수 낱말은 어느 것이든 「N 달 안에」로 읽힌다 — 「안에」의 수 목록이 표와 갈리지 않는다.
    @Test func everyNativeNumberWordReadsWithin() {
        for word in Words.shared.nativeCount.keys.sorted() {
            #expect(said("\(word) 달 안에 끝낸다", direction: .future).hasSuffix(" circa relative soft"), "\(word)")
        }
    }
}
