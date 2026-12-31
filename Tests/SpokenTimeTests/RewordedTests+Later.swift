import Testing
@testable import SpokenTime

// 앞일의 「N 있다가 · 있으면」 · 「내일 없이」 · 띄어 받아쓴 날짜 · 두 자리 해의 날.

extension RewordedTests {
    /// 앞일의 「N 있다가 · 있으면」은 「N 뒤」다 — 어디에 머문 길이거나 가진 날수(「휴가가 사흘 있으면」)거나 지난 일이면 묻는다.
    @Test(arguments: [
        Said("15일있다가 방을 뺀다", "2040-10-25..2040-10-25 exact relative none", direction: .future),
        Said("20일 있으면 잔치다", "2040-10-30..2040-10-30 exact relative none", direction: .future),
        Said("일주일있다가 보자", "2040-10-17..2040-10-17 exact relative none", direction: .future),
        Said("사흘 이따가 보자", "2040-10-13..2040-10-13 exact relative none", direction: .future),
        Said("한 달만 있으면 잔치다", "2040-11-01..2040-11-30 month relative none", direction: .future),
        Said("2년 있으면 섬을 떠난다", "2042-01-01..2042-12-31 year relative none", direction: .future),
        Said("섬에 사흘 있다가 올 거다", "ask:noExpression", direction: .future),
        Said("섬에서 사흘 있다가 올 거다", "ask:noExpression", direction: .future),
        Said("거기 사흘 있다가 올 거다", "ask:noExpression", direction: .future),
        Said("섬에서는 사흘 있다가 올 거다", "ask:noExpression", direction: .future),
        Said("섬에도 사흘 있다가 올 거다", "ask:noExpression", direction: .future),
        Said("거기서는 사흘 있다가 올 거다", "ask:noExpression", direction: .future),
        Said("이번에는 사흘 있다가 갈 거다", "2040-10-13..2040-10-13 exact relative none", direction: .future),
        Said("형한테는 사흘 있다가 말할 거다", "2040-10-13..2040-10-13 exact relative none", direction: .future),
        Said("사흘 있다 창고 치울 거다", "2040-10-13..2040-10-13 exact relative none", direction: .future),
        Said("사흘 있다고 했다", "ask:noExpression", direction: .future),
        // 뒤가 바람 · 짐작이어도 말한 이름씨의 날이다 — 가진 날수를 바란 말은 아니다
        Said("사흘 있으면 방학이라 좋겠다", "2040-10-13..2040-10-13 exact relative none", direction: .future),
        Said("이틀 있으면 잔치인데 뭘 먹을까", "2040-10-12..2040-10-12 exact relative none", direction: .future),
        Said("사흘만 있으면 다 할 텐데", "ask:noExpression", direction: .future),
        Said("사흘 있으면 좋겠다", "ask:noExpression", direction: .future),
        Said("하루 있으면 안 되는 자리다", "ask:noExpression", direction: .future),
        Said("휴가가 사흘 있으면 섬에 갈 텐데", "ask:noExpression", direction: .future),
        Said("방학이 한 달 있다 하니 섬에 가자", "ask:noExpression", direction: .future),
        Said("사흘 있다가 왔다", "ask:noExpression"),
    ])
    func afterAWhile(_ x: Said) { x.check() }

    /// 「새해 첫날」은 뒤에 이름씨가 서도 날이다 · 「내일 없이 · 내일 없는 사람처럼」의 내일은 때가 아니다.
    @Test(arguments: [
        Said("새해 첫날 해돋이를 볼 거다", "2041-01-01..2041-01-01 exact absolute none", direction: .future),
        Said("새해 첫날에 섬에 갈 거다", "2041-01-01..2041-01-01 exact absolute none", direction: .future),
        Said("새해 첫날처럼 쉴 거다", "ask:noExpression", direction: .future),
        Said("내일 없는 사람처럼 놀 거다", "ask:noExpression", direction: .future),
        Said("내일 없이 놀 거다", "ask:noExpression", direction: .future),
        Said("내일 없는 듯 놀 거다", "ask:noExpression", direction: .future),
        Said("수업 내일 없을 듯", "2040-10-11..2040-10-11 exact relative none", direction: .future),
        Said("내일 수업 없는 형을 만날 거다", "2040-10-11..2040-10-11 exact relative none", direction: .future),
        Said("어제 내일 없는 사람처럼 놀았다", "2040-10-09..2040-10-09 exact relative none"),
        // 내일 없는 것을 말했으면(「모임이 내일 없을」) 때다 — 사람이거나 앞의 일이면 아니다
        Said("모임이 내일 없을 것처럼 말할 거다", "2040-10-11..2040-10-11 exact relative none", direction: .future),
        Said("모임은 내일 없는 것처럼 말할 거다", "2040-10-11..2040-10-11 exact relative none", direction: .future),
        Said("우리는 내일 없는 것처럼 놀았다", "ask:noExpression"),
        Said("섬에 가서는 내일 없는 것처럼 놀았다", "ask:noExpression"),
        Said("다들 내일 없는 듯이 놀았다", "ask:noExpression"),
        Said("동무랑 내일은 없는 듯 한바탕 놀았다", "ask:noExpression"),
    ])
    func wordsThatOnlyLookLikeADay(_ x: Said) { x.check() }

    /// 띄어 받아쓴 날짜는 붙여 적은 것과 같다 — 한 글자 날은 달도 띄어 적었을 때만이다(「구월 이 일에 매달렸다」는 일이다).
    @Test(arguments: [
        Said("이천삼십칠 년 칠 월 삼십 일에 문을 열었다", "2037-07-30..2037-07-30 exact absolute none"),
        Said("이천팔십 년 칠 월 삼십 일에 문을 연다", "2080-07-30..2080-07-30 exact absolute none", direction: .future),
        Said("이천삼십칠 년 시 월 십오 일부터 살았다", "2037-10-15..2037-10-15 exact absolute none"),
        Said("이천삼십칠 년 유 월에 문을 열었다", "2037-06-01..2037-06-30 month absolute none"),
        Said("구 월 이 일에 문을 열었다", "2040-09-02..2040-09-02 exact absolute none"),
        Said("십일 월 삼 일부터 구 일까지 쉰다", "2040-11-03..2040-11-09 month absolute none", direction: .future),
        Said("구월 이 일에 매달렸다", "ask:noExpression"),
        Said("칠 월급을 받았다", "ask:noExpression"),
        Said("이 월급으로 배를 샀다", "ask:noExpression"),
        Said("밀린 일 월말까지 끝낼 거다", "2040-10-21..2040-10-31 circa relative soft", direction: .future),
    ])
    func datesWrittenWithSpaces(_ x: Said) { x.check() }

    /// 받아쓴 두 자리 해와 달(「구십 년 오 월 · 90 년 5 월」)은 그 해의 달이다 — 한 자리 해는 모르고, 사귄 햇수(「십 년 사귀고」)는 해가 아니다. 햇수를 세는 이름씨 뒤(「결혼 십오 년」)면 60 아래는 햇수일 수 있어 묻는다.
    @Test(arguments: [
        Said("구십 년 오 월에 태어났다", "1990-05-01..1990-05-31 month absolute none"),
        Said("구십년 오월에 태어났다", "1990-05-01..1990-05-31 month absolute none"),
        Said("팔십팔 년 구 월 십 일에 배를 샀다", "1988-09-10..1988-09-10 exact absolute none"),
        Said("90 년 5 월에 배를 샀다", "1990-05-01..1990-05-31 month absolute none"),
        Said("영이 년 유 월에 만났다", "2002-06-01..2002-06-30 month absolute none"),
        Said("이십 년 삼 월에 배를 샀다", "2020-03-01..2020-03-31 month absolute none"),
        Said("팔 년 삼 월에 배를 샀다", "ask:noExpression"),
        Said("이천 칠 년 오 월에 배를 샀다", "2007-05-01..2007-05-31 month absolute none"),
        Said("십 년 사귀고 오 월에 결혼했다", "2040-05-01..2040-05-31 month absolute none"),
        Said("결혼 구십 년 오 월에 했다", "1990-05-01..1990-05-31 month absolute none"),
        Said("결혼 십오 년 오 월에 섬에 갔다", "ask:noExpression"),
    ])
    func twoDigitYearsWrittenWithSpaces(_ x: Said) { x.check() }

    /// 두 자리 해의 날 낱말(「98년의 오늘」) — 햇수를 세는 이름씨(「운전 20년 오늘」) 뒤면 지금의 그 날이고, 해인지 햇수인지 모를 이름씨 뒤면 묻는다.
    @Test(arguments: [
        Said("98년의 오늘 배를 탔다", "1998-10-10..1998-10-10 exact relative none"),
        Said("98년 그제 배를 탔다", "1998-10-08..1998-10-08 exact relative none"),
        Said("98년 오늘은 배를 탔다", "1998-10-10..1998-10-10 exact relative none"),
        Said("98년 오늘에는 배를 탔다", "1998-10-10..1998-10-10 exact relative none"),
        Said("98년 오늘에서야 배를 탔다", "1998-10-10..1998-10-10 exact relative none"),
        Said("50년 내일 배를 탄다", "2050-10-11..2050-10-11 exact relative none", direction: .future),
        Said("결혼 20년 오늘 잔치했다", "2040-10-10..2040-10-10 exact relative none"),
        Said("운전 20년 오늘 새 차를 샀다", "2040-10-10..2040-10-10 exact relative none"),
        Said("사진 19년 오늘 찍었네", "ask:noExpression"),
        Said("3년 전내일 배를 탔다", "2037-10-11..2037-10-11 exact relative none"),
        Said("기록상 25년 오늘 이 배를 처음 띄웠다", "2025-10-10..2025-10-10 exact relative none"),
        Said("서류상 25년 오늘 이 배를 처음 띄웠다", "2025-10-10..2025-10-10 exact relative none"),
        Said("마침 25년 오늘 이 배를 처음 띄웠다", "2025-10-10..2025-10-10 exact relative none"),
        Said("섬에 산 지 마침 25년 오늘 잔치를 열었다", "2040-10-10..2040-10-10 exact relative none"),
    ])
    func dayWordsAfterATwoDigitYear(_ x: Said) { x.check() }
}
