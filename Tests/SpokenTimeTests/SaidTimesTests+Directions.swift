import Foundation
import Testing
@testable import SpokenTime

// 상한(「안에」) · 방향만 있는 말 · 맞은 토막.

extension SaidTimesTests {
    /// 「N년 안에 · 이내에」 = 앞일이면 「N년 뒤」와 같은 자리 · 흐림(상한을 점으로) · 지난 일이면 햇수.
    @Test(arguments: [
        ("6년 안에 배를 사고 싶다", "2046-01-01..2046-12-31 circa relative soft"),
        ("6년 이내에 배를 사고 싶다", "2046-01-01..2046-12-31 circa relative soft"),
        ("6년 안에는 배를 사고 싶다", "2046-01-01..2046-12-31 circa relative soft"),
        ("5달 안에 배를 사고 싶다", "2041-03-01..2041-03-31 circa relative soft"),
        ("반년 안에 배를 사고 싶다", "2041-04-01..2041-04-30 circa relative soft"),
        ("2주 안에 배를 사고 싶다", "2040-10-24..2040-10-24 exact relative soft"),
        ("사흘 안에 배를 사고 싶다", "2040-10-13..2040-10-13 exact relative soft"),
        ("12일 안에 배를 사고 싶다", "2040-10-22..2040-10-22 exact relative soft"),
        ("올해 안에 4년 전에 빌린 배를 돌려준다", "2040-01-01..2040-12-31 year relative none"),
        ("4년 전에, 6년 안에 떠난다", "2036-01-01..2036-12-31 year relative none"),
        ("4년 전에 빌린 배를 6년 안에 돌려준다", "2046-01-01..2046-12-31 circa relative soft"),
        ("5년 안에 결혼하고 싶다", "2045-01-01..2045-12-31 circa relative soft"),
        ("2년 안에 5월에 떠난다", "2041-05-01..2041-05-31 month absolute none"),
        ("집 안에 배를 두고 싶다", "ask:noExpression"),
        ("6년 안 됐다", "ask:noExpression"),
        ("12월 3일 안에 떠난다", "2040-12-03..2040-12-03 exact absolute none"),
    ])
    func withinIsThePointAhead(_ s: String, _ expect: String) { #expect(said(s, direction: .future) == expect, "\(s)") }

    /// 상한 안에 생년으로 읽은 때가 있으면 그 때다.
    @Test func withinYieldsToAge() {
        #expect(said("10년 안에 마흔다섯 살 때 배를 산다", "born", now: later, direction: .future) == "2094-01-01..2095-12-31 period age soft")
    }

    @Test func withinAfterAnEvent() {
        #expect(said("결혼하고 5년 안에 배를 산다", direction: .future) == "ask:needsAnchor:wedding")   // 그 사건부터 센 것 — 오늘부터 세지 않는다
        #expect(said("20대에 5년 안에 배를 산다", "born", now: "2075-10-10", direction: .future) == "2069-01-01..2079-12-31 period ageBand soft")
    }
    @Test func withinInThePast() {
        for s in ["6년 안에 배를 세 번 샀다", "사흘 안에 다 읽었다", "6년 이내에 갚았다"] { #expect(said(s) == "ask:noExpression", "\(s)") }
        let d = SpokenReading.day("6년 안에 배를 사고 싶다", now: day("2040-10-10"), zone: zone, direction: .future)
        #expect(d.map { "\($0.text) \($0.precision.rawValue)" } == "2046-01-01 circa")
    }

    /// 방향만 있는 말 — 끝 없는 때(묻기) + 낱말이 품은 방향 · 날은 짓지 않는다 · 주제 · 이름 · 토씨 없는 낱말은 때가 아니다.
    @Test func directionOnly() {
        let cases: [(String, SpokenReading.Direction?)] = [
            ("미래에 배를 사겠다", .future), ("먼 미래에는 배를 사겠다", .future), ("미래엔 배를 사겠다", .future), ("나중에 배를 사겠다", .future),
            ("훗날 배를 사겠다", .future), ("다음에 배를 사겠다", .future),
            ("과거에 배를 탔다", .past), ("과거엔 배를 탔다", .past), ("예전에 배를 탔다", .past), ("옛날에 배를 탔다", .past), ("오래전 배를 탔다", .past),
            ("한참 전에 배를 탔다", .past), ("몇 년 전에 배를 탔다", .past),
            ("언젠가 배를 사겠다", nil), ("그때 배를 탔다", nil), ("나중에 예전 배를 사겠다", nil),
        ]
        for (s, expect) in cases {
            for hint in SpokenReading.Direction.allCases {
                guard case .ask(let a) = spoken(s, direction: hint) else { Issue.record("묻기가 아니다 — \(s)"); continue }
                #expect(a.reason == .unbounded && a.direction == expect && a.candidates.isEmpty && a.rule == "vague", "\(s)")
            }
        }
        for s in ["미래에 대한 그림을 그렸다", "과거에 관해 물었다", "미래에셋을 지났다", "미래 그림을 그렸다", "과거에서 온 편지를 읽었다"] {
            guard case .ask(let a) = spoken(s) else { Issue.record("묻기가 아니다 — \(s)"); continue }
            #expect(a.reason == .noExpression && a.direction == nil, "\(s)")
        }
        #expect(said("과거에 배를 작년에 탔다") == "2039-01-01..2039-12-31 year relative none")
    }

    /// 맞은 토막 — 문장 전체가 아니라 때로 읽은 글자만(빈칸을 뺀다).
    @Test(arguments: [
        ("우리는 그저께 연못을 팠다", "그저께"),
        ("우리는 4년 전에 연못을 팠다", "4년전"),
        ("우리는 작년 여름에 연못을 팠다", "작년여름"),
        ("우리는 작년에 연못을 5월에 팠다", "작년5월"),
        ("우리는 2033년 3월 2일에 연못을 팠다", "2033년3월2일"),
        ("우리는 73년 6월에 연못을 팠다", "73년6월"),
        ("우리는 2033년쯤 연못을 팠다", "2033년쯤"),
        ("우리는 작년 말에 연못을 팠다", "작년말"),
        ("우리는 지난주에 연못을 팠다", "지난주"),
        ("우리는 80년대 말에 연못을 팠다", "80년대말"),
        ("우리는 최근에 연못을 팠다", "최근"),
        ("우리는 3월 3일부터 5일까지 연못을 팠다", "3월3일부터5일까지"),
        ("우리는 그저께 아니면 어제 연못을 팠다", "그저께어제"),
        ("우리는 4년 전 아니 6년 전에 연못을 팠다", "6년전"),
        ("그저께 매주 들르던 꽃집에 들렀다", "그저께"),
        ("2033년에 10년에 한 번 피는 꽃을 봤다", "2033년"),
    ])
    func phraseIsTheMatch(_ s: String, _ expect: String) {
        guard case .span(let r) = spoken(s) else { Issue.record("구간이 아니다 — \(s)"); return }
        #expect(r.phrase == expect, "\(s)")
    }
    @Test func phraseOfNarrowed() {
        guard case .span(let r) = spoken("우리는 2068년 고3 때 연못을 팠다", "born", now: later) else { Issue.record("구간이 아니다"); return }
        #expect(r.phrase == "2068년고3")
    }

    /// 토박이 수 뒤의 「세」는 바로 뒤가 「살」일 때만 나이다 — 세우다 · 세다 · 세트 · 세차 · 「세 명」은 아니다(「세」로 세는 나이는 아라비아 수만).
    @Test(arguments: [
        Said("등대 하나 세우자", "ask:noExpression", in: "born", now: later),
        Said("기둥 둘 세워 둬", "ask:noExpression", in: "born", now: later),
        Said("말뚝 셋 세어 보자", "ask:noExpression", in: "born", now: later),
        Said("울타리 여덟 세웠다", "ask:noExpression", in: "born", now: later),
        Said("그릇 열 세트를 샀다", "ask:noExpression", in: "born", now: later),
        Said("수레 하나 세차했다", "ask:noExpression", in: "born", now: later),
        Said("마흔세 개를 옮겼다", "ask:noExpression", in: "born", now: later),
        Said("열세에 몰렸다", "ask:noExpression", in: "born", now: later),
        Said("떡 하나 세 조각", "ask:noExpression", in: "born", now: later),
        Said("두세 번 갔다", "ask:noExpression", in: "born", now: later),
        Said("30대 길목에 등대 하나 세워 줘", "2079-01-01..2089-12-31 period ageBand soft", in: "born", now: later),
        Said("그저께 등대 하나 세웠다", "2090-10-08..2090-10-08 exact relative none", in: "born", now: later),
        Said("열세 살에 배를 탔다", "2062-01-01..2063-12-31 period age soft", in: "born", now: later),
        Said("열 세 살에 배를 탔다", "2062-01-01..2063-12-31 period age soft", in: "born", now: later),
        Said("서른세 살 때 배를 탔다", "2082-01-01..2083-12-31 period age soft", in: "born", now: later),
        Said("두세 살 때 배를 탔다", "2051-01-01..2052-12-31 period age soft", in: "born", now: later),
        Said("만 열세 살에 배를 탔다", "2063-05-10..2064-05-09 year age none", in: "born", now: later),
        Said("만두 세 개", "ask:noExpression", in: "born", now: later),
        Said("30세에 배를 탔다", "2079-01-01..2080-12-31 period age soft", in: "born", now: later),
        Said("3세에서 5세 사이에 섬에 살았다", "2052-01-01..2055-12-31 period age soft", in: "born", now: later),
        Said("열셋에 배를 탔다", "2062-01-01..2063-12-31 period age soft", in: "born", now: later),
        Said("만 서른세에 배를 탔다", "ask:noExpression", in: "born", now: later),
        Said("서른세쯤 모였다", "ask:noExpression", in: "born", now: later),
        Said("열세에서 스물 사이", "ask:noExpression", in: "born", now: later),
    ])
    func nativeSeIsAgeOnlyBeforeSal(_ r: Said) { r.check() }

    /// 정정 표지 앞에 군말(아 · 어 · 음 · 에)이 끼고 쉼표가 있어도 말 고침이다 — 표지 없는 군말은 아니다.
    @Test(arguments: [
        Said("4년 전, 아 아니다, 6년 전에 우물을 팠다", "2034-01-01..2034-12-31 year relative none"),
        Said("4년 전, 음 아니, 6년 전에 우물을 팠다", "2034-01-01..2034-12-31 year relative none"),
        Said("4년 전에, 에 아니라 6년 전에 우물을 팠다", "2034-01-01..2034-12-31 year relative none"),
        Said("모레, 어 아니 글피 간다", "2040-10-13..2040-10-13 exact relative none"),
        Said("3월 2일, 아 아니, 3월 5일에 심었다", "2040-03-05..2040-03-05 exact absolute none"),
        Said("30대, 아 아니다, 40대 때 우물을 팠다", "2089-01-01..2099-12-31 period ageBand soft", in: "born", now: later),
        Said("4년 전에 팠다. 아 아니다, 6년 전이다.", "2034-01-01..2034-12-31 year relative none"),
        Said("작년에 아 참 힘들었다", "2039-01-01..2039-12-31 year relative none"),
        Said("그저께 아 아니나 다를까 비가 왔다", "2040-10-08..2040-10-08 exact relative none"),
        Said("그저께 동무가, 아 아니 형이 왔다", "2040-10-08..2040-10-08 exact relative none"),
        Said("그저께 동무가 어, 아니라 형이 왔다", "2040-10-08..2040-10-08 exact relative none"),
        Said("그저께 동무를 봤다, 어 아니라 모레 본다", "2040-10-08..2040-10-08 exact relative none"),
        Said("아 아니다 그저께 갔다", "2040-10-08..2040-10-08 exact relative none"),
    ])
    func correctionWithFiller(_ r: Said) { r.check() }

    /// 붙여 쓴 「어제오늘」은 요즘이라 때가 아니다(띄어 쓴 「어제 오늘」 · 「오늘내일」은 그대로).
    @Test(arguments: [
        Said("어제오늘 생긴 일이 아니다", "ask:noExpression"),
        Said("어제오늘 사이에 꽃이 졌다", "ask:noExpression"),
        Said("어제오늘이 아니라 작년부터 그랬다", "2039-01-01..2039-12-31 year relative none"),
        Said("어제 오늘 내내 바람이 불었다", "2040-10-09..2040-10-09 exact relative none"),
        Said("오늘내일 중으로 심는다", "2040-10-10..2040-10-10 exact relative none"),
        Said("어제오늘내일 바쁘다", "2040-10-09..2040-10-09 exact relative none"),
        Said("그어제오늘 바쁘다", "2040-10-09..2040-10-09 exact relative none"),
    ])
    func daysTogether(_ r: Said) { r.check() }
}
