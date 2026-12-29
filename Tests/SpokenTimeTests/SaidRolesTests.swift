import Foundation
import Testing
@testable import SpokenTime

// 때가 맡은 일 — 풀이말의 때 · 이름씨에 딸린 때 · 옮긴 말의 때 · 견준 때를 가르고 이 글의 일의 때를 고른다. 고를 수 없으면 둘을 묻는다.

@Suite struct SaidRolesTests {
    /// 이름씨를 꾸미는 때는 어느 쪽에 서든 풀이말의 때에 진다.
    @Test(arguments: [
        Said("작년에 심은 감나무를 그저께 옮겼다", "2040-10-08..2040-10-08 exact relative none"),
        Said("그저께 작년에 심은 감나무를 옮겼다", "2040-10-08..2040-10-08 exact relative none"),
        Said("지난달에 4년 전에 빌린 배를 돌려줬다", "2040-09-01..2040-09-30 month relative none"),
        Said("작년에 태어난 망아지가 오늘 처음 뛰었다", "2040-10-10..2040-10-10 exact relative none"),
        Said("2033년에 지은 등대를 지난주에 헐었다", "2040-10-01..2040-10-07 month relative none"),
        Said("작년의 장부를 그저께 태웠다", "2040-10-08..2040-10-08 exact relative none"),
        Said("그저께 작년 장부를 태웠다", "2040-10-08..2040-10-08 exact relative none"),
        Said("작년 장부는 그저께 태웠다", "2040-10-08..2040-10-08 exact relative none"),
        Said("3월에 찍은 그림을 8월에 걸었다", "2040-08-01..2040-08-31 month absolute none"),
        Said("4년 전부터 다니던 서당을 지난달에 그만뒀다", "2040-09-01..2040-09-30 month relative none"),
        Said("작년에 고친 지붕이 그저께 또 샜다", "2040-10-08..2040-10-08 exact relative none"),
        Said("어제 잡은 고기를 오늘 구웠다", "2040-10-10..2040-10-10 exact relative none"),
        Said("오늘 어제 남긴 떡을 먹었다", "2040-10-10..2040-10-10 exact relative none"),
        Said("작년에 떠난 나그네가 어제 편지를 보냈다", "2040-10-09..2040-10-09 exact relative none"),
        Said("그저께 망아지는 작년에 심은 풀을 먹었다", "2040-10-08..2040-10-08 exact relative none"),
        Said("그저께 바이올린 켜는 작년 그림을 찾았다", "2040-10-08..2040-10-08 exact relative none"),
        Said("내일 어제 산 떡을 나눠 준다", "2040-10-11..2040-10-11 exact relative none", direction: .future),
        Said("모레 작년에 심은 감나무를 옮길 거다", "2040-10-12..2040-10-12 exact relative none", direction: .future),
        Said("3년 뒤에 돌아올 형에게 내일 편지를 쓴다", "2040-10-11..2040-10-11 exact relative none", direction: .future),
        Said("그저께 들른 나그네가 모레 또 온다", "2040-10-12..2040-10-12 exact relative none", direction: .future),
    ])
    func describingTimesYield(_ x: Said) { x.check() }

    /// 이어진 일이 여럿이면 뒤의 일이다.
    @Test(arguments: [
        Said("작년에 우물을 팠고 올해 메웠다", "2040-01-01..2040-12-31 year relative none"),
        Said("그저께 앓았는데 오늘은 나았다", "2040-10-10..2040-10-10 exact relative none"),
        Said("4년 전에 섬을 떠났고 작년에 돌아왔다", "2039-01-01..2039-12-31 year relative none"),
        Said("3월에 씨를 뿌리고 8월에 거뒀다", "2040-08-01..2040-08-31 month absolute none"),
        Said("어제 배를 고친 뒤 오늘 바다로 나갔다", "2040-10-10..2040-10-10 exact relative none"),
        Said("작년에 만나서 올해 헤어졌다", "2040-01-01..2040-12-31 year relative none"),
        Said("그저께 장부를 찾아 어제 태웠다", "2040-10-09..2040-10-09 exact relative none"),
        Said("어제 청소하다가 작년 장부를 찾았다", "2040-10-09..2040-10-09 exact relative none"),
    ])
    func laterDeedIsRead(_ x: Said) { x.check() }

    /// 때가 적힌 것 앞의 때(「작년 그림을」)는 함께 일어난 일과 한 주일 안에 이은 앞의 일의 때에 진다 — 그보다 긴 때와는 어느 것인지 묻는다.
    @Test(arguments: [
        Said("어제 저녁 먹을 때 작년 그림을 봤다", "2040-10-09..2040-10-09 exact relative soft"),
        Said("오늘 해 질 때 작년 그림을 봤다", "2040-10-10..2040-10-10 exact relative soft"),
        Said("어제 형이 왔을 때 작년 그림을 봤다", "2040-10-09..2040-10-09 exact relative soft"),
        Said("어제 해 질 무렵 작년 그림을 봤다", "2040-10-09..2040-10-09 exact relative none"),
        Said("지난달에 청소하다가 작년 그림을 찾았다", "2040-09-01..2040-09-30 month relative none"),
        Said("어제 돌아와서 작년 일기를 읽었다", "2040-10-09..2040-10-09 exact relative none"),
        Said("어제 돌아와서 5월 일기를 읽었다", "2040-10-09..2040-10-09 exact relative none"),
        Said("지난주에 돌아와서 작년 일기를 읽었다", "2040-10-01..2040-10-07 month relative none"),
        Said("지난달에 돌아와서 작년 일기를 읽었다", "ask:conflict", ["2040-09-01..2040-09-30", "2039-01-01..2039-12-31"]),
        Said("지난달에 돌아와서 5월 일기를 읽었다", "ask:conflict", ["2040-09-01..2040-09-30", "2040-05-01..2040-05-31"]),
        Said("5월에 이사하고 작년 일기를 태웠다", "ask:conflict", ["2040-05-01..2040-05-31", "2039-01-01..2039-12-31"]),
    ])
    func timesTogether(_ x: Said) { x.check() }

    /// 지난 일을 읽으면 앞날의 때가, 앞일을 읽으면 지난 때가 물러난다.
    @Test(arguments: [
        Said("오늘 신청했고 모레부터 쉬게 됐다", "2040-10-10..2040-10-10 exact relative none"),
        Said("오늘 표를 샀는데 배가 모레 뜬다", "2040-10-10..2040-10-10 exact relative none"),
        Said("어제 다쳐서 내일은 쉰다", "2040-10-09..2040-10-09 exact relative none"),
        Said("내일 떠난다고 어제 말했다", "2040-10-09..2040-10-09 exact relative none"),
        Said("모레 볼 책을 오늘 샀다", "2040-10-10..2040-10-10 exact relative none"),
        Said("작년에 심었으니 내년에 거둔다", "2039-01-01..2039-12-31 year relative none"),
        Said("오늘 신청했고 모레부터 쉬게 됐다", "2040-10-12..2040-10-12 exact relative none", direction: .future),
        Said("오늘 표를 샀는데 배가 모레 뜬다", "2040-10-12..2040-10-12 exact relative none", direction: .future),
        Said("어제 다쳐서 내일은 쉰다", "2040-10-11..2040-10-11 exact relative none", direction: .future),
        Said("모레 볼 책을 오늘 살 거다", "2040-10-10..2040-10-10 exact relative none", direction: .future),
        Said("작년에 심었으니 내년에 거둔다", "2041-01-01..2041-12-31 year relative none", direction: .future),
        Said("작년 책을 3월에 읽을 거다", "2041-03-01..2041-03-31 month absolute none", direction: .future),
    ])
    func directionSetsTheOtherAside(_ x: Said) { x.check() }

    /// 고를 수 없는 둘은 나온 차례로 묻는다 — 둘 다 일어난 일 · 이름씨의 때만 둘 · 뒤의 일이 더 옛날 · 꾸미는 때가 풀이말의 때보다 뒤.
    @Test(arguments: [
        Said("4년 전에도 그저께도 우물을 청소했다", "ask:conflict", ["2036-01-01..2036-12-31", "2040-10-08..2040-10-08"]),
        Said("4년 전에 한 번, 그저께 한 번 우물을 청소했다", "ask:conflict", ["2036-01-01..2036-12-31", "2040-10-08..2040-10-08"]),
        Said("작년에 그저께 우물을 청소했다", "ask:conflict", ["2039-01-01..2039-12-31", "2040-10-08..2040-10-08"]),
        Said("작년에는 동무랑 그저께는 형이랑 걸었다", "ask:conflict", ["2039-01-01..2039-12-31", "2040-10-08..2040-10-08"]),
        Said("내일도 모레도 우물을 판다", "ask:conflict", ["2040-10-11..2040-10-11", "2040-10-12..2040-10-12"], direction: .future),
        Said("작년에 산 배를 4년 전 모형으로 바꿨다", "ask:conflict", ["2039-01-01..2039-12-31", "2036-01-01..2036-12-31"]),
        Said("작년에 만난 동무에게 4년 전 그림을 보여 줬다", "ask:conflict", ["2039-01-01..2039-12-31", "2036-01-01..2036-12-31"]),
        Said("지난주 금요일에 산 책을 내 어릴 때 일로 여겼다", "ask:conflict", ["2090-10-06..2090-10-06", "2050-05-10..2063-02-28"], in: "born", now: later),
        Said("작년에 이사했는데 4년 전 약을 먹었다", "ask:conflict", ["2039-01-01..2039-12-31", "2036-01-01..2036-12-31"]),
        Said("지난주에 앓았는데 4년 전에 다쳤다", "ask:conflict", ["2040-10-01..2040-10-07", "2036-01-01..2036-12-31"]),
        Said("오늘은 쉬었고 30년대에는 일했다", "ask:conflict", ["2040-10-10..2040-10-10", "2030-01-01..2039-12-31"]),
        Said("어제 장부를 보다가 30년대 그림을 찾았다", "2040-10-09..2040-10-09 exact relative none", direction: .future),
        Said("2033년에 4년 전에 산 배를 팔았다", "ask:conflict", ["2033-01-01..2033-12-31", "2036-01-01..2036-12-31"]),
        Said("작년에 동무가 그저께 산 옷을 입었다", "ask:conflict", ["2039-01-01..2039-12-31", "2040-10-08..2040-10-08"]),
        Said("그저께 갔던 등대는 2033년에 지었대", "ask:conflict", ["2040-10-08..2040-10-08", "2033-01-01..2033-12-31"]),
        Said("그저께 본 연극은 작년에 막을 올렸다", "ask:conflict", ["2040-10-08..2040-10-08", "2039-01-01..2039-12-31"]),
        Said("그저께 들은 노래는 60년대에 나왔대", "ask:conflict", ["2040-10-08..2040-10-08", "1960-01-01..1969-12-31"]),
        Said("작년 책을 3월에 읽었다", "ask:conflict", ["2039-01-01..2039-12-31", "2041-03-01..2041-03-31"], direction: .future),
    ])
    func rivalsAreAsked(_ x: Said) { x.check() }

    /// 날을 낼 수 없는 거리도 그 일의 때다 — 이름씨의 때를 대신 내지 않는다.
    @Test(arguments: [
        Said("작년에 산 배를 며칠 전에 팔았다", "ask:noExpression"),
        Said("작년에 배를 샀고 며칠 전에 팔았다", "ask:noExpression"),
        Said("며칠 전에 작년 장부를 태웠다", "ask:noExpression"),
        Said("며칠 전에 산 배를 그저께 팔았다", "2040-10-08..2040-10-08 exact relative none"),
        Said("작년에 산 배를 판 지 두 달 됐다", "ask:noExpression"),
    ])
    func unreadDistancesStillCompete(_ x: Said) { x.check() }

    /// 다른 문장의 때 — 일의 때를 또렷이 말한 문장이 이긴다.
    @Test(arguments: [
        Said("작년에 심었다. 그저께 거뒀다.", "2040-10-08..2040-10-08 exact relative none"),
        Said("작년에 심었다. 그저께 밤에 비가 왔다.", "2040-10-08..2040-10-08 exact relative none"),
        Said("작년 장부를 찾았다. 그저께 태웠다.", "2040-10-08..2040-10-08 exact relative none"),
        Said("그저께 배를 팔았다. 작년에 산 배였다.", "2040-10-08..2040-10-08 exact relative none"),
        Said("이 등대는 2033년에 지었대. 그저께 갔다.", "2040-10-08..2040-10-08 exact relative none"),
    ])
    func otherSentencesStepBack(_ x: Said) { x.check() }

    /// 해 없이 말한 달 — 앞의 일 뒤로 처음 오는 그달이거나, 같은 풀이말의 큰 때 안의 그달이다.
    @Test(arguments: [
        Said("2033년 3월에 심어서 8월에 거뒀다", "2033-08-01..2033-08-31 month absolute none"),
        Said("2033년 11월에 심어서 3월에 거뒀다", "2034-03-01..2034-03-31 month absolute none"),
        Said("2033년에 심었고 5월에 거뒀다", "2033-05-01..2033-05-31 month absolute none"),
        Said("작년에 심었고 5월에 거뒀다", "2039-05-01..2039-05-31 month relative none"),
        Said("작년 가을에 심었고 5월에 거뒀다", "2040-05-01..2040-05-31 month relative none"),
        Said("작년 말에 심었고 5월에 거뒀다", "2040-05-01..2040-05-31 month relative none"),
        Said("2033년 3월에 심었고 2034년에 옮겼고 5월에 거뒀다", "2034-05-01..2034-05-31 month absolute none"),
        Said("2033년 10월에 심고, 3월에 옮기고, 5월에 거뒀다", "2034-05-01..2034-05-31 month absolute none"),
        Said("80년대에 심었고 5월에 거뒀다", "ask:conflict", ["1980-01-01..1989-12-31", "2040-05-01..2040-05-31"]),
        Said("이번 달에 심었고 11월에 거뒀다", "ask:conflict", ["2040-10-01..2040-10-31", "2039-11-01..2039-11-30"]),
        Said("내년 가을에 심고 5월에 거둔다", "2042-05-01..2042-05-31 month relative none", direction: .future),
        Said("3월에 심고 12월에 거둔다", "2041-12-01..2041-12-31 month absolute none", direction: .future),
        Said("작년 3월에 심었고 12월에 거둔다", "2040-12-01..2040-12-31 month absolute none", direction: .future),
        Said("작년에는 못 갔으니까 5월에는 꼭 섬에 간다", "2041-05-01..2041-05-31 month absolute none", direction: .future),
        Said("2033년에 배를 판 다음 5월에 집을 샀다", "2033-05-01..2033-05-31 month absolute none"),
        Said("2033년 3월에 배를 팔고 다음 5월에 집을 샀다", "2033-05-01..2033-05-31 month absolute none"),
        Said("2033년에 배를 팔고 다음 5월에 집을 샀다", "ask:conflict", ["2033-05-01..2033-05-31", "2034-05-01..2034-05-31"]),   // 배를 판 달을 모른다
        Said("2085년에 배를 팔고 다음 5월에 집을 샀다", "2085-05-01..2085-05-31 month absolute none", now: "2085-10-10"),   // 이듬해 5월은 아직 오지 않았다
        Said("4년 전에, 5월에 우물을 팠다", "2036-05-01..2036-05-31 month relative none"),
        Said("4년 전에 동무랑 5월에 우물을 팠다", "2036-05-01..2036-05-31 month relative none"),
        Said("4년 전 어느 5월에 우물을 팠다", "2036-05-01..2036-05-31 month relative none"),
        Said("4년 전, 그러니까 5월에 우물을 팠다", "2036-05-01..2036-05-31 month relative none"),
        Said("2033년 겨울에, 12월에 배를 샀다", "2033-12-01..2033-12-31 month absolute none"),
        Said("두 해 전 겨울, 12월에 배를 샀다", "2038-12-01..2038-12-31 month relative none"),
        Said("작년 여름에, 7월 3일에 배를 샀다", "2039-07-03..2039-07-03 exact relative soft"),
        Said("4년 전에 팠고 5월에 또 팠다", "2040-05-01..2040-05-31 month absolute none"),
        Said("4년 전 그리고 5월에 우물을 팠다", "2040-05-01..2040-05-31 month absolute none"),
        Said("작년에 심은 감나무를 3월에 옮겼다", "2040-03-01..2040-03-31 month absolute none"),
        Said("작년 사진을 3월에 찾았다", "2040-03-01..2040-03-31 month absolute none"),
        Said("작년 여름 사진을 3월에 찾았다", "2040-03-01..2040-03-31 month absolute none"),
        Said("작년 여행을 3월에 갔다", "2039-03-01..2039-03-31 month relative none"),
        Said("사흘 전 5월 잔치 그림을 찾았다", "2040-10-07..2040-10-07 exact relative none"),
        Said("2년 안에 5월에 떠난다", "2041-05-01..2041-05-31 month absolute none", direction: .future),
    ])
    func monthsJoinTheTimeBefore(_ x: Said) { x.check() }

    /// 해 없이 말한 계절 — 앞의 일이 있으면 그 뒤의 계절이고, 없으면 때가 아니다.
    @Test(arguments: [
        Said("작년 봄에 심고 가을에 거뒀다", "2039-09-01..2039-11-30 circa relative+season soft"),
        Said("작년 가을에 심고 봄에 거뒀다", "2040-03-01..2040-05-31 circa relative+season soft"),
        Said("2033년 봄에 심고, 여름에 가꾸고, 가을에 거뒀다", "2033-09-01..2033-11-30 circa absolute+season soft"),
        Said("3월에 심고 가을에 거뒀다", "2040-09-01..2040-11-30 circa absolute+season soft"),
        Said("2033년 3월에 심었고 그해 가을에 거뒀다", "2033-09-01..2033-11-30 circa absolute soft"),
        Said("고3 때 떠났고 가을에 돌아왔다", "2068-09-01..2068-11-30 circa grade+season soft", in: "born", now: later),
        Said("2033년 봄에 계약했고 다음 봄에 이사했다", "2034-03-01..2034-05-31 circa absolute+season soft"),
        Said("작년에 심고 올봄에 거뒀다", "2040-03-01..2040-05-31 circa relative+season soft"),
        Said("작년에 산 배를 지난 봄에 팔았다", "2040-03-01..2040-05-31 circa relative+season soft"),
        Said("작년에는 못 갔으니까 올가을에는 꼭 섬에 간다", "2040-09-01..2040-11-30 circa relative+season soft", direction: .future),
        Said("스무 살에 떠났고 다음 봄에 돌아왔다", "ask:conflict", in: "born", now: later),
        Said("작년 봄에 산 옷을 가을에 버렸다", "ask:conflict", ["2039-03-01..2039-05-31", "2040-09-01..2040-11-30"]),
        Said("가을에 거뒀다", "ask:noExpression"),
        Said("어제 가을에 찍은 그림을 봤다", "2040-10-09..2040-10-09 exact relative soft"),
        Said("어제 가을에 입을 옷을 샀다", "2040-10-09..2040-10-09 exact relative soft"),
    ])
    func laterSeasonsFollow(_ x: Said) { x.check() }

    /// 해를 한 번만 말한 두 때도 둘 다 일어난 일이면 묻는다.
    @Test(arguments: [
        Said("작년 3월과 5월에 섬에 갔다", "ask:conflict", ["2039-03-01..2039-03-31", "2039-05-01..2039-05-31"]),
        Said("2033년 3월, 5월에 섬에 갔다", "ask:conflict", ["2033-03-01..2033-03-31", "2033-05-01..2033-05-31"]),
        Said("작년 3월에도 5월에도 섬에 갔다", "ask:conflict", ["2039-03-01..2039-03-31", "2039-05-01..2039-05-31"]),
        Said("작년 봄과 가을에 섬에 갔다", "ask:conflict", ["2039-03-01..2039-05-31", "2039-09-01..2039-11-30"]),
        Said("작년 3월이나 5월에 섬에 갔다", "ask:conflict", ["2039-03-01..2039-03-31", "2039-05-01..2039-05-31"]),
    ])
    func pairedTimesAreAsked(_ x: Said) { x.check() }

    /// 나이 · 학년 · 기록의 사건에 딸린 달과, 밝혀 말한 해.
    @Test(arguments: [
        Said("고3 때, 6월에 배를 탔다", "2068-06-01..2068-06-30 month grade none", in: "born", now: later),
        Said("고3 1월에 배를 탔다", "ask:conflict", ["2068-01-01..2068-01-31", "2069-01-01..2069-01-31"], in: "born", now: later),
        Said("서른 살 3월에 섬으로 옮겼다", "2079-01-01..2080-12-31 period age soft", in: "born", now: later),
        Said("중학교 때, 6월에 배를 탔다", "2063-03-01..2066-02-28 period schoolStage soft", in: "born", now: later),
        Said("20대 5월에 섬으로 옮겼다", "2069-01-01..2079-12-31 period ageBand soft", in: "born", now: later),
        Said("고3 때, 6월에 배를 탔다", "ask:needsBirth"),
        Said("2071년 고3 때 섬으로 옮겼다", "2071-01-01..2071-12-31 year absolute none", in: "born", now: later),
        Said("고3 때 2071년에 섬으로 옮겼다", "2071-01-01..2071-12-31 year absolute none", in: "born", now: later),
        Said("2071년에 고3 때 만난 동무랑 섬으로 옮겼다", "2071-01-01..2071-12-31 year absolute none", in: "born", now: later),
        Said("서른 살에, 2085년에 섬으로 옮겼다", "ask:conflict", ["2079-01-01..2080-12-31", "2085-01-01..2085-12-31"], in: "born", now: later),
        Said("결혼하기 전에 2077년에 섬으로 옮겼다", "2077-01-01..2077-12-31 year absolute none", in: "full", now: later),
        Said("결혼하고 3월에 섬으로 옮겼다", "2082-03-01..2082-03-31 circa lifeEvent soft", in: "full", now: later),
        Said("결혼하고 두 해 뒤에, 8월에 섬으로 옮겼다", "2083-08-01..2083-08-31 month lifeEvent none", in: "full", now: later),
        Said("2081년 10월에 결혼하고 5월에 이사했다", "2082-05-01..2082-05-31 circa lifeEvent soft", in: "full", now: later),
        Said("2081년에 결혼하고 5월에 이사했다", "2082-05-01..2082-05-31 circa lifeEvent soft", in: "full", now: later),
        Said("2085년에 결혼한 뒤 5월에 이사했다", "2085-05-01..2085-05-31 month absolute none", in: "full", now: later),
        Said("결혼한 다음 5월에 이사했다", "2082-05-01..2082-05-31 circa lifeEvent soft", in: "full", now: later),
        Said("2085년에 결혼하고 5월에 이사했다", "2085-05-01..2085-05-31 month absolute none", in: "full", now: later),
        Said("작년에 결혼하고 5월에 이사했다", "2089-05-01..2089-05-31 month relative none", in: "full", now: later),
        Said("결혼하고 5월에 작년 배를 팔았다", "ask:conflict", ["2082-05-01..2082-05-31", "2089-01-01..2089-12-31"], in: "full", now: later),
        Said("2068년 고3 1월에 배를 탔다", "2068-01-01..2068-01-31 month absolute none", in: "born", now: later),
        Said("작년 고3 1월에 배를 탔다", "2089-01-01..2089-01-31 month relative none", in: "born", now: later),
        Said("고3 때 그림을 그렸고 5월에 팔았다", "2068-05-01..2068-05-31 month grade none", in: "born", now: later),
        Said("서른 살에 결혼하고 5월에 이사했다", "ask:conflict", ["2079-01-01..2080-12-31", "2090-05-01..2090-05-31"], in: "born", now: later),
        Said("서른 살에 결혼하고 5월에 이사했다", "ask:needsBirth"),
        Said("고3 때 그린 그림을 그저께 찾았다", "2090-10-08..2090-10-08 exact relative none", in: "born", now: later),
        Said("고3 때 동무를 작년에 만났다", "2089-01-01..2089-12-31 year relative none", in: "born", now: later),
        Said("70년대에 나온 노래를 고3 때 들었다", "2068-03-01..2069-02-28 year grade none", in: "born", now: later),
        Said("내 어릴 때 일을 작년에 적었다", "2089-01-01..2089-12-31 year relative none", in: "born", now: later),
    ])
    func lifeTimesHoldTheirMonths(_ x: Said) { x.check() }

    /// 일이 일어난 자리를 꾸민 때 · 다시 간 자리 · 견준 것 · 잡아 둔 일 · 보다 만 것 · 뒤에 덧붙인 목적어.
    @Test(arguments: [
        Said("그저께 열린 씨름판에서 우리 형이 이겼다", "2040-10-08..2040-10-08 exact relative none"),
        Said("그저께 열린 씨름판에서 어제 형이 이겼다", "2040-10-09..2040-10-09 exact relative none"),
        Said("작년에 간 섬에서 또 배를 탔다", "2039-01-01..2039-12-31 year relative none"),
        Said("작년에 간 섬에서 그저께 또 배를 탔다", "2040-10-08..2040-10-08 exact relative none"),
        Said("작년에 살던 골목에서 그저께 놀았다", "2040-10-08..2040-10-08 exact relative none"),
        Said("작년에 살던 골목에서 놀았다", "2039-01-01..2039-12-31 year relative none"),
        Said("작년에 비해 많이 걸었다", "ask:noExpression"),
        Said("어제 책을 3년 전에 비해 많이 샀다", "2040-10-09..2040-10-09 exact relative none", direction: .future),
        Said("작년에 비해 3월에 더 걸었다", "2040-03-01..2040-03-31 month absolute none"),
        Said("작년과 비교하면 오늘은 따뜻했다", "2040-10-10..2040-10-10 exact relative none"),
        Said("작년에 준비해 3월에 열었다", "2039-03-01..2039-03-31 month relative none"),
        Said("작년에 산 배보다 그저께 산 배가 크다", "2040-10-08..2040-10-08 exact relative none"),
        Said("그저께 산 배가 작년에 산 배보다 크다", "2040-10-08..2040-10-08 exact relative none"),
        Said("4년 전에 산 배가 어제처럼 흔들렸다", "2036-01-01..2036-12-31 year relative none"),
        Said("12월 잔치는 벌써 예약했다", "ask:noExpression"),
        Said("12월 뱃길을 그저께 예약했다", "2040-10-08..2040-10-08 exact relative none"),
        Said("그저께 보다 만 연극을 오늘 봤다", "2040-10-10..2040-10-10 exact relative none"),
        Said("지난달에 처음 들었어, 2033년 노래를", "2040-09-01..2040-09-30 month relative none"),
        Said("4년 전에 산 배를 팔려고 해", "2036-01-01..2036-12-31 year relative none"),
        Said("4년 전에 팔려고 한 배를 그저께 팔았다", "2040-10-08..2040-10-08 exact relative none"),
    ])
    func placesAndComparedTimes(_ x: Said) { x.check() }

    /// 구간의 처음과 끝은 두 때가 아니다.
    @Test(arguments: [
        Said("3월 2일(금) — 3월 5일(월) 섬에 갔다", "2040-03-02..2040-03-02 exact absolute none"),
        Said("3월에서 5월 사이에 우물을 팠다", "2040-03-01..2040-03-31 month absolute none"),
        Said("3월부터 이듬해 5월 새 우물 공사가 끝날 때까지 바빴다", "2040-03-01..2041-05-31 period absolute soft"),
        Said("작년 3월부터 이듬해 5월 우리 마을 새 다리 공사가 끝날 때까지 바빴다", "2039-03-01..2040-05-31 period relative soft"),
        Said("오늘부터 이듬해 5월 배가 뜰 때까지 쉰다", "2040-10-10..2041-05-31 circa relative soft", direction: .future),
        Said("100일 전 오늘 배를 샀다", "2040-07-02..2040-07-02 exact relative none"),
    ])
    func rangeStartsStay(_ x: Said) { x.check() }

    /// 때가 하나뿐이어도 풀이말과 어긋나고 이름씨에 딸린 것이면 때가 없는 글이다. 어긋나지 않으면 꾸미는 때가 문장의 때다.
    @Test(arguments: [
        Said("내일 먹을 떡을 샀다", "ask:noExpression"),
        Said("내년에 나올 책을 골랐다", "ask:noExpression"),
        Said("일주일 뒤에 나온 책이 좋았다", "ask:noExpression"),
        Said("글피 씨름을 봤다", "ask:noExpression"),
        Said("작년에 산 배를 판다", "2039-01-01..2039-12-31 year relative none"),
        Said("작년에 심은 감나무를 옮겼다", "2039-01-01..2039-12-31 year relative none"),
        Said("작년에 산 등을 내놓을 거다", "ask:noExpression", direction: .future),
        Said("내일 먹을 떡을 산다", "2040-10-11..2040-10-11 exact relative none", direction: .future),
    ])
    func astrayTimesAreNotRead(_ x: Said) { x.check() }

    /// 때가 되풀이되는 긴 글도 길이만큼만 — 길이가 여덟 배면 시간도 여덟 배 안팎이다(제곱이면 예순네 배). 절대 시간은 재지 않는다.
    @Test(.timeLimit(.minutes(1)), arguments: ["며칠 전에 ", "어제 산 배를 ", "그저께 온 ", "5년 전에 3월에 ", "작년 사진을 3월에 ", "어제 본 연극은 작년에 ", "그해 여름에 떠났다. ", "그해에 돌아왔다. "])
    func repeatedTimesAreBounded(_ unit: String) {
        let took = { (n: Int) -> Double in
            let start = spent()
            _ = said(String(repeating: unit, count: n) + "봤다")
            return spent() - start
        }
        let limit = (0..<3).map { _ in took(50) }.min()! * 32
        #expect((0..<3).lazy.map { _ in took(400) }.contains { $0 < limit }, "\(unit): 50 번의 32배(\(limit)초)를 넘는다")
    }
}
