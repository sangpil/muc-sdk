import Foundation
import Testing
@testable import SpokenTime

// 말 고침 · 고름 · 때가 둘 · 범위의 끝.

extension SaidTimesTests {
    /// 말 고침 — 정정 표지 앞의 때를 가리고 나중 것을 읽는다 · 표지 뒤에 때가 없으면 걸리지 않는다 · 때가 아닌 것의 정정은 아니다.
    @Test(arguments: [
        ("4년 전 아니 6년 전에 우물을 팠다", "2034-01-01..2034-12-31 year relative none"),
        ("4년 전이 아니라 6년 전에 우물을 팠다", "2034-01-01..2034-12-31 year relative none"),
        ("4년 전은 아니고 6년 전에 우물을 팠다", "2034-01-01..2034-12-31 year relative none"),
        ("4년 전, 아니다, 6년 전에 우물을 팠다", "2034-01-01..2034-12-31 year relative none"),
        ("4년 전, 정정할게, 6년 전에 우물을 팠다", "2034-01-01..2034-12-31 year relative none"),
        ("4년 전, 다시 말하면 6년 전에 우물을 팠다", "2034-01-01..2034-12-31 year relative none"),
        ("4년 전에 우물을 팠다. 아니, 6년 전에.", "2034-01-01..2034-12-31 year relative none"),
        ("4년 전. 아니다. 6년 전에 우물을 팠다", "2034-01-01..2034-12-31 year relative none"),
        ("그저께 심은 게 아니라 어제 심었다", "2040-10-09..2040-10-09 exact relative none"),
        ("4년 전은 아니고 옛날에 팠다", "ask:unbounded"),
        ("그저께 아니 어릴 때 심었다", "ask:needsBirth"),
        ("작년 3월 아니 4월에 심었다", "2039-04-01..2039-04-30 month relative none"),
        ("2033년 3월이 아니라 5월에 심었다", "2033-05-01..2033-05-31 month absolute none"),
        ("3월 2일 아니 3일에 심었다", "2040-03-03..2040-03-03 exact absolute none"),
        ("작년 여름 아니 가을에 심었다", "2039-09-01..2039-11-30 circa relative+season soft"),
        ("지난달에 아니 그럴 리가 없다", "2040-09-01..2040-09-30 month relative none"),
        ("그저께 이게 아니고 모레 먹는다", "2040-10-08..2040-10-08 exact relative none"),
        ("그저께 그게 아니라 모레 먹는다", "2040-10-08..2040-10-08 exact relative none"),
        ("그저께 밥 아니 떡을 모레 먹는다", "2040-10-08..2040-10-08 exact relative none"),
        ("그저께, 아니 떡을 모레 먹는다", "2040-10-08..2040-10-08 exact relative none"),
        ("그저께 바다 아니고 모레 산에 간다", "2040-10-08..2040-10-08 exact relative none"),
        ("2041년 아니 2042년 아니 2043년 아니 2044년 아니 2045년 아니 2046년 아니 2047년 아니 2048년에 심었다", "2041-01-01..2041-12-31 year absolute none"),
        ("작년, 아니 4월에 심었다", "2039-04-01..2039-04-30 month relative none"),
        ("작년에 아니 글쎄 예전에 심었다", "2039-01-01..2039-12-31 year relative none"),
        ("작년에 아니나 다를까 시들었다", "2039-01-01..2039-12-31 year relative none"),
        ("그저께 감나무가 아니라 밤나무를 심었다", "2040-10-08..2040-10-08 exact relative none"),
        ("그저께 감나무가 아니라 밤나무를 심고 어제 물을 줬다", "2040-10-08..2040-10-08 exact relative none"),
        ("2033년 3월 2일부터 5일 아니 7일 까지 쉬었다", "2033-03-02..2033-03-07 month absolute none"),
        ("작년 일은 내 잘못이 아니다. 그저께 들었다.", "2040-10-08..2040-10-08 exact relative none"),
    ])
    func correctionTakesLater(_ s: String, _ expect: String) { #expect(said(s) == expect, "\(s)") }

    /// 끝 날도 고친 글에서 읽는다 — 끝만 고치면 시작의 해를 잇는다.
    @Test func correctedEnd() {
        let now = day("2040-10-10"), s = "2033년 3월부터 5월 아니 6월까지 쉬었다"
        #expect(said(s) == "2033-03-01..2033-06-30 year absolute none")
        let a = SpokenReading.day(s, now: now, zone: zone)
        #expect(a?.text == "2033-03-01")
        #expect(SpokenReading.end(s, start: a, now: now, zone: zone)?.text == "2033-06-01")
    }

    /// 고름 · 망설임 — 맞닿거나 겹치면 합친 구간(흐림) · 떨어지면 묻는다.
    @Test(arguments: [
        ("작년이었나 올해였나 우물을 팠다", "2039-01-01..2040-12-31 period relative soft"),
        ("작년인지 재작년인지 우물을 팠다", "2038-01-01..2039-12-31 period relative soft"),
        ("작년이나 재작년에 우물을 팠다", "2038-01-01..2039-12-31 period relative soft"),
        ("그저께 아니면 어제 심었다", "2040-10-08..2040-10-09 circa relative soft"),
        ("어제 아니면 그저께 아니면 3일 전에 심었다", "2040-10-07..2040-10-09 circa relative soft"),
        ("그저께 저녁이나 어제 아침에 심었다", "2040-10-08..2040-10-09 circa relative soft"),
        ("작년 3월이나 4월에 심었다", "2039-03-01..2039-04-30 circa relative soft"),
        ("작년 여름이나 가을에 심었다", "2039-06-01..2039-11-30 circa relative+season soft"),
        ("3월 2일이나 3일에 심었다", "2040-03-02..2040-03-03 circa absolute soft"),
        ("3월 2일이나 9일에 심었다", "ask:conflict"),
        ("올해 아니면 7년 전에 심었다", "ask:conflict"),
        ("그저께 아니면 모레 심는다", "ask:conflict"),
        ("4년 전 아니면 6년 전에 심었다", "ask:conflict"),
    ])
    func choiceMergesOrAsks(_ s: String, _ expect: String) { #expect(said(s) == expect, "\(s)") }

    @Test func ageChoice() {
        #expect(said("서른 살이나 서른한 살 때 옮겼다", "born", now: later) == "2079-01-01..2081-12-31 period age soft")
        #expect(said("고2 때인지 고3 때인지 옮겼다", "born", now: later) == "2067-03-01..2069-02-28 period grade soft")
    }

    /// 겹치지 않는 사건의 때 둘 = 묻기 + 후보(나온 차례) · 겹치면 지금처럼 좁힌다.
    @Test func twoTimesAsk() {
        let cases: [(String, String, [String])] = [
            ("30년 전, 내가 30대에 우물을 팠다", "born", ["2060-01-01..2060-12-31", "2079-01-01..2089-12-31"]),
            ("내가 30대에, 30년 전에 우물을 팠다", "born", ["2079-01-01..2089-12-31", "2060-01-01..2060-12-31"]),
            ("어제, 그저께, 어제에 심었다", "none", ["2090-10-09..2090-10-09", "2090-10-08..2090-10-08"]),
            ("매일 걷는다. 재작년 그리고 올해 거뒀다.", "none", ["2088-01-01..2088-12-31", "2090-01-01..2090-12-31"]),
            ("작년, 재작년 때 온실을 지었다", "none", ["2089-01-01..2089-12-31", "2088-01-01..2088-12-31"]),
            ("재작년 그리고 올해 거뒀다", "none", ["2088-01-01..2088-12-31", "2090-01-01..2090-12-31"]),
            ("스무 살 때 그리고 서른 살 때 걸었다", "born", ["2069-01-01..2070-12-31", "2079-01-01..2080-12-31"]),
            ("3월 그리고 8월에 거뒀다", "none", ["2090-03-01..2090-03-31", "2090-08-01..2090-08-31"]),
            ("올해 2월 3일 그리고 내년3월5일에 걸었다", "none", ["2090-02-03..2090-02-03", "2091-03-05..2091-03-05"]),
            ("재작년 그리고 올해 3월에 거뒀다", "none", ["2088-01-01..2088-12-31", "2090-03-01..2090-03-31"]),
            ("그저께 그리고 어제, 어제 또 줬다", "none", ["2090-10-08..2090-10-08", "2090-10-09..2090-10-09"]),
            ("스무 살 때 그리고 서른 살 때 매주 걸었다", "born", ["2069-01-01..2070-12-31", "2079-01-01..2080-12-31"]),
            ("올해 3월 그리고 작년에 심었다", "none", ["2090-03-01..2090-03-31", "2089-01-01..2089-12-31"]),
            ("작년 3월이나 7월에 심었다. 올해 거뒀다.", "none", ["2089-03-01..2089-03-31", "2089-07-01..2089-07-31"]),
            ("2085년 아니면 2088년 말에 심었다", "none", ["2085-01-01..2085-12-31", "2088-10-01..2088-12-31"]),
            ("올해 아니면 7년 전에 심었다", "none", ["2090-01-01..2090-12-31", "2083-01-01..2083-12-31"]),
        ]
        for (s, c, expect) in cases {
            #expect(said(s, c, now: later) == "ask:conflict", "\(s)")
            #expect(rivals(s, c, now: later) == expect, "\(s)")
        }
        #expect(said("2068년 고3 때 옮겼다", "born", now: later) == "2068-03-01..2068-12-31 year absolute+grade none")
        guard case .ask(let a) = spoken("30년 전, 내가 30대에 우물을 팠다", "born", now: later) else { Issue.record("묻기가 아니다"); return }
        #expect(a.rule == "conflict" && a.direction == nil && a.candidates.map(\.phrase) == ["30년전", "30대"])
        guard case .ask(let b) = spoken("작년 그리고 올해쯤 거뒀다", now: later) else { Issue.record("묻기가 아니다"); return }
        #expect(b.candidates.map(\.soft) == [false, true])   // 후보는 저마다 제 글만 읽는다
        #expect(SpokenReading.day("재작년 그리고 올해 거뒀다", now: day(later), zone: zone) == nil)   // 날 하나는 고르지 않는다
    }

    /// 다투지 않는 둘 — 날 단위 뒤의 해 없는 달 · 다른 문장 · 맞서는 마디 · 「뒤 · 전」의 폭 · 견줌 · 낱말 가운데의 글꼴 · 때 표지 없는 나이.
    @Test(arguments: [
        ("그저께 3월 모종을 골랐다", "none", "2090-10-08..2090-10-08 exact relative none"),
        ("2085년 3월에 심어서 8월에 거뒀다", "none", "2085-03-01..2085-03-31 month absolute none"),
        ("그저께 심었다. 작년에도 심었다.", "none", "2090-10-08..2090-10-08 exact relative none"),
        ("작년 이맘때 모였는데 올해도 모인다", "none", "2089-10-01..2089-10-31 circa relative soft"),
        ("결혼하고 나서 2085년에 옮겼다", "full", "2085-01-01..2085-12-31 year absolute none"),
        ("결혼 전에 2077년에 옮겼다", "full", "2077-01-01..2077-12-31 year absolute none"),
        ("신혼 때는 곁방세 살았다", "full", "2081-10-10..2083-10-09 period lifeEvent soft"),
        ("작년에 살던 집에서 곁방세 살았다", "born", "2089-01-01..2089-12-31 year relative none"),
        ("그저께 팔을 재수술했다", "born", "2090-10-08..2090-10-08 exact relative none"),
        ("2071년 고3 때 옮겼다", "born", "2071-01-01..2071-12-31 year absolute none"),
        ("결혼하기 전에 2085년에 옮겼다", "full", "2085-01-01..2085-12-31 year absolute none"),
        ("내년 달력이 그저께 왔다", "none", "2090-10-08..2090-10-08 exact relative none"),
        ("4년 전 그저께 옮겼다", "none", "2086-10-08..2086-10-08 exact relative none"),
        ("두 살이나 다섯 살 어린 사촌이 왔다", "born", "2051-01-01..2052-12-31 period age soft"),
        ("5년 전 3월에 옮겼다", "none", "2085-03-01..2085-03-31 month relative none"),
        ("고3 때 5월 잔치에 갔다", "born", "2068-05-01..2068-05-31 month grade none"),
        ("80년대 노래를 고3 때 들었다", "born", "2068-03-01..2069-02-28 year grade none"),
        ("내 어릴 때 일이 떠오른다", "born", "2050-05-10..2063-02-28 period era soft"),
        ("그저께에. 작년에도 심었다.", "none", "2090-10-08..2090-10-08 exact relative none"),
        ("그저께에 푸른어제는 들렸다", "none", "2090-10-08..2090-10-08 exact relative none"),
        ("지난주 금요일에 산 책을 3일 후배에게 줬다", "none", "2090-10-06..2090-10-06 exact relative none"),
        ("지난주 금요일에 산 책은 어제보다 비싸다", "none", "2090-10-06..2090-10-06 exact relative none"),
        ("지난주 금요일에 산 책을 내 어릴 때 일로 여겼다", "born", "2090-10-06..2090-10-06 exact relative none"),
        ("5년 전에, 3월에 옮겼다", "none", "2090-03-01..2090-03-31 month absolute none"),
        ("80년대에, 고3 때는 놀았다", "born", "2080-01-01..2089-12-31 period absolute soft"),
        ("재작년에 심어 올해는 거뒀다", "none", "2088-01-01..2088-12-31 year relative none"),
        ("재작년에 앓다가 올해는 나았다", "none", "2088-01-01..2088-12-31 year relative none"),
        ("재작년에 만나 올해는 헤어졌다", "none", "2088-01-01..2088-12-31 year relative none"),
        ("그저께에 본 뒤 어제는 쉬었다", "none", "2090-10-08..2090-10-08 exact relative none"),
        ("비가 와 그저께 쉬었다", "none", "2090-10-08..2090-10-08 exact relative none"),
        ("수능 끝나고는 1967년 12월에 걸었다", "early", "1967-12-01..1967-12-31 month absolute none"),
        ("수능 끝나고 1967년 12월에 걸었다", "early", "1967-12-01..1967-12-31 month absolute none"),
        ("두 살 어린 사촌을 그저께 만났다", "born", "2090-10-08..2090-10-08 exact relative none"),
        ("고3 사촌이 그저께 다녀갔다", "born", "2090-10-08..2090-10-08 exact relative none"),
        ("그저께 작년보다 더웠다", "none", "2090-10-08..2090-10-08 exact relative none"),
        ("3년 후배를 그저께 만났다", "none", "2090-10-08..2090-10-08 exact relative none"),
        ("모레 들른다고 그저께 말했다", "none", "2090-10-08..2090-10-08 exact relative none"),
        ("그저께 80년대 노래가 들렸다", "none", "2090-10-08..2090-10-08 exact relative none"),
        ("그저께 푸른어제가 들렸다", "none", "2090-10-08..2090-10-08 exact relative none"),
        ("그저께 내 일이 끝났다", "none", "2090-10-08..2090-10-08 exact relative none"),
        ("그저께 80년대 노래를 틀었다", "none", "2090-10-08..2090-10-08 exact relative none"),
    ])
    func notRivals(_ s: String, _ c: String, _ expect: String) { #expect(said(s, c, now: later) == expect, "\(s)") }

    /// 잇는 꼴로 이은 겹치지 않는 두 때는 묻지 않는다 — 읽는 차례가 고른 하나 그대로(「그리고」는 잇는 꼴이 아니라 나란히 세운 것이라 묻는다).
    @Test(arguments: [
        ("재작년에 심어서 올해 거뒀다", "2038-01-01..2038-12-31 year relative none"),
        ("재작년에 사서 올해 거뒀다", "2038-01-01..2038-12-31 year relative none"),
        ("2033년에 만나고 2036년에 헤어졌다", "2033-01-01..2033-12-31 year absolute none"),
        ("2033년에 심고서 2036년에 거뒀다", "2033-01-01..2033-12-31 year absolute none"),
        ("2033년에 심고 나서 2036년에 거뒀다", "2033-01-01..2033-12-31 year absolute none"),
        ("그저께 앓다가 오늘 나았다", "2040-10-08..2040-10-08 exact relative none"),
        ("작년에 심었는데 올해 시들었다", "2039-01-01..2039-12-31 year relative none"),
        ("작년에 추운데 올해 따뜻하다", "2039-01-01..2039-12-31 year relative none"),
        ("2033년에 심었지만 2036년에 시들었다", "2033-01-01..2033-12-31 year absolute none"),
        ("작년에 이어 올해도 심었다", "2039-01-01..2039-12-31 year relative none"),
        ("작년에 이어서 올해도 심었다", "2039-01-01..2039-12-31 year relative none"),
        ("2033년에 심고 1년 뒤에 거뒀다", "2034-01-01..2034-12-31 circa relative soft"),   // 거리는 앞에 말한 때에서 센다
        ("지난달에 다쳐서 어제 나았다", "2040-10-09..2040-10-09 exact relative none"),
        ("4년 전에 옮기고 2039년에 또 옮겼다", "2039-01-01..2039-12-31 year absolute none"),
        ("3월에 심어서 8월에 거뒀다", "2040-03-01..2040-03-31 month absolute none"),
        ("그저께 그리고 어제 심었다", "ask:conflict"),
        ("작년, 재작년에 심었다", "ask:conflict"),
        ("작년 마을에서 그저께 들에서 걸었다", "2040-10-08..2040-10-08 exact relative none"),
    ])
    func joinedClausesKeepOneReading(_ s: String, _ expect: String) { #expect(said(s) == expect, "\(s)") }

    /// 나이 · 나잇대 범위 — A 의 처음 … B 의 끝(끝을 버리지 않는다) · 해 · 달의 「A에서 B 사이 · A~B」는 읽는 차례 그대로.
    @Test(arguments: [
        ("33살에서 36살 사이에 공방을 열었다", "born", "2082-01-01..2086-12-31 period age soft"),
        ("33살부터 36살 사이에 공방을 열었다", "born", "2082-01-01..2086-12-31 period age soft"),
        ("33살부터 36살까지 공방을 열었다", "born", "2082-01-01..2086-12-31 period age soft"),
        ("33에서 36살 사이에 공방을 열었다", "born", "2082-01-01..2086-12-31 period age soft"),
        ("33~36살 때 공방을 열었다", "born", "2082-01-01..2086-12-31 period age soft"),
        ("서른셋에서 서른여섯 사이에 공방을 열었다", "born", "2082-01-01..2086-12-31 period age soft"),
        ("만 33세에서 36세 사이에 공방을 열었다", "born", "2083-05-10..2087-05-09 period age none"),
        ("33살에서 36살 사이에 공방을 열었다", "none", "ask:needsBirth"),
        ("20대에서 30대 사이에 공방을 열었다", "born", "2069-01-01..2089-12-31 period ageBand soft"),
        ("2081년에서 2084년 사이에 공방을 열었다", "none", "2081-01-01..2081-12-31 year absolute none"),
        ("2081년~2084년에 공방을 열었다", "none", "2081-01-01..2084-12-31 period absolute none"),
        ("2081년 3월에서 5월 사이에 공방을 열었다", "none", "2081-03-01..2081-03-31 month absolute none"),
    ])
    func rangesKeepTheEnd(_ s: String, _ c: String, _ expect: String) { #expect(said(s, c, now: later) == expect, "\(s)") }

    /// 「전후」는 쯤 · 무렵과 같은 흐림 — 넓히지 않고 「N년 전」의 「전」으로 읽지 않는다.
    @Test(arguments: [
        ("2081년 전후에 옮겼다", "none", "2081-01-01..2081-12-31 circa absolute soft"),
        ("88년 전후에 옮겼다", "none", "ask:noExpression"),
        ("3일 전후로 닿는다", "none", "ask:noExpression"),
        ("10년 전 후배가 왔다", "none", "2080-01-01..2080-12-31 year relative none"),
        ("3일 전 후기를 적었다", "none", "2090-10-07..2090-10-07 exact relative none"),
        ("몇 년 전후로 닿는다", "none", "ask:noExpression"),
        ("서른 살 전후에 옮겼다", "born", "2079-01-01..2080-12-31 period age soft"),
        ("30대 전후에 옮겼다", "born", "2079-01-01..2089-12-31 period ageBand soft"),
        ("결혼 전후에 옮겼다", "full", "2081-10-10..2081-10-10 exact lifeEvent soft"),
    ])
    func beforeAndAfterIsVague(_ s: String, _ c: String, _ expect: String) { #expect(said(s, c, now: later) == expect, "\(s)") }
}
