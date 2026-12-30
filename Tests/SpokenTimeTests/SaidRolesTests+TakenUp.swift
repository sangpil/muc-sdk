import Testing
@testable import SpokenTime

// 앞의 때를 바로 「그날 · 그때」로 되받은 글 — 둘은 한 때이고, 맡은 일은 되받은 말 뒤가 정한다.

extension SaidRolesTests {
    /// 되받아 견주기만 하면 뒤에 말한 때가 이 글의 일의 때다.
    @Test(arguments: [
        Said("작년 오늘, 그날처럼 그저께 떡을 쪘다", "2040-10-08..2040-10-08 exact relative none"),
        Said("작년 오늘, 그때처럼 그저께도 떡을 쪘다", "2040-10-08..2040-10-08 exact relative none"),
        Said("작년 오늘, 그날과 달리 어제 비가 왔다", "2040-10-09..2040-10-09 exact relative none"),
        Said("작년 오늘, 바로 그날과 똑같이 어제 비가 왔다", "2040-10-09..2040-10-09 exact relative none"),
        Said("작년 오늘, 그날보다 어제 떡을 더 쪘다", "2040-10-09..2040-10-09 exact relative none"),
        Said("작년 오늘, 그때보다 어제 떡을 더 쪘다", "2040-10-09..2040-10-09 exact relative none"),
        Said("작년 오늘, 그때에 비해 어제는 떡을 덜 쪘다", "2040-10-09..2040-10-09 exact relative none"),
        Said("4년 전, 그 시절처럼 어제 배를 탔다", "2040-10-09..2040-10-09 exact relative none"),
        Said("작년 봄, 그때처럼 어제 배를 탔다", "2040-10-09..2040-10-09 exact relative none"),
        Said("2033년 3월 5일, 그날처럼 오늘 눈이 왔다", "2040-10-10..2040-10-10 exact relative none"),
        Said("작년 오늘, 그날의 기분처럼 어제 들떠 있었다", "2040-10-09..2040-10-09 exact relative none"),
        Said("작년 오늘, 그날 쪘던 것처럼 어제 떡을 쪘다", "2040-10-09..2040-10-09 exact relative none"),
        Said("작년 오늘, 그날처럼 모레 떡을 찔 거다", "2040-10-12..2040-10-12 exact relative none", direction: .future),
    ])
    func takenUpToCompare(_ x: Said) { x.check() }

    /// 되받은 말 뒤가 꾸밈말이면 그 이름씨의 때고, 풀이말이면 일의 때다. 다른 때가 없으면 앞의 때 그대로다.
    @Test(arguments: [
        Said("작년 오늘, 그날 쪘던 떡을 어제 버렸다", "2040-10-09..2040-10-09 exact relative none"),
        Said("작년 봄, 그때 산 배를 어제 탔다", "2040-10-09..2040-10-09 exact relative none"),
        Said("작년 오늘, 그날 사진을 어제 봤다", "2040-10-09..2040-10-09 exact relative none"),
        Said("작년 봄, 그때 사진을 어제 봤다", "2040-10-09..2040-10-09 exact relative none"),
        Said("작년 오늘, 그날 떡을 쪘다", "2039-10-10..2039-10-10 exact relative none"),
        Said("작년 오늘, 그날은 떡을 쪘다", "2039-10-10..2039-10-10 exact relative none"),
        Said("작년 오늘, 그날처럼 떡을 쪘다", "2039-10-10..2039-10-10 exact relative none"),
        Said("작년 오늘, 그때보다 떡을 더 쪘다", "ask:noExpression"),
        Said("작년 오늘, 어제 떡을 쪘다", "ask:conflict", ["2039-10-10..2039-10-10", "2040-10-09..2040-10-09"]),
    ])
    func takenUpToSay(_ x: Said) { x.check() }

    /// 쉼표도 없고 뒤에 다른 때도 없으면 「그때보다」는 말하지 않은 때에 견준 말이다 — 앞의 때가 이 글의 때다.
    @Test(arguments: [
        Said("어제 그때보다 더 더웠다", "2040-10-09..2040-10-09 exact relative none"),
        Said("어제는 그날보다 더 더웠다", "2040-10-09..2040-10-09 exact relative none"),
        Said("어제 그때처럼 비가 왔다", "2040-10-09..2040-10-09 exact relative none"),
        Said("작년 오늘 그날보다 어제 더 더웠다", "2040-10-09..2040-10-09 exact relative none"),
        Said("작년 오늘, 그날보다 어제가 더 더웠다", "2040-10-09..2040-10-09 exact relative none"),
    ])
    func comparedWithAnUnsaidTime(_ x: Said) { x.check() }
}
