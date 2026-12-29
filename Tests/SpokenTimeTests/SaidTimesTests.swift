import Foundation
import Testing
@testable import SpokenTime

// 때가 아닌 것 · 말 고침 · 때가 둘 · 꾸미는 때 · 상한 · 방향만 — 규칙마다 맞는 쪽 · 거르는 쪽 문장(합성 — 기준 날 · 맥락 · 기대 글의 꼴은 `SpokenTimeTests` 와 같다).

/// 묻기의 후보(「첫 날..끝 날」 — 나온 차례).
func rivals(_ sentence: String, _ context: String = "none", now: String = "2040-10-10", direction: SpokenReading.Direction = .past) -> [String] {
    guard case .ask(let a) = SpokenReading.read(sentence, now: day(now), zone: zone, context: contexts[context]!, direction: direction) else { return [] }
    return a.candidates.map { "\(text($0.from))..\(text($0.to))" }
}
func spoken(_ sentence: String, _ context: String = "none", now: String = "2040-10-10", direction: SpokenReading.Direction = .past) -> SpokenReading {
    SpokenReading.read(sentence, now: day(now), zone: zone, context: contexts[context]!, direction: direction)
}

/// 이 스레드가 쓴 CPU 시간(초) — 함께 도는 시험의 몫이 섞이지 않는다.
func spent() -> Double {
    var t = timespec()
    clock_gettime(CLOCK_THREAD_CPUTIME_ID, &t)
    return Double(t.tv_sec) + Double(t.tv_nsec) / 1e9
}

/// 길이를 따라 드는 시간인가 — `long` 번의 CPU 시간이 `short` 번의 `times` 배 안이다(길이만큼이면 길이의 배수 안팎 · 제곱이면 배수의 제곱 안팎). 절대 시간은 재지 않는다.
/// 짧은 것은 세 번 가운데 가장 짧은 값으로 보고, 긴 것은 세 번 가운데 하나가 문턱 안이면 된다(한 번 튄 값은 제곱이 아니다).
func expectGrowsWithLength(_ short: Int, _ long: Int, times: Double, _ what: String, sourceLocation: SourceLocation = #_sourceLocation, read: @escaping (Int) -> Void) {
    let took = { (n: Int) -> Double in
        let start = spent()
        read(n)
        return spent() - start
    }
    let limit = (0..<3).map { _ in took(short) }.min()! * times
    #expect((0..<3).lazy.map { _ in took(long) }.contains { $0 < limit }, "\(what): \(short) 번의 \(Int(times))배(\(limit)초)를 넘는다", sourceLocation: sourceLocation)
}

/// 문장 하나와 기대 — 맥락 · 기준 날 · 방향 · 묻기의 후보.
struct Said: Sendable, CustomTestStringConvertible {
    let s: String, expect: String, candidates: [String], context: String, now: String, direction: SpokenReading.Direction
    init(_ s: String, _ expect: String, _ candidates: [String] = [], in context: String = "none", now: String = "2040-10-10", direction: SpokenReading.Direction = .past) {
        self.s = s; self.expect = expect; self.candidates = candidates; self.context = context; self.now = now; self.direction = direction
    }
    var testDescription: String { s }
    func check() {
        #expect(said(s, context, now: now, direction: direction) == expect, "\(s)")
        #expect(rivals(s, context, now: now, direction: direction) == candidates, "\(s)")
    }
}

@Suite struct SaidTimesTests {
    /// 「N0대」는 나잇대다 — 대로 세는 이름씨가 토씨 없이 맞닿고 때 표지가 없을 때만 셈이다.
    @Test(arguments: [
        ("30대는 힘들었다", "2079-01-01..2089-12-31 period ageBand soft"),
        ("섬에서 30대를 보냈다", "2079-01-01..2089-12-31 period ageBand soft"),
        ("30대가 그립다", "2079-01-01..2089-12-31 period ageBand soft"),
        ("30대로 돌아가고 싶다", "2079-01-01..2089-12-31 period ageBand soft"),
        ("그때 나는 30대였다", "2079-01-01..2089-12-31 period ageBand soft"),
        ("내가 30대였어요", "2079-01-01..2089-12-31 period ageBand soft"),
        ("이제 30대네", "2079-01-01..2089-12-31 period ageBand soft"),
        ("30대라서 좋았다", "2079-01-01..2089-12-31 period ageBand soft"),
        ("30대 동무랑 걸었다", "2079-01-01..2089-12-31 period ageBand soft"),
        ("30대 내내 놀았다", "2079-01-01..2089-12-31 period ageBand soft"),
        ("수레 30대를 고쳤다", "2079-01-01..2089-12-31 period ageBand soft"),
        ("차를 30대 샀다", "2079-01-01..2089-12-31 period ageBand soft"),
        ("카메라는 30대 취미였다", "2079-01-01..2089-12-31 period ageBand soft"),
        ("입사 3년 차 30대였다", "2079-01-01..2089-12-31 period ageBand soft"),
        ("일한 지 오 년 차 30대다", "2079-01-01..2089-12-31 period ageBand soft"),
        ("6개월 차 30대다", "2079-01-01..2089-12-31 period ageBand soft"),
        ("버스 기사 30대였다", "2079-01-01..2089-12-31 period ageBand soft"),
        ("차는 30대에 샀다", "2079-01-01..2089-12-31 period ageBand soft"),
        ("차 안에서 30대를 보냈다", "2079-01-01..2089-12-31 period ageBand soft"),
        ("헌차 30대를 고쳤다", "2079-01-01..2089-12-31 period ageBand soft"),
        ("차, 30대를 보냈다", "2079-01-01..2089-12-31 period ageBand soft"),
        ("차 30대에 온실을 지었다", "2079-01-01..2089-12-31 period ageBand soft"),
        ("차 30대 때 온실을 지었다", "2079-01-01..2089-12-31 period ageBand soft"),
        ("버스 30대 후반에 탔다", "2086-01-01..2089-12-31 period ageBand soft"),
        ("차 30대쯤 샀다", "2079-01-01..2089-12-31 period ageBand soft"),
        ("차 30대까지 탔다", "2079-01-01..2089-12-31 period ageBand soft"),
        ("30대에 차 20대를 고쳤다", "2079-01-01..2089-12-31 period ageBand soft"),
        ("차 20대를 30대에 고쳤다", "2079-01-01..2089-12-31 period ageBand soft"),
        ("30대에 온실을 지었다", "2079-01-01..2089-12-31 period ageBand soft"),
        ("30대 때 온실을 지었다", "2079-01-01..2089-12-31 period ageBand soft"),
        ("30대였을 때 온실을 지었다", "2079-01-01..2089-12-31 period ageBand soft"),
        ("30대 무렵 온실을 지었다", "2079-01-01..2089-12-31 period ageBand soft"),
        ("30대에 수레 30대를 고쳤다", "2079-01-01..2089-12-31 period ageBand soft"),
        ("30대 안에 온실을 짓는다", "2079-01-01..2089-12-31 period ageBand soft"),
        ("30대", "2079-01-01..2089-12-31 period ageBand soft"),
        ("30대.", "2079-01-01..2089-12-31 period ageBand soft"),
        ("30대요", "2079-01-01..2089-12-31 period ageBand soft"),
        ("30대야!", "2079-01-01..2089-12-31 period ageBand soft"),
        ("30대예요.", "2079-01-01..2089-12-31 period ageBand soft"),
        ("30대였어요", "2079-01-01..2089-12-31 period ageBand soft"),
        ("30대입니다", "2079-01-01..2089-12-31 period ageBand soft"),
        ("30대 때요", "2079-01-01..2089-12-31 period ageBand soft"),
        ("30 대", "2079-01-01..2089-12-31 period ageBand soft"),
        ("30대 후반에 온실을 지었다", "2086-01-01..2089-12-31 period ageBand soft"),
        ("30대 초반이요", "2079-01-01..2083-12-31 period ageBand soft"),
        ("차 30대를 고쳤다", "ask:noExpression"),
        ("자동차30대를 고쳤다", "ask:noExpression"),
        ("버스 30대를 고쳤다", "ask:noExpression"),
        ("트럭 30대를 고쳤다", "ask:noExpression"),
        ("택시 30대를 고쳤다", "ask:noExpression"),
        ("자전거 30대를 고쳤다", "ask:noExpression"),
        ("오토바이 30대를 고쳤다", "ask:noExpression"),
        ("컴퓨터 30대를 고쳤다", "ask:noExpression"),
        ("노트북 30대를 고쳤다", "ask:noExpression"),
        ("카메라 30대를 고쳤다", "ask:noExpression"),
        ("에어컨 30대를 고쳤다", "ask:noExpression"),
        ("냉장고 30대를 고쳤다", "ask:noExpression"),
        ("세탁기 30대를 고쳤다", "ask:noExpression"),
        ("텔레비전 30대를 고쳤다", "ask:noExpression"),
        ("TV 30대를 고쳤다", "ask:noExpression"),
        ("휴대폰 30대를 고쳤다", "ask:noExpression"),
        ("핸드폰 30대를 고쳤다", "ask:noExpression"),
        ("전화기 30대를 고쳤다", "ask:noExpression"),
        ("비행기 30대를 고쳤다", "ask:noExpression"),
        ("드론 30대를 고쳤다", "ask:noExpression"),
        ("로봇 30대를 고쳤다", "ask:noExpression"),
        ("기계 30대를 고쳤다", "ask:noExpression"),
        ("차 30대", "ask:noExpression"),
        ("차 30대요", "ask:noExpression"),
        ("차 30대에요", "ask:noExpression"),
        ("버스 10대가 지나갔다", "ask:noExpression"),
        ("차30대를 고쳤다", "ask:noExpression"),
        ("차 20대~30대를 고쳤다", "ask:noExpression"),
        ("차 20대나 30대를 고쳤다", "ask:noExpression"),
        ("차 30대였다", "ask:noExpression"),
        ("차 30대 때문에 막혔다", "ask:noExpression"),
        ("19~20세기 책을 읽었다", "ask:noExpression"),
        ("1~2세대 책을 읽었다", "ask:noExpression"),
        ("아마 20대였나 30대였나 온실을 지었다", "2069-01-01..2089-12-31 period ageBand soft"),
        ("20대나 30대였나 온실을 지었다", "2069-01-01..2089-12-31 period ageBand soft"),
        ("20대 또는 30대인지 온실을 지었다", "2069-01-01..2089-12-31 period ageBand soft"),
        ("20대~30대에 온실을 지었다", "2069-01-01..2089-12-31 period ageBand soft"),
        ("20대 아니면 30대에 온실을 지었다", "2069-01-01..2089-12-31 period ageBand soft"),
        ("차 20대나 30대에 샀다", "2069-01-01..2089-12-31 period ageBand soft"),
        ("차 20대였나 30대에 샀다", "2069-01-01..2089-12-31 period ageBand soft"),
        ("20대 아니면 40대 말에 온실을 지었다", "ask:conflict"),
        ("20대, 40대 때 온실을 지었다", "ask:conflict"),
        ("20대 초반 그리고 30대 후반 섬에서 지냈다", "ask:conflict"),
        ("대학교 때 40대 그림을 그렸다", "2069-03-01..2076-02-29 period schoolStage soft"),
        ("20대 40대쯤 온실을 지었다", "2069-01-01..2079-12-31 period ageBand soft"),
        ("20대 그리고 온실을 30대에 지었다", "2069-01-01..2079-12-31 period ageBand soft"),
        ("20대 30대 40대에 온실을 지었다", "2069-01-01..2079-12-31 period ageBand soft"),
        ("작년에 20대 이야기를 적었다", "2089-01-01..2089-12-31 year relative none"),
        ("20대를 작년에 적었다", "2089-01-01..2089-12-31 year relative none"),
        ("20대, 작년에 온실을 지었다", "2089-01-01..2089-12-31 year relative none"),
    ])
    func ageBandIsDefault(_ s: String, _ expect: String) { #expect(said(s, "born", now: later) == expect, "\(s)") }

    /// 「N년 · N일 전」의 「전」 뒤에 낱말이 이으면 때가 아니다(「40년 전통」 · 「3일 전시」) — 토씨 · 빈칸 · 쉼표 · 끝이면 때다.
    @Test(arguments: [
        ("40년 전통 찻집에 들렀다", "ask:noExpression"),
        ("6년전갔다", "2034-01-01..2034-12-31 year relative none"),
        ("6년 전여름에 갔다", "2034-01-01..2034-12-31 circa relative soft"),
        ("그저께 40년 전통 찻집에 들렀다", "2040-10-08..2040-10-08 exact relative none"),
        ("6년 전부 맡겼다", "ask:noExpression"),
        ("3일 전시를 열었다", "ask:noExpression"),
        ("이틀 전화가 끊겼다", "ask:noExpression"),
        ("40년 전 통나무를 옮겼다", "2000-01-01..2000-12-31 year relative none"),
        ("6년 전, 통나무를 옮겼다", "2034-01-01..2034-12-31 year relative none"),
        ("6년 전부터 가꿨다", "2034-01-01..2034-12-31 year relative none"),
        ("6년 전입니다", "2034-01-01..2034-12-31 year relative none"),
        ("6년 전이에요", "2034-01-01..2034-12-31 year relative none"),
        ("6년 전만 해도 몰랐다", "2034-01-01..2034-12-31 year relative none"),
        ("5월 3일 전시를 열었다", "2040-05-03..2040-05-03 exact absolute none"),
        ("2033년 전쟁이 끝났다", "2033-01-01..2033-12-31 year absolute none"),
    ])
    func agoNeedsBoundary(_ s: String, _ expect: String) { #expect(said(s) == expect, "\(s)") }

    /// 낫표 · 따옴표 안과 「X(이)라는 · (이)란 + 이름씨」의 때 낱말은 이름이다(따옴표 없는 「(이)라고」는 때) — 글 전체가 따옴표면 벗기고 읽는다.
    @Test(arguments: [
        ("『그저께』라는 연극을 봤다", "ask:noExpression"),
        ("지난달에 「모레」라는 노래를 불렀다", "2040-09-01..2040-09-30 month relative none"),
        ("삼촌이 \"글피 들른다\"라고 했다", "ask:noExpression"),
        ("《매주》를 작년에 읽었다", "2039-01-01..2039-12-31 year relative none"),
        ("그저께 ‘작년’을 불렀다", "2040-10-08..2040-10-08 exact relative none"),
        ("모레라는 배를 탔다", "ask:noExpression"),
        ("모레란 배를 탔다", "ask:noExpression"),
        ("6년 전이라고 들었다", "2034-01-01..2034-12-31 year relative none"),
        ("“그저께 연못을 팠다.”", "2040-10-08..2040-10-08 exact relative none"),
        ("\"그저께 연못을 팠다\"", "2040-10-08..2040-10-08 exact relative none"),
        ("그저께 모레라는 노래를 불렀다", "2040-10-08..2040-10-08 exact relative none"),
        ("모레라고요", "2040-10-12..2040-10-12 exact relative none"),
        ("모임이 모레라고 들었다", "2040-10-12..2040-10-12 exact relative none"),
        ("모레라고 했다", "2040-10-12..2040-10-12 exact relative none"),
        ("만난 게 2033년이라고 하더라", "2033-01-01..2033-12-31 year absolute none"),
        ("\"모레\"라고 했다", "ask:noExpression"),
        ("모레라는 연락을 받았다", "2040-10-12..2040-10-12 exact relative none"),
        ("모레란, 멀다", "2040-10-12..2040-10-12 exact relative none"),
        ("잔치는 다음 주라고 했다", "2040-10-15..2040-10-21 month relative none"),
        ("모임이 모레라는 소식을 들었다", "2040-10-12..2040-10-12 exact relative none"),
        ("2033년이라는 해에 심었다", "2033-01-01..2033-12-31 year absolute none"),
        ("작년이라는 게 멀다", "2039-01-01..2039-12-31 year relative none"),
        ("삼촌이 모레라는 배를 탔다", "ask:noExpression"),
        ("작년 여름이라는 노래를 불렀다", "ask:noExpression"),
        ("'87년에 우물을 팠다", "1987-01-01..1987-12-31 year absolute none"),
        ("모임이 모레라는데 바쁘다", "2040-10-12..2040-10-12 exact relative none"),
    ])
    func namesAndQuotes(_ s: String, _ expect: String) { #expect(said(s) == expect, "\(s)") }

    /// 이름 · 인용은 손 넷이 같이 가린다.
    @Test func quotesForEveryHand() {
        let now = day("2040-10-10")
        #expect(SpokenReading.day("『그저께』라는 연극을 봤다", now: now, zone: zone) == nil)
        #expect(SpokenReading.day("지난달에 「모레」라는 노래를 불렀다", now: now, zone: zone)?.text == "2040-09-01")
        #expect(SpokenReading.end("「3월부터 5월까지」라는 노래를 불렀다", start: nil, now: now, zone: zone) == nil)
        #expect(!SpokenReading.hasSpanSignal("『3월부터 5월까지』를 읽었다"))
        #expect(SpokenReading.hasSpanSignal("\"3월부터 5월까지 쉬었다\""))
    }
}
