import Testing
@testable import SpokenTime

// 때와 풀이말이 어긋난 글 — 그 날 벌어졌다고밖에 읽을 수 없는 지난 풀이말(「추웠다 · 비가 왔다」)에 앞날의 때가 걸리면 어느 쪽이 틀린 말인지 몰라 묻는다. 앞일로 읽을 때의 지난 때도 같다.

extension SaidRolesTests {
    /// 토씨가 붙었거나 풀이말이 바로 뒤여도, 때가 여럿이어도 어긋난 때는 답이 아니다.
    @Test(arguments: [
        Said("내일 떡을 쪘다", "ask:noExpression"),
        Said("내일은 추웠다", "ask:noExpression"),
        Said("다음 주에 섬에 갔다", "ask:noExpression"),
        Said("다음 달에 비가 왔다", "ask:noExpression"),
        Said("내년 봄에 배를 탔다", "ask:noExpression"),
        Said("내년 오늘 배를 샀다", "ask:noExpression"),
        Said("내년 오늘 추웠다", "ask:noExpression"),
        Said("오는 봄부터 서당에 다녔다", "ask:noExpression"),
        Said("다음 주와 다음 달에 배를 탔다", "ask:conflict", ["2040-10-15..2040-10-21", "2040-11-01..2040-11-30"]),
        Said("내일 산에 갔고 모레 바다에 갔다", "ask:noExpression"),
        Said("내일 구울 떡과 모레 구울 떡을 샀다", "ask:noExpression"),
        Said("다음 주에 늦게 일어났다", "ask:noExpression"),
        Said("다음 주에 섬에 갔는데 떡을 먹었다", "ask:noExpression"),
        Said("내일 끈을 이어서 연을 띄웠다", "ask:noExpression"),
        Said("내일은 눈이 많이 내렸다", "ask:noExpression"),
        Said("내일은 가랑비가 내렸다", "ask:noExpression"),
        Said("내일은 못 잤다", "ask:noExpression"),
        Said("다음 주에는 섬이 더웠다", "ask:noExpression"),
        Said("내일은 우리나라 배가 이겼다", "ask:noExpression"),
        Said("내일은 섬의 배가 또 이겼다", "ask:noExpression"),
        Said("내일은 동무랑 떡 먹었다", "ask:noExpression"),
        Said("내일은 거기에 갔다", "ask:noExpression"),
        Said("내일은 섬에 갔다 왔다", "ask:noExpression"),
        Said("내일은 할머니께서 오셨다", "ask:noExpression"),
        Said("내일은 은지를 만났다", "ask:noExpression"),
        Said("지난주에 섬으로 옮길 거다", "ask:noExpression", direction: .future),
        Said("3일 전에 배를 탈 거다", "ask:noExpression", direction: .future),
        Said("작년에 배를 살 거다", "ask:noExpression", direction: .future),
    ])
    func aTimeAgainstItsVerbIsNotRead(_ x: Said) { x.check() }

    /// 앞날의 일도 지난 말끝으로 말한다 — 정하거나 맡은 일 · 있을 일 · 때가 풀이말인 글 · 「-게 됐다」 · 옮긴 말 · 까닭 마디 · 바람. 말한 그대로 읽는다.
    @Test(arguments: [
        Said("다음 주에 섬으로 옮겼다", "2040-10-15..2040-10-21 month relative none"),
        Said("내년 봄에 배를 샀다", "2041-03-01..2041-05-31 circa relative+season soft"),
        Said("다음 주에 휴가를 냈다", "2040-10-15..2040-10-21 month relative none"),
        Said("다음 달에 섬 가는 배표를 끊었다", "2040-11-01..2040-11-30 month relative none"),
        Said("내일 아침에 배를 빌려 놨다", "2040-10-11..2040-10-11 exact relative none"),
        Said("다음 달부터 서당을 맡았다", "2040-11-01..2040-11-30 month relative none"),
        Said("다음 주에 잔치가 있었다", "2040-10-15..2040-10-21 month relative none"),
        Said("다음 주에 잔치가 겹쳤다", "2040-10-15..2040-10-21 month relative none"),
        Said("잔치가 다음 주였다", "2040-10-15..2040-10-21 month relative none"),
        Said("내일이 마감이었다", "2040-10-11..2040-10-11 exact relative none"),
        Said("다음 주가 더 좋았다", "2040-10-15..2040-10-21 month relative none"),
        Said("다음 달부터 섬에서 살게 됐다", "2040-11-01..2040-11-30 month relative none"),
        Said("내일은 비가 온다고 들었다", "2040-10-11..2040-10-11 exact relative none"),
        Said("다음 주에 못 온다 그랬다", "2040-10-15..2040-10-21 month relative none"),
        Said("다음 주에 떡을 보내라고 편지가 왔다", "2040-10-15..2040-10-21 month relative none"),
        Said("다음 주에 잔치 소식이 왔다", "2040-10-15..2040-10-21 month relative none"),
        Said("다음 주에 무엇을 할지 정했다", "2040-10-15..2040-10-21 month relative none"),
        Said("다음 주에 시험이라 글을 읽었다", "2040-10-15..2040-10-21 month relative none"),
        Said("다음 주에 잔치 때문에 떡집에 갔다", "2040-10-15..2040-10-21 month relative none"),
        Said("다음 주에 떠나기 전에 동무를 만났다", "2040-10-15..2040-10-21 month relative none"),
        Said("다음 주에 동무가 와서 미리 청소했다", "2040-10-15..2040-10-21 month relative none"),
        Said("내일 일찍 떠나야 해서 일찍 잤다", "2040-10-11..2040-10-11 exact relative none"),
        Said("내일은 쉬고 싶었다", "2040-10-11..2040-10-11 exact relative none"),
        Said("내일은 늦지 않게 일찍 잤다", "2040-10-11..2040-10-11 exact relative none"),
        Said("내일은 누가 오는지 묻고 잤다", "2040-10-11..2040-10-11 exact relative none"),
        Said("다음 달에는 뭐가 다른지 봤다", "2040-11-01..2040-11-30 month relative none"),
        Said("다음 달에 회비가 내렸다", "2040-11-01..2040-11-30 month relative none"),
        Said("한 달 뒤에 갔으면 좋았을 텐데", "2040-11-01..2040-11-30 month relative none"),
        Said("내일은 비가 왔다고 가정하자", "2040-10-11..2040-10-11 exact relative none"),
        Said("내일 결혼했다는 상상을 했다", "2040-10-11..2040-10-11 exact relative none"),
        Said("다음 달에는 전시할 떡을 미리 봤다", "2040-11-01..2040-11-30 month relative none"),
        // 사이에 모르는 말이 끼면 그 때가 그 말의 것인지 모른다
        Said("내일은 잔치가 걱정돼 못 잤다", "2040-10-11..2040-10-11 exact relative none"),
        Said("내일은 비가 오기에 떡을 먹었다", "2040-10-11..2040-10-11 exact relative none"),
        Said("내일 일찍 일어나게 일찍 잤다", "2040-10-11..2040-10-11 exact relative none"),
        // 풀이말의 때가 아니라 말에 오른 때다
        Said("내일을 위해 일찍 잤다", "2040-10-11..2040-10-11 exact relative none"),
        Said("다음 주를 비워 뒀다", "2040-10-15..2040-10-21 month relative none"),
        // 지난 꼴이 일어난 일을 말하지 않는다 — 다녀올 일 · 짐작 · 물음
        Said("다음 주에 섬에 갔다 올게", "2040-10-15..2040-10-21 month relative none"),
        Said("다음 주에 섬에 갔다 왔으면 좋겠다", "2040-10-15..2040-10-21 month relative none"),
        Said("내일은 비가 왔다 갔다 한다", "2040-10-11..2040-10-11 exact relative none"),
        Said("다음 주면 벌써 섬에 갔겠다", "2040-10-15..2040-10-21 month relative none"),
        Said("내일은 누가 이겼는지 볼 거다", "2040-10-11..2040-10-11 exact relative none"),
        // 글의 끝 풀이말은 앞일이다
        Said("내일은 많이 먹었으니까 굶을 거다", "2040-10-11..2040-10-11 exact relative none"),
        Said("내일은 밤새 놀았으니까 쉬자", "2040-10-11..2040-10-11 exact relative none"),
    ])
    func anUpcomingTimeIsAlsoToldInThePast(_ x: Said) { x.check() }

    /// 앞일을 읽을 때의 지난 때 — 그때 시작해 이어 갈 일 · 때가 풀이말인 글 · 밝힌 해는 말한 그대로고, 지난 일이 까닭일 뿐이면 그 일의 때라 묻는다.
    @Test(arguments: [
        Said("어제부터 사흘 동안 배를 탈 거다", "2040-10-09..2040-10-09 exact relative none", direction: .future),
        Said("지난달부터 시작해서 석 달 동안 배를 탈 거다", "2040-09-01..2040-09-30 month relative none", direction: .future),
        Said("어제부터 배를 타야 한다", "2040-10-09..2040-10-09 exact relative none", direction: .future),
        Said("지난주부터 매일 걸어 다닐 거다", "2040-10-01..2040-10-07 month relative none", direction: .future),
        Said("어제부터 일찍 일어나서 뛸 거다", "2040-10-09..2040-10-09 exact relative none", direction: .future),
        Said("어제부터 떡을 먹고 나서 뛸 거다", "2040-10-09..2040-10-09 exact relative none", direction: .future),
        Said("어제부터 힘들어도 참을 거다", "2040-10-09..2040-10-09 exact relative none", direction: .future),
        Said("지난주부터 피곤할 때는 물을 마실 거다", "2040-10-01..2040-10-07 circa relative soft", direction: .future),
        Said("지난주부터 못 박고 울타리를 세울 거다", "2040-10-01..2040-10-07 month relative none", direction: .future),
        Said("어제부터 열 명씩 나눠서 뛸 거다", "2040-10-09..2040-10-09 exact relative none", direction: .future),
        Said("아마 작년일 거다", "2039-01-01..2039-12-31 year relative none", direction: .future),
        Said("잔치는 작년이겠다", "2039-01-01..2039-12-31 year relative none", direction: .future),
        Said("어제는 동무가 오길래 떡을 먹었다", "2040-10-09..2040-10-09 exact relative none", direction: .future),
        Said("지난주에 다쳐서 누워 있다", "2040-10-01..2040-10-07 month relative none", direction: .future),
        Said("2039년 3월에 결혼한다", "2039-03-01..2039-03-31 month absolute none", direction: .future),
        Said("지난주부터 아파서 내일 의원에 갈 거다", "2040-10-11..2040-10-11 exact relative none", direction: .future),
        Said("어제부터 아파서 의원에 가야 한다", "ask:noExpression", direction: .future),
        Said("어제부터 아파서, 의원에 가야 한다", "ask:noExpression", direction: .future),
        Said("어제부터 목이 부어서 의원에 가야 한다", "ask:noExpression", direction: .future),
        Said("어제부터 비가 와서 집에 있을 거다", "ask:noExpression", direction: .future),
        Said("어제부터 잠이 안 와서 산에 갈 거다", "ask:noExpression", direction: .future),
        Said("어제 다쳐서 의원에 가야 한다", "ask:noExpression", direction: .future),
    ])
    func aPastTimeWhileReadingAhead(_ x: Said) { x.check() }

    /// 견주거나 말에 올린 지난 때는 앞으로 할 일의 때가 아니라 묻는다 — 지난 말끝이면 그 때를 말한 것이다.
    @Test(arguments: [
        Said("감이 작년만큼만 열리면 좋겠다", "ask:noExpression", direction: .future),
        Said("작년처럼 배를 탈 거다", "ask:noExpression", direction: .future),
        Said("어제처럼만 하면 된다", "ask:noExpression", direction: .future),
        Said("작년과 달리 배를 탈 거다", "ask:noExpression", direction: .future),
        Said("지난달에 이어서 또 배를 탈 거다", "ask:noExpression", direction: .future),
        Said("작년에 탄 것보다 큰 배를 탈 거다", "ask:noExpression", direction: .future),
        Said("작년을 잊지 않을 거다", "ask:noExpression", direction: .future),
        Said("작년에 대해 글을 쓸 거다", "ask:noExpression", direction: .future),
        Said("시험이 다음 주 같았다", "2040-10-15..2040-10-21 month relative none"),
        Said("작년만큼 눈이 왔다", "2039-01-01..2039-12-31 year relative none"),
        Said("다음 달에 대해 이야기했다", "2040-11-01..2040-11-30 month relative none"),
        Said("다음 주에 먹었던 것보다 맛있는 떡을 먹기로 했다", "2040-10-15..2040-10-21 month relative none"),
    ])
    func aPastTimeComparedOrTalkedAboutAhead(_ x: Said) { x.check() }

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
