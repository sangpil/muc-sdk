import Testing
@testable import SpokenTime

// 뺀 때(「14일 말고 21일에」) · 꾸밈말일지 모르는 말 뒤의 때 · 꾸민 이름씨로 끝난 글.

extension SaidRolesTests {
    /// 뺀 때는 이 글의 때가 아니지만 뒤에 달 없이 말한 날이 그 달을 잇는다 — 뺀 날보다 이르거나 달을 통째로 뺐으면 어느 달인지, 「다른 날」이라고만 했으면 어느 날인지 몰라 묻는다.
    @Test(arguments: [
        Said("11월 14일 말고 21일에 만나자", "2040-11-21..2040-11-21 exact relative none", direction: .future),
        Said("11월 14일 대신 21일에 만나자", "2040-11-21..2040-11-21 exact relative none", direction: .future),
        Said("11월 14일 말고 21일쯤 만나자", "2040-11-21..2040-11-21 exact relative none", direction: .future),
        Said("11월 14일 제외하고 21일쯤 만나자", "2040-11-21..2040-11-21 exact relative none", direction: .future),
        Said("11월 14일이 아닌 21일쯤 만나자", "2040-11-21..2040-11-21 exact relative none", direction: .future),
        Said("9월 14일 말고 21일에 만났다", "2040-09-21..2040-09-21 exact relative none"),
        Said("11월 28일 말고 5일에 만나자", "ask:noExpression", direction: .future),
        Said("11월 말고 21일에 만나자", "ask:noExpression", direction: .future),
        Said("11월 14일 말고 다른 날에 만나자", "ask:noExpression", direction: .future),
        Said("내일은 빼고 딴 날 만나자", "ask:noExpression", direction: .future),
        // 뺀 날이 없으면 토씨 없는 「20일쯤」은 길이다
        Said("8월에 입원해서 20일쯤 있었다", "2040-08-01..2040-08-31 circa absolute soft"),
    ])
    func aDayAfterAnExceptedDay(_ x: Said) { x.check() }

    /// 해 없이 뺀 날의 달을 이은 날은 「8월 21일에」를 말한 것과 같다 — 뺀 날이 지났어도 남은 날은 올해의 것이고, 지난 일인데 아직 오지 않은 날이면 어느 해인지 몰라 묻는다.
    @Test(arguments: [
        Said("8월 14일 말고 21일에 만나자", "2040-08-21..2040-08-21 exact relative none", now: "2040-08-16", direction: .future),
        Said("8월 14일 말고 21일에 만나자", "2041-08-21..2041-08-21 exact relative none", now: "2040-08-22", direction: .future),
        Said("12월 14일 말고 25일에 만나자", "2040-12-25..2040-12-25 exact relative none", now: "2040-12-20", direction: .future),
        Said("8월 14일 말고 21일에 만났다", "2040-08-21..2040-08-21 exact relative none", now: "2040-08-25"),
        Said("8월 14일 말고 21일에 만났다", "ask:noExpression", now: "2040-08-16"),
    ])
    func theYearOfADayAfterAnExceptedDay(_ x: Said) { x.check() }

    /// 꾸밈말인지 모르는 말 뒤의 때는 뒤의 때를 거느린 이음꼴을 지나 끝 풀이말에 걸리지 않는다 — 두 때가 한 풀이말을 다투니 묻는다.
    @Test(arguments: [
        Said("3월에 접수한 고장 8월에 고쳐 주고 갔다", "2040-08-01..2040-08-31 month absolute none"),
        Said("3월에 신고한 고장을 8월에 고쳐 주고 갔다", "2040-08-01..2040-08-31 month absolute none"),
        Said("3월에 탄원한 일 8월에 풀어 주고 갔다", "ask:conflict", ["2040-03-01..2040-03-31", "2040-08-01..2040-08-31"]),
        Said("3월에 배를 묶어 두고 8월에 풀어 주고 갔다", "2040-08-01..2040-08-31 month absolute none"),
    ])
    func aTimeBeforeAnUnknownModifier(_ x: Said) { x.check() }

    /// 꾸민 이름씨로 끝난 문장(「3년 전에도 갔던 곳이다」)의 때는 그 이름씨의 때다 — 앞 문장의 때를 가리지 않는다.
    @Test(arguments: [
        Said("지난주에 섬에 갔다. 3년 전에도 갔던 곳이다", "2040-10-01..2040-10-07 month relative none"),
        Said("3년 전에도 갔던 섬에 갔다", "2037-01-01..2037-12-31 year relative none"),
        Said("3년 전에는 못 갔던 섬이다", "2037-01-01..2037-12-31 year relative none"),
    ])
    func aSentenceThatEndsInANoun(_ x: Said) { x.check() }
}
