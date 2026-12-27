import Foundation
import Testing
@testable import SpokenTime

// 셀 자리가 아직 없는 거리 · 걸음 뒤의 작은 때 · 「다음 해」 — 기대 글의 꼴은 `Said` 와 같다.

extension SaidBaseTests {
    /// 아직 일어나지 않은 일의 「…면」에 걸린 거리는 그 일에서 센다 — 날을 모르므로 묻는다. 형편 · 지금의 일을 말한 「…면」이면 지금에서 센다.
    @Test(arguments: [
        Said("합격하면 3일 뒤에 등록한다", "ask:noExpression", direction: .future),
        Said("합격하면, 딱 3일 뒤에 등록한다", "ask:noExpression", direction: .future),
        Said("수리를 마치면 사흘 뒤에 돌려준다", "ask:noExpression", direction: .future),
        Said("눈이 오면 3일 뒤에 가자", "ask:noExpression", direction: .future),
        Said("봄이 되면 두 달 뒤에 심자", "ask:noExpression", direction: .future),
        Said("괜찮으면 3일 뒤에 만나자", "2040-10-13..2040-10-13 exact relative none", direction: .future),
        Said("시간 되면 3일 뒤에 보자", "2040-10-13..2040-10-13 exact relative none", direction: .future),
        Said("이왕이면 사흘 뒤에 하자", "2040-10-13..2040-10-13 exact relative none", direction: .future),
        Said("지금 주문하면 3일 뒤에 온다", "2040-10-13..2040-10-13 exact relative none", direction: .future),
        Said("이대로 가면 두 달 뒤에 끝난다", "2040-12-01..2040-12-31 month relative none", direction: .future),
        Said("비 안 오면 3일 뒤에 가자", "2040-10-13..2040-10-13 exact relative none", direction: .future),
        Said("냉면 3일 뒤에 먹자", "2040-10-13..2040-10-13 exact relative none", direction: .future),
        Said("시험을 보면 3일 뒤에 결과가 나온다", "ask:noExpression", direction: .future),
        Said("돈이 모이면 두 달 뒤에 이사할게", "ask:noExpression", direction: .future),
        Said("마음이 안정되면 두 달 뒤에 이사할게", "ask:noExpression", direction: .future),
        Said("다치면 이틀 뒤에 갈게", "ask:noExpression", direction: .future),
        Said("합격 못 하면 사흘 뒤에 다시 접수한다", "2040-10-13..2040-10-13 exact relative none", direction: .future),
        Said("주말이면 이틀 뒤에 갈게", "2040-10-12..2040-10-12 exact relative none", direction: .future),
        Said("안되면 이틀 뒤에 갈게", "2040-10-12..2040-10-12 exact relative none", direction: .future),
    ])
    func distancesAfterACondition(_ x: Said) { x.check() }

    /// 한 걸음 간 해 · 달에 작은 때가 붙으면(「이듬해 5월에」) 다음 거리는 그 작은 때에서 센다.
    @Test(arguments: [
        Said("2033년에 이사했고 이듬해 5월에 결혼했고 한 달 뒤에 취직했다", "2034-06-01..2034-06-30 circa relative soft"),
        Said("2033년에 섬에 갔고 그해 5월에 결혼하고 한 달 뒤에 배를 샀다", "2033-06-01..2033-06-30 circa relative soft"),
        Said("2033년 3월에 이사했고 다음 달 5일에 결혼했고 사흘 뒤에 취직했다", "2033-04-08..2033-04-08 exact relative soft"),
        Said("2033년 3월에 이사했고 그달 20일에 결혼했고 사흘 뒤에 취직했다", "2033-03-23..2033-03-23 exact relative soft"),
        Said("2033년에 이사했고 그해 5월 3일에 결혼했고 사흘 뒤에 취직했다", "2033-05-06..2033-05-06 exact relative soft"),
        Said("2033년 3월에 이사했고 같은 해 가을에 결혼했고 한 달 뒤에 취직했다", "2033-10-01..2033-12-31 circa relative soft"),
    ])
    func smallTimesAfterAStep(_ x: Said) { x.check() }

    /// 앞일의 「다음 해」는 내년이다 — 앞에 때나 사건이 있으면 거기서 한 걸음이다.
    @Test(arguments: [
        Said("다음 해에 이사할 거야", "2041-01-01..2041-12-31 year relative none", direction: .future),
        Said("다음 해 5월에 이사할 거야", "2041-05-01..2041-05-31 month relative none", direction: .future),
        Said("다음 해 5월 3일에 이사할 거야", "2041-05-03..2041-05-03 exact relative none", direction: .future),
        Said("다음다음 해에 이사할 거야", "2042-01-01..2042-12-31 year relative none", direction: .future),
        Said("작년에 심었고 다음 해에 거둘 거다", "2040-01-01..2040-12-31 circa relative soft", direction: .future),
        Said("이사한 다음 해에 집들이를 할 거야", "ask:needsAnchor:move", direction: .future),
        Said("이사한 다음 해에 집들이를 했다", "ask:needsAnchor:move"),
        Said("2033년에 심은 나무가 다음 해 가을에 열매를 맺었다", "2034-09-01..2034-11-30 circa relative soft"),
        Said("결혼하고 다음 해에 이사할 거야", "ask:needsAnchor:wedding", direction: .future),
        Said("땅을 사고 다음 해에 집을 지을 거야", "ask:noExpression", direction: .future),
    ])
    func theNextYear(_ x: Said) { x.check() }

    /// 「사흘째 · 이틀째」는 첫날을 넣어 센 날이고, 「두 달째」는 그만큼 뒤의 달이다 — 결혼한 날은 기록이 준다.
    @Test(arguments: [
        ("결혼하고 사흘째에 사고가 났다", "2081-10-12..2081-10-12 exact lifeEvent none"),
        ("결혼한 지 사흘째에 사고가 났다", "2081-10-12..2081-10-12 exact lifeEvent none"),
        ("결혼 이틀째에 비가 왔다", "2081-10-11..2081-10-11 exact lifeEvent none"),
        ("결혼하고 두 달째에 이사했다", "2081-12-01..2081-12-31 month lifeEvent none"),
    ])
    func daysCountedFromTheFirst(_ sentence: String, _ expect: String) {
        #expect(said(sentence, "full", now: later) == expect, "\(sentence)")
    }
}
