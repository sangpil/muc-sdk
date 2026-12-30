import Testing
@testable import SpokenTime

// 「N 먼저 · 앞서 · 일찍」 · 뺀 때에서 가는 걸음 · 날을 말하지 않은 일에서 센 거리 — 기대 글의 꼴은 `Said` 와 같다.

extension SaidBaseTests {
    /// 「N 먼저」는 견줄 때가 앞에 섰을 때만 거리다 — 이름씨의 날(「마감이 28일이었는데」)이거나 끝난 일 뒤에 다른 사람 · 일이 새로 섰다.
    @Test(arguments: [
        Said("마감이 9월 28일이었는데 이틀 먼저 그릇을 냈다", "2040-09-26..2040-09-26 exact relative soft"),
        Said("마감이 9월 28일까지라 이틀 먼저 그릇을 냈다", "2040-09-26..2040-09-26 exact relative soft"),
        Said("지난 목요일이 마감이었는데 하루 일찍 냈다", "2040-10-03..2040-10-03 exact relative soft"),
        Said("3월에 배를 샀는데 형은 두 달 먼저 샀다", "2040-01-01..2040-01-31 circa relative soft"),
        Said("작년에 섬에 들어갔다. 동생이 1년 먼저 들어갔다", "2038-01-01..2038-12-31 circa relative soft"),
        Said("어제 잔치가 있었는데 동생은 이틀 앞서 떠났다", "2040-10-07..2040-10-07 exact relative soft"),
        Said("어제 배를 띄웠는데 동생도 이틀 먼저 띄웠다", "2040-10-07..2040-10-07 exact relative soft"),
        Said("11월 14일이 잔치인데 이틀 먼저 갈 거다", "2040-11-12..2040-11-12 exact relative soft", direction: .future),
        // 해를 밝힌 때는 말한 그대로다
        Said("2085년 3월 5일이 마감이었는데 사흘 먼저 냈다", "2085-03-02..2085-03-02 exact relative soft"),
        // 앞에서 말한 그 일에 견줬거나, 앞 거리를 고쳐 말했다
        Said("마감이 9월 28일이었는데 마감보다 이틀 먼저 그릇을 냈다", "2040-09-26..2040-09-26 exact relative soft"),
        Said("마감이 9월 28일이었는데 이틀 먼저 말고 사흘 먼저 그릇을 냈다", "2040-09-25..2040-09-25 exact relative soft"),
        Said("마감이 9월 28일이었는데 이틀 먼저가 아니라 사흘 먼저 그릇을 냈다", "2040-09-25..2040-09-25 exact relative soft"),
    ])
    func earlierThanTheSaidDay(_ x: Said) { x.check() }

    /// 하루로 말한 때는 「은」이 붙거나 토씨 없이 이어 서도 잡아 둔 날의 이름씨의 날이다 — 달은 아니다(「3월은 방학이라서」는 그 일이 있던 때다).
    @Test(arguments: [
        Said("지난 목요일은 마감이었는데 사흘 먼저 그릇을 냈다", "2040-10-01..2040-10-01 exact relative soft"),
        Said("9월 28일은 마감이었는데 이틀 먼저 그릇을 냈다", "2040-09-26..2040-09-26 exact relative soft"),
        Said("9월 28일 마감이었는데 이틀 먼저 그릇을 냈다", "2040-09-26..2040-09-26 exact relative soft"),
        Said("9월 28일까지가 마감이었는데 이틀 먼저 그릇을 냈다", "2040-09-26..2040-09-26 exact relative soft"),
        Said("마감이 9월 28일 까지였는데 이틀 먼저 그릇을 냈다", "2040-09-26..2040-09-26 exact relative soft"),
        Said("11월 14일은 잔치인데 이틀 먼저 갈 거다", "2040-11-12..2040-11-12 exact relative soft", direction: .future),
        Said("11월 14일 잔치인데 이틀 먼저 갈 거다", "2040-11-12..2040-11-12 exact relative soft", direction: .future),
        Said("3월은 방학이라서 이틀 먼저 섬에 들어갔다", "2040-03-01..2040-03-31 month absolute none"),
        Said("3월 방학이라서 이틀 먼저 섬에 들어갔다", "2040-03-01..2040-03-31 month absolute none"),
    ])
    func earlierThanADayOfANoun(_ x: Said) { x.check() }

    /// 끝 글자가 풀이말의 말끝과 같은 이름(「수아는 · 지아도」)도 새 임자다 — 이은 말(「그래도 · 아무래도」)은 아니다.
    @Test(arguments: [
        Said("3월에 배를 띄웠는데 수아는 두 달 먼저 띄웠다", "2040-01-01..2040-01-31 circa relative soft"),
        Said("3월에 배를 띄웠는데 지아도 두 달 먼저 띄웠다", "2040-01-01..2040-01-31 circa relative soft"),
        Said("3월에 배를 띄웠는데 형이 나보다 두 달 먼저 띄웠다", "2040-01-01..2040-01-31 circa relative soft"),
        Said("3월에 배를 띄웠는데 그래도 두 달 먼저 띄웠다", "2040-03-01..2040-03-31 month absolute none"),
        Said("3월에 배를 띄웠는데 아무래도 두 달 먼저 띄웠다", "2040-03-01..2040-03-31 month absolute none"),
    ])
    func earlierThanAnotherDoer(_ x: Said) { x.check() }

    /// 같은 마디의 때와 다른 것에 견준 말(「예정보다 이틀 먼저」)은 말한 때 그대로다.
    @Test(arguments: [
        Said("어제 이틀 먼저 섬에 닿았다", "2040-10-09..2040-10-09 exact relative none"),
        Said("작년에 1년 일찍 입학했다", "2039-01-01..2039-12-31 year relative none"),
        Said("어제 예정보다 이틀 먼저 왔다", "2040-10-09..2040-10-09 exact relative none"),
        Said("작년 가을에 배를 탔는데 예정일보다 2주 먼저 닿았다", "2039-09-01..2039-11-30 circa relative+season soft"),
        Said("마감이 9월 28일이었는데 한 시간 먼저 냈다", "2040-09-28..2040-09-28 exact absolute none"),
        Said("3월에 배를 띄웠는데 예정보다는 두 달 먼저 띄웠다", "2040-03-01..2040-03-31 month absolute none"),
        Said("3월에 떡집을 열었는데 계획보다도 두 달 먼저 열었다", "2040-03-01..2040-03-31 month absolute none"),
        Said("어제는 배를 띄웠는데, 계획보다 동생이 이틀 먼저 떠났다", "2040-10-09..2040-10-09 exact relative none"),
        Said("어제 배를 띄웠는데 동생이 계획보다 이틀 먼저 떠났다", "2040-10-09..2040-10-09 exact relative none"),
        Said("3월에 졸업했는데 한 달 먼저 졸업했다", "2040-03-01..2040-03-31 month absolute none"),
        // 「일찍」은 예정에 견준 말이고, 풀이말이 이름씨여도 때가 그 임자가 아니면 그 날의 이름이 아니다
        Said("3월에 아이를 낳았는데 아이가 2주 일찍 나왔다", "2040-03-01..2040-03-31 month absolute none"),
        Said("3월에는 방학이라서 이틀 먼저 섬에 들어갔다", "2040-03-01..2040-03-31 month absolute none"),
    ])
    func earlierThanSomethingElse(_ x: Said) { x.check() }

    /// 며칠인지 모르거나 · 견줄 때를 말하지 않았거나 · 한 사람의 다른 두 일이거나 · 지난 일인데 센 날이 아직 오지 않았거나 · 앞일인데 센 날이 지났으면 묻는다.
    @Test(arguments: [
        Said("마감이 어제였는데 며칠 먼저 냈다", "ask:noExpression"),
        Said("이사했는데 형은 두 달 먼저 했다", "ask:noExpression"),
        Said("10월 12일이 잔치인데 하루 먼저 그릇을 샀다", "ask:noExpression"),
        Said("지난달에 이사했는데 두 달 먼저 계약했다", "ask:noExpression"),
        Said("3월에 졸업했는데 한 달 먼저 취직했다", "ask:noExpression"),
        Said("내일이 잔치인데 사흘 먼저 갈 거다", "ask:noExpression", direction: .future),
        Said("10월 11일이 잔치인데 사흘 먼저 갈 거다", "ask:noExpression", direction: .future),
        Said("10월 13일이 잔치인데 사흘 먼저 갈 거다", "2040-10-10..2040-10-10 exact relative soft", direction: .future),
    ])
    func earlierThanAnUnknownDay(_ x: Said) { x.check() }

    /// 뺀 때를 가리키는 걸음은 그 때에서 간다.
    @Test func aStepFromAnExceptedDay() {
        Said("11월 14일 말고 그다음 날에 만나자", "2040-11-15..2040-11-15 exact relative soft", direction: .future).check()
    }

    /// 앞일의 「방학하고 · 개강 N 뒤에」는 그 일에서 센다 — 날을 말하지 않았으면 묻는다. 「친구하고 · 학생회하고」의 하고는 토씨고, 「지금 …하고」와 그 일을 할 날을 말한 것(「계약 이틀 뒤에 할」)은 지금에서 센다.
    @Test(arguments: [
        Said("방학하고 일주일 뒤에 섬에 갈 거다", "ask:noExpression", direction: .future),
        Said("계약하고 사흘 뒤에 배를 띄울 거다", "ask:noExpression", direction: .future),
        Said("시험 치고 이틀 뒤에 섬에 갈 거다", "ask:noExpression", direction: .future),
        Said("그릇 주문 이틀 뒤에 올 거다", "ask:noExpression", direction: .future),
        Said("그릇 주문 이틀 뒤에 할 거다", "2040-10-12..2040-10-12 exact relative none", direction: .future),
        Said("그릇 주문 이틀 뒤에 넣을 거다", "2040-10-12..2040-10-12 exact relative none", direction: .future),
        Said("개강하고 일주일 뒤에 섬에 갈 거다", "ask:noExpression", direction: .future),
        Said("개강 일주일 뒤에 섬에 갈 거다", "ask:noExpression", direction: .future),
        Said("종강 이틀 뒤에 떠날 거다", "ask:noExpression", direction: .future),
        Said("개강 이틀 뒤야", "2040-10-12..2040-10-12 exact relative none", direction: .future),
        Said("방학 이틀 뒤에 시작해", "2040-10-12..2040-10-12 exact relative none", direction: .future),
        Said("접수 이틀 뒤에 마감이다", "2040-10-12..2040-10-12 exact relative none", direction: .future),
        Said("계약 이틀 뒤에 할 거다", "2040-10-12..2040-10-12 exact relative none", direction: .future),
        Said("11월 14일에 방학하고 일주일 뒤에 섬에 갈 거다", "2040-11-19..2040-11-25 circa relative soft", direction: .future),
        Said("지금 회의하고 이틀 뒤에 그릇을 보낼게", "2040-10-12..2040-10-12 exact relative none", direction: .future),
        Said("친구하고 이틀 뒤에 만날 거다", "2040-10-12..2040-10-12 exact relative none", direction: .future),
        Said("학생회하고 이틀 뒤에 만날 거다", "2040-10-12..2040-10-12 exact relative none", direction: .future),
        Said("교회하고 이틀 뒤에 만날 거다", "2040-10-12..2040-10-12 exact relative none", direction: .future),
        Said("송별회하고 이틀 뒤에 떠날 거다", "ask:noExpression", direction: .future),
        Said("떡을 먹고 사흘 뒤에 갈 거다", "2040-10-13..2040-10-13 exact relative none", direction: .future),
        Said("오늘은 쉬고 사흘 뒤에 갈 거다", "2040-10-13..2040-10-13 exact relative none", direction: .future),
    ])
    func distancesAfterAnUndatedDeed(_ x: Said) { x.check() }
}
