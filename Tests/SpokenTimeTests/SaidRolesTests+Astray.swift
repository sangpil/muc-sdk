import Testing
@testable import SpokenTime

// 때와 풀이말이 어긋난 글 — 지난 풀이말에 앞날의 때가 걸리면 어느 쪽이 틀린 말인지 몰라 묻는다. 앞일로 읽을 때의 지난 때도 같다.

extension SaidRolesTests {
    /// 토씨가 붙었거나 풀이말이 바로 뒤여도, 때가 여럿이어도 어긋난 때는 답이 아니다.
    @Test(arguments: [
        Said("내일 떡을 쪘다", "ask:noExpression"),
        Said("내일은 추웠다", "ask:noExpression"),
        Said("다음 주에 섬으로 옮겼다", "ask:noExpression"),
        Said("다음 달에 비가 왔다", "ask:noExpression"),
        Said("내년 봄에 배를 샀다", "ask:noExpression"),
        Said("내년 오늘 배를 샀다", "ask:noExpression"),
        Said("내년 오늘 추웠다", "ask:noExpression"),
        Said("오는 봄부터 서당에 다녔다", "ask:noExpression"),
        Said("다음 주와 다음 달에 배를 탔다", "ask:conflict", ["2040-10-15..2040-10-21", "2040-11-01..2040-11-30"]),
        Said("내일 산에 갔고 모레 바다에 갔다", "ask:noExpression"),
        Said("내일 구울 떡과 모레 구울 떡을 샀다", "ask:noExpression"),
        Said("내일을 위해 일찍 잤다", "ask:noExpression"),
        Said("내일 끈을 이어서 연을 띄웠다", "ask:noExpression"),
        Said("한 달 뒤에 갔으면 좋았을 텐데", "ask:noExpression"),
        Said("지난주에 섬으로 옮길 거다", "ask:noExpression", direction: .future),
        Said("3일 전에 배를 탈 거다", "ask:noExpression", direction: .future),
        Said("작년에 배를 살 거다", "ask:noExpression", direction: .future),
    ])
    func aTimeAgainstItsVerbIsNotRead(_ x: Said) { x.check() }

    /// 해 · 달 · 거리 바로 뒤의 날 낱말은 그 때의 날이다 — 지난 풀이말이라고 앞의 거리를 버리지 않는다.
    @Test(arguments: [
        Said("다음 달 오늘 배를 샀다", "ask:noExpression"),
        Said("1년 뒤 어제 배를 샀다", "ask:noExpression"),
        Said("3년 뒤 오늘 비가 왔다", "ask:noExpression"),
        Said("100일 뒤 오늘 배를 샀다", "ask:noExpression"),
        Said("다음 달 오늘 배를 살 거다", "2040-11-10..2040-11-10 exact relative none", direction: .future),
        Said("1년 뒤 어제 배를 살 거다", "2041-10-09..2041-10-09 exact relative none", direction: .future),
        Said("한 달 뒤로 어제 미뤘다", "2040-10-09..2040-10-09 exact relative none"),
    ])
    func aDayWordBelongsToTheTimeBeforeIt(_ x: Said) { x.check() }

    /// 풀이말의 말끝에 매이지 않는 때는 말한 그대로다 — 밝힌 해 · 지금이 든 때 · 계획과 옮긴 말 · 바람 · 옮긴 끝 · 제 때를 지닌 지금 꼴의 마디 · 앞에 시작해 지금 하는 일.
    @Test(arguments: [
        Said("2085년에 섬으로 옮겼다", "2085-01-01..2085-12-31 year absolute none"),
        Said("이번 주말에 산에 올랐다", "2040-10-13..2040-10-13 exact relative none"),
        Said("내일 만나기로 했다", "2040-10-11..2040-10-11 exact relative none"),
        Said("내일 온다고 했다", "2040-10-11..2040-10-11 exact relative none"),
        Said("잔치가 모레라는 말을 들었다", "2040-10-12..2040-10-12 exact relative none"),
        Said("내일 갔으면 좋겠다", "2040-10-11..2040-10-11 exact relative none"),
        Said("잔치를 다음 달로 미뤘다", "2040-11-01..2040-11-30 month relative none"),
        Said("다음 주에 잔치가 있어서 떡을 못 쪘다", "2040-10-15..2040-10-21 month relative none"),
        Said("내일이 시험이라 떡을 쪘다", "2040-10-11..2040-10-11 exact relative none"),
        Said("내일은 휴일이어서 미리 장을 봤다", "2040-10-11..2040-10-11 exact relative none"),
        Said("내일은 휴가여서 미리 장을 봤다", "2040-10-11..2040-10-11 exact relative none"),
        Said("내일이 잔치인데 떡을 못 쪘다", "2040-10-11..2040-10-11 exact relative none"),
        Said("작년부터 배를 탄다", "2039-01-01..2039-12-31 year relative none", direction: .future),
    ])
    func aTimeOnItsOwnIsReadAsSaid(_ x: Said) { x.check() }

    /// 말에 올린 때(「토요일에 대해 · 작년에 관한」)는 그 말을 한 때가 아니다.
    @Test(arguments: [
        Said("어제 토요일에 대해 토론했다", "2040-10-09..2040-10-09 exact relative none"),
        Said("어제 작년에 대해서 이야기했다", "2040-10-09..2040-10-09 exact relative none"),
        Said("어제 다음 주에 대한 글을 썼다", "2040-10-09..2040-10-09 exact relative none"),
        Said("어제 작년에 관한 글을 읽었다", "2040-10-09..2040-10-09 exact relative none"),
    ])
    func aTimeTalkedAbout(_ x: Said) { x.check() }
}
