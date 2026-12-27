import Foundation
import Testing
@testable import SpokenTime

// 다르게 적은 때 — 낱말표 `rewordings` 의 줄마다 읽는 말과, 같은 글자가 다른 뜻으로 쓰인 말.

@Suite struct RewordedTests {
    /// 글자만 다른 말.
    @Test(arguments: [
        Said("이달에 우물을 팠다", "2040-10-01..2040-10-31 month relative none"),
        Said("이달 1일에 우물을 팠다", "2040-10-01..2040-10-01 exact relative none"),
        Said("이달 초에 우물을 팠다", "2040-10-01..2040-10-10 circa relative soft"),
        Said("이 달 초에 우물을 팠다", "2040-10-01..2040-10-10 circa relative soft"),
        Said("이달 오일까지 우물을 팠다", "2040-10-05..2040-10-05 exact relative none"),
        Said("이달 말에 우물을 판다", "2040-10-21..2040-10-31 circa relative soft", direction: .future),
        Said("이달 안에 우물을 판다", "2040-10-01..2040-10-31 month relative none", direction: .future),
        Said("이 주 안에 우물을 판다", "2040-10-08..2040-10-14 month relative none", direction: .future),
        Said("이 해 안에 우물을 판다", "2040-01-01..2040-12-31 year relative none", direction: .future),
        Said("내일모레 섬에 간다", "2040-10-12..2040-10-12 exact relative none", direction: .future),
        Said("낼모레 섬에 간다", "2040-10-12..2040-10-12 exact relative none", direction: .future),
        Said("내일모레 팔순 잔치가 있다", "2040-10-12..2040-10-12 exact relative none", direction: .future),
        Said("낼 아침에 섬에 간다", "2040-10-11..2040-10-11 exact relative none", direction: .future),
        Said("어젯밤에 배를 봤다", "2040-10-09..2040-10-09 exact relative none"),
        Said("엊저녁에 배를 봤다", "2040-10-09..2040-10-09 exact relative none"),
        Said("간밤에 비가 왔다", "2040-10-09..2040-10-09 exact relative none"),
        Said("지난밤에 비가 왔다", "2040-10-09..2040-10-09 exact relative none"),
        Said("지난 밤에 비가 왔다", "2040-10-09..2040-10-09 exact relative none"),
        Said("어저께 배를 봤다", "2040-10-09..2040-10-09 exact relative none"),
        Said("그젯밤에 배를 봤다", "2040-10-08..2040-10-08 exact relative none"),
        Said("어제서야 배를 봤다", "2040-10-09..2040-10-09 exact relative none"),
        Said("지난주 토욜에 배를 탔다", "2040-10-06..2040-10-06 exact relative none"),
        Said("담주 화욜에 배를 탄다", "2040-10-16..2040-10-16 exact relative none", direction: .future),
        Said("다담주에 배를 탄다", "2040-10-22..2040-10-28 month relative none", direction: .future),
        Said("담달 삼일에 배를 탄다", "2040-11-03..2040-11-03 exact relative none", direction: .future),
        Said("저저번 주에 배를 탔다", "2040-09-24..2040-09-30 month relative none"),
        Said("저번 금요일에 배를 탔다", "2040-10-05..2040-10-05 exact relative none"),
        Said("지지난해에 배를 탔다", "2038-01-01..2038-12-31 year relative none"),
        Said("재재작년에 배를 탔다", "2037-01-01..2037-12-31 year relative none"),
        Said("내내년에 배를 탄다", "2042-01-01..2042-12-31 year relative none", direction: .future),
        Said("다가올 5월에 배를 탄다", "2041-05-01..2041-05-31 month absolute none", direction: .future),
        Said("돌아오는 5월에 배를 탄다", "2041-05-01..2041-05-31 month absolute none", direction: .future),
        Said("다가오는 봄에 배를 탄다", "2041-03-01..2041-05-31 circa relative+season soft", direction: .future),
        Said("역시 지난 밤에 비가 왔구나", "2040-10-09..2040-10-09 exact relative none"),
        Said("친구분 지난 밤에 입원했어", "2040-10-09..2040-10-09 exact relative none"),
        Said("한 시간 두 분 전에 전화했다", "2040-10-10..2040-10-10 exact relative none"),
    ])
    func sameDayOtherWord(_ x: Said) { x.check() }

    /// 같은 글자가 때가 아닌 말.
    @Test(arguments: [
        Said("이달의 노래를 불렀다", "ask:noExpression"),
        Said("이달 전에 샀다", "ask:noExpression"),
        Said("이 주전자를 샀다", "ask:noExpression"),
        Said("내일모레면 마흔이다", "ask:noExpression"),
        Said("내일모레가 서른이다", "ask:noExpression"),
        Said("내일모레면 나도 마흔 줄이다", "ask:noExpression"),
        Said("내일은 없다고 생각하며 놀았다", "ask:noExpression"),
        Said("잔칫집에서 정말 내일은 없다는 듯이 먹었다", "ask:noExpression"),
        Said("어제 내일은 없는 것처럼 놀았다", "2040-10-09..2040-10-09 exact relative none"),
        Said("이모레시피대로 끓였다", "ask:noExpression"),
        Said("부담주는 말을 들었다", "ask:noExpression"),
        Said("세금을 낼 때 줄을 섰다", "ask:noExpression"),
        Said("회비 낼게", "ask:noExpression", direction: .future),
        Said("올 말을 다 했다", "ask:noExpression"),
        Said("다다다음 주에 갔다", "ask:noExpression"),
        Said("씨름에서 20대 3으로 이겼다", "ask:noExpression"),
        Said("씨름에서 20대 3 완승을 거뒀다", "ask:noExpression"),
        Said("10년 경력의 목수를 만났다", "ask:noExpression"),
        Said("20대 3번 섬에 갔다", "ask:needsBirth"),
    ])
    func sameLettersOtherSense(_ x: Said) { x.check() }

    /// 숫자로 적은 날 — 판 번호 · 전화번호는 날이 아니다.
    @Test(arguments: [
        Said("2085/3/5에 섬으로 옮겼다", "2085-03-05..2085-03-05 exact absolute none", now: later),
        Said("2085.03.05 섬으로 옮겼다", "2085-03-05..2085-03-05 exact absolute none", now: later),
        Said("2085. 3. 5. 섬으로 옮겼다", "2085-03-05..2085-03-05 exact absolute none", now: later),
        Said("2085-03-05에 섬으로 옮겼다", "2085-03-05..2085-03-05 exact absolute none", now: later),
        Said("2085-03-05 14:30에 섬으로 옮겼다", "2085-03-05..2085-03-05 exact absolute none", now: later),
        Said("2085.3.5 버전을 깔았다", "ask:noExpression", now: later),
        Said("버전 2085.3.5를 깔았다", "ask:noExpression", now: later),
        Said("v2085.3.5를 깔았다", "ask:noExpression", now: later),
        Said("010-2085-0305로 걸었다", "ask:noExpression", now: later),
        Said("2085.3.5.7을 깔았다", "ask:noExpression", now: later),
        Said("2085/13/5에 갔다", "ask:noExpression", now: later),
    ])
    func datesInFigures(_ x: Said) { x.check() }

    /// 글로 적은 해 · 달 · 날.
    @Test(arguments: [
        Said("이천팔십오년 삼월 오일에 섬으로 옮겼다", "2085-03-05..2085-03-05 exact absolute none", now: later),
        Said("이천팔십오년에 섬으로 옮겼다", "2085-01-01..2085-12-31 year absolute none", now: later),
        Said("이천팔십오 년 가을에 섬으로 옮겼다", "2085-09-01..2085-11-30 circa absolute+season soft", now: later),
        Said("유월에 섬으로 옮겼다", "2040-06-01..2040-06-30 month absolute none"),
        Said("시월에 섬으로 옮겼다", "2040-10-01..2040-10-31 month absolute none"),
        Said("이월에 섬으로 옮겼다", "2040-02-01..2040-02-29 month absolute none"),
        Said("지난 구월 십이일에 섬으로 옮겼다", "2040-09-12..2040-09-12 exact absolute none"),
        Said("작년 십이월에 섬으로 옮겼다", "2039-12-01..2039-12-31 month relative none"),
        Said("구월 십이일부터 십오일까지 섬에 있었다", "2040-09-12..2040-09-15 month absolute none"),
        Said("지난달 삼일에 섬에 갔다", "2040-09-03..2040-09-03 exact relative none"),
        Said("지난달 오일 저녁에 섬에 갔다", "2040-09-05..2040-09-05 exact relative none"),
        Said("다음 달 이십일일에 섬에 간다", "2040-11-21..2040-11-21 exact relative none", direction: .future),
        Said("십일월에 섬에 간다", "2040-11-01..2040-11-30 month absolute none", direction: .future),
        Said("이월 삼십일에 갔다", "2040-02-01..2040-02-29 month absolute none"),
        Said("포인트가 이월됐다", "ask:noExpression"),
        Said("예산 이월에 애를 먹었다", "ask:noExpression"),
        Said("사월 초파일에 등을 달았다", "ask:noExpression"),
        Said("구월동에 갔다", "ask:noExpression"),
        Said("삼월이가 왔다", "ask:noExpression"),
        Said("지난달 오일 교환을 했다", "2040-09-01..2040-09-30 month relative none"),
        Said("이번 달 일일 계획을 세웠다", "2040-10-01..2040-10-31 month relative none"),
        Said("지난달 이 일로 힘들었다", "2040-09-01..2040-09-30 month relative none"),
        Said("3월 삼일 운동 그림을 그렸다", "2040-03-01..2040-03-31 month absolute none"),
        Said("지난달 삼일 동안 앓았다", "2040-09-01..2040-09-30 month relative none"),
    ])
    func datesInWords(_ x: Said) { x.check() }

    /// 백 이상의 우리말 수로 센 날과 쉰 주.
    @Test(arguments: [
        Said("백 일 전에 우물을 팠다", "2040-07-02..2040-07-02 exact relative none"),
        Said("이백 일 전에 우물을 팠다", "2040-03-24..2040-03-24 exact relative none"),
        Said("백 일 뒤에 돌아온다", "2041-01-18..2041-01-18 exact relative none", direction: .future),
        Said("천 일 뒤에 돌아온다", "2043-07-07..2043-07-07 exact relative none", direction: .future),
        Said("백이십 일 뒤에 돌아온다", "2041-02-07..2041-02-07 exact relative none", direction: .future),
        Said("쉰 주 뒤에 돌아온다", "2041-09-25..2041-09-25 exact relative none", direction: .future),
        Said("쉰 주 전에 떠났다", "2039-10-26..2039-10-26 exact relative none"),
        Said("결혼한 지 백 일 되는 날 섬에 갔다", "2082-01-18..2082-01-18 exact lifeEvent none", in: "full", now: later),
        Said("결혼하고 천 일 뒤에 섬에 갔다", "2084-07-06..2084-07-06 exact lifeEvent none", in: "full", now: later),
        Said("백일장에 나갔다", "ask:noExpression"),
        Said("백일홍을 심었다", "ask:noExpression"),
        Said("백 일 동안 걸었다", "ask:noExpression"),
        Said("몇백 일 전에 떠났다", "ask:noExpression"),
    ])
    func countsInWords(_ x: Said) { x.check() }

    /// 시각으로 센 거리 — 그 거리가 닿는 날이다. 셀 일이 앞에 섰거나 이름씨를 꾸미면 아니다.
    @Test(arguments: [
        Said("두 시간 전에 배가 떠났다", "2040-10-10..2040-10-10 exact relative none"),
        Said("배가 30분 전에 떠났다", "2040-10-10..2040-10-10 exact relative none"),
        Said("한 시간 반 전에 배가 떠났다", "2040-10-10..2040-10-10 exact relative none"),
        Said("1시간 30분 전에 배가 떠났다", "2040-10-10..2040-10-10 exact relative none"),
        Said("몇 분 전에 배가 떠났다", "2040-10-10..2040-10-10 exact relative none"),
        Said("스무 시간 전에 배가 떠났다", "2040-10-09..2040-10-09 exact relative none"),
        Said("스물네 시간 전에 배가 떠났다", "2040-10-09..2040-10-09 exact relative none"),
        Said("조금 전에 배가 떠났다", "2040-10-10..2040-10-10 exact relative none"),
        Said("방금 배가 떠났다", "2040-10-10..2040-10-10 exact relative none"),
        Said("아까 배를 봤다", "2040-10-10..2040-10-10 exact relative none"),
        Said("우리 두 시간 전에 만났다", "2040-10-10..2040-10-10 exact relative none"),
        Said("어제 신청했는데 방금 답이 왔다", "2040-10-10..2040-10-10 exact relative none"),
        Said("작년에 산 그릇을 방금 깼다", "2040-10-10..2040-10-10 exact relative none"),
        Said("80년대에 유행하던 노래를 두 시간 전에 들었다", "2040-10-10..2040-10-10 exact relative none"),
        Said("두 시간 뒤에 배가 뜬다", "2040-10-10..2040-10-10 exact relative none", direction: .future),
        Said("열세 시간 뒤에 배가 뜬다", "2040-10-11..2040-10-11 exact relative none", direction: .future),
        Said("이따가 배를 탄다", "2040-10-10..2040-10-10 exact relative none", direction: .future),
        Said("조금 뒤에 배를 탄다", "2040-10-10..2040-10-10 exact relative none", direction: .future),
        Said("공연 30분 전에 닿았다", "ask:noExpression"),
        Said("어제 공연 두 시간 전에 닿았다", "2040-10-09..2040-10-09 exact relative none"),
        Said("방금 구운 빵을 먹었다", "ask:noExpression"),
        Said("아까 말한 배 얘기는 빼 줘", "ask:noExpression"),
        Said("아까 그 사람이 왔다", "ask:noExpression"),
        Said("아까 마침 그 사람이 왔다", "2040-10-10..2040-10-10 exact relative none"),
        Said("١٢٠분 전에 배가 떠났다", "ask:noExpression"),
        Said("조금 뒤에 서 줘", "ask:noExpression", direction: .future),
        Said("조금 뒤에 앉을게", "ask:noExpression", direction: .future),
        Said("두 시간 전에 와", "ask:noExpression", direction: .future),
        Said("한 시간 뒤에 나았다", "ask:noExpression"),
    ])
    func hoursAgoIsToday(_ x: Said) { x.check() }

    /// 자정을 넘긴 거리는 어제나 내일이다 — 새벽 한 시의 「두 시간 전」 · 밤 열한 시의 「두 시간 뒤」.
    @Test func hoursCrossMidnight() {
        #expect(reading("두 시간 전에 배가 떠났다", now: "2040-10-10", hour: 1) == "2040-10-09..2040-10-09 exact relative none")
        #expect(reading("조금 전에 배가 떠났다", now: "2040-10-10", hour: 1) == "2040-10-10..2040-10-10 exact relative none")
        #expect(reading("두 시간 뒤에 배가 뜬다", now: "2040-10-10", hour: 23, direction: .future) == "2040-10-11..2040-10-11 exact relative none")
    }

    /// 두 번 바꿔 읽은 말도 말한 글자 그대로 돌려준다.
    @Test(arguments: [("삼월말일에 이사했다", "삼월말일"), ("지난달말일에 이사했다", "지난달말일"), ("올 추석에 이사했다", "올추석"), ("담주 화욜에 이사했다", "담주화욜")])
    func phrasesKeepTheSaidLetters(_ s: String, _ phrase: String) {
        guard case .span(let x) = SpokenReading.read(s, now: day("2040-10-20"), zone: zone, direction: s.hasPrefix("담") ? .future : .past) else { Issue.record("\(s)"); return }
        #expect(x.phrase == phrase, "\(s) → \(x.phrase)")
    }

    /// 어림말이 앞에 선 고친 거리.
    @Test(arguments: [
        Said("4년 전, 아니 한 6년 전에 샀다", "2084-01-01..2084-12-31 year relative none", now: later),
        Said("4년 전, 아니 거의 6년 전에 샀다", "2084-01-01..2084-12-31 year relative none", now: later),
        Said("사흘 뒤가 아니라 한 열흘 뒤에 간다", "2040-10-20..2040-10-20 exact relative none", direction: .future),
        Said("10년쯤 전에 샀다", "2080-01-01..2080-12-31 circa relative soft", now: later),
        Said("10년쯤 전쯤에 샀다", "2080-01-01..2080-12-31 circa relative soft", now: later),
    ])
    func correctedCounts(_ x: Said) { x.check() }

    /// 바꿀 말 · 앞의 때가 있어야 때인 말 · 되풀이 낱말이 거듭 서도 읽는 시간은 글 길이의 제곱이 아니다 — 길이가 여덟 배면 시간도 여덟 배 안팎이다(제곱이면 예순네 배).
    @Test(.timeLimit(.minutes(1)), arguments: ["어젯밤에 왔다 ", "내일모레 간다 ", "담주에 간다 ", "두 시간 전에 먹었다 ", "5일에 갔고 가을에 왔다 ", "해마다 섬에 갔다 ", "그해에 돌아왔다. ", "4년 전이었다. ", "배를 판 다음 5월에 이사했다. ", "퇴사하고 한 달 뒤에 갔다. "])
    func repeatedWordsAreReadInTime(_ unit: String) {
        let took = { (n: Int) -> Double in
            let start = spent()
            _ = said(String(repeating: unit, count: n) + "어제 잤다")
            return spent() - start
        }
        let limit = (0..<3).map { _ in took(40) }.min()! * 32
        #expect((0..<3).lazy.map { _ in took(320) }.contains { $0 < limit }, "40 마디의 32배(\(limit)초)를 넘는다")
    }
}
