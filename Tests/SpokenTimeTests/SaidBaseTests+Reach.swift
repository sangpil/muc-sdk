import Foundation
import Testing
@testable import SpokenTime

// 셀 자리 찾기 — 사이의 말 · 이어 센 때 · 나뉜 문장 · 먼 자리 · 긴 글. 날은 합성 값.

extension SaidBaseTests {
    /// 셀 자리는 문장이 나뉘어도 · 사이에 머문 일 · 걸린 동안을 말해도 앞의 가장 가까운 때다.
    @Test(arguments: [
        ("2085년 3월에 가게를 열었어. 처음부터 손님이 많아 밤까지 일했고 두 달 뒤에 직원을 뽑았어", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 이사했는데 비가 내내 왔어. 두 달 뒤에 취직했어", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 이사했는데 며칠 동안 앓았다. 두 달 뒤에 취직했다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 이사했는데 두 시간 동안 짐을 옮겼다. 두 달 뒤에 취직했다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 이사했다. 짐을 푸는 데 사흘 걸렸다. 두 달 뒤에 취직했다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월 5일 아침부터 저녁까지 일했고 사흘 뒤에 쉬었다", "2085-03-08..2085-03-08 exact relative soft"),
        ("2085년 3월 5일 9시부터 6시까지 일했고 사흘 뒤에 쉬었다", "2085-03-08..2085-03-08 exact relative soft"),
        ("2085년 3월 5일까지 일했고 이틀 뒤에 쉬었다", "2085-03-07..2085-03-07 exact relative soft"),
        ("2085년 3월 5일에 이사하고 사흘이 지나고, 나흘 뒤에 취직했다", "2085-03-09..2085-03-09 exact relative soft"),
        ("2085년 3월 5일부터 7일까지 일했고 사흘 뒤에 이사했다", "2085-03-05..2085-03-07 month absolute none"),
        ("작년 3월부터 6월까지 앓았고 두 달 뒤에 복직했다", "2095-03-01..2095-06-30 year relative none"),
        ("2085년 3월부터 5월까지 일했고 두 달 뒤에 이사했다", "2085-03-01..2085-05-31 year absolute none"),
        ("2085년 3월에 이사했다. 새로 산 의자에서 책을 읽었다. 두 달 뒤에 취직했다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 이사했다. 헤어진 친구가 그리웠다. 두 달 뒤에 취직했다", "2085-05-01..2085-05-31 circa relative soft"),
    ])
    func statesBetweenDoNotHideTheOrigin(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 되풀이하는 일을 함께 적은 글도 세고, 되풀이에 붙은 때(「매달 5일에 · 토요일마다」)는 셀 자리가 아니다 — 셀 자리가 없으면 되풀이 그대로다.
    @Test(arguments: [
        ("작년 봄에 작은 집으로 이사하고 두 달 뒤에 취직했어. 주말마다 산에 갔지", "2095-05-01..2095-07-31 circa relative soft"),
        ("2085년 3월에 이사했고 매일 둑길을 걸었다. 두 달 뒤에 취직했다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 이사했고 매달 5일에 월세를 냈다. 두 달 뒤에 취직했다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 이사했다. 매년 5월에 모였다. 두 달 뒤에 취직했다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월 5일에 입사했다. 월요일마다 회의를 했다. 사흘 뒤에 그만뒀다", "2085-03-08..2085-03-08 exact relative soft"),
        ("2085년 3월 5일부터 매일 걸었고 사흘 뒤에 그만뒀다", "2085-03-08..2085-03-08 exact relative soft"),
        ("매일 걷다가 작년에 다쳤고 두 달 뒤에 나았다", "2095-03-01..2096-02-29 circa relative soft"),
        ("매주 화요일에 만나다가 두 달 뒤에 헤어졌다", "recurring"),
        ("매년 3월에 모이고 두 달 뒤에 다시 모였다", "recurring"),
    ])
    func habitsDoNotHideTheOrigin(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 센 때에서 이어 센다 — 그 뒤에 일을 더 말했어도 · 문장마다 나뉘었어도 같다.
    @Test(arguments: [
        ("2085년 3월 5일에 입원해 사흘 뒤에 수술했고 잘 회복해서 이틀 뒤에 퇴원했다", "2085-03-10..2085-03-10 exact relative soft"),
        ("2085년 3월 5일에 출발했다. 사흘 뒤에 도착했고 바로 짐을 풀었다. 이틀 뒤에 돌아왔다", "2085-03-10..2085-03-10 exact relative soft"),
        ("2094년 3월에 작은 집으로 이사하고 두 달 뒤에 취직하고 한 달 뒤에 여행을 갔다", "2094-06-01..2094-06-30 circa relative soft"),
        ("2094년 3월에 이사하고 두 달 뒤에 취직하고 한 달 뒤에 여행을 갔다", "2094-06-01..2094-06-30 circa relative soft"),
        ("2085년 3월 5일에 이사했다. 사흘 뒤에 짐을 풀었다. 이틀 뒤에 친구를 만났다. 하루 뒤에 놀러 갔다", "2085-03-11..2085-03-11 exact relative soft"),
        ("2085년 3월에 이사했다. 사흘 뒤 인터넷 설치. 친구가 결혼하고 두 달 뒤 집들이. 이틀 뒤 출근.", "2085-03-04..2085-04-03 circa relative soft"),
    ])
    func countedTimesGoOnAcrossDeeds(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 앞 문장의 때는 이 문장에서 말한 사건의 때가 아니다 — 날을 모르는 사건에서 세지 못하면 앞 문장의 때 그대로다. 뒤 문장의 앞일은 앞 문장에 적은 지난 때를 지우지 않는다.
    @Test(arguments: [
        ("2085년 3월에 제주도에 놀러 갔다. 결혼하고 두 달 뒤에 이사했다", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월에 이사했다. 두 달 뒤에 결혼할 거야.", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월에 이사했다. 작년에 만난 친구가 석 달 뒤에 결혼할 거야.", "2085-03-01..2085-03-31 month absolute none"),
    ])
    func sentencesKeepTheirOwnTimes(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 앞 문장이 지난 때여도 앞일을 읽을 때 뒤 문장의 계획은 지금에서 센다.
    @Test(arguments: [
        ("2085년 3월에 이사했다. 두 달 뒤에 결혼할 거야.", "2096-12-01..2096-12-31 month relative none"),
        ("2085년 3월에 이사했다. 작년에 만난 친구가 석 달 뒤에 결혼할 거야.", "2097-01-01..2097-01-31 month relative none"),
        ("2096년 10월 11일에 출국한다. 그 이틀 전에 짐을 쌌어. 사흘 뒤에 돌아올 거야", "2096-10-13..2096-10-13 exact relative none"),
    ])
    func aPlanInALaterSentenceIsCountedFromNow(_ sentence: String, _ expect: String) {
        #expect(reading(sentence, direction: .future) == expect, "\(sentence)")
    }

    /// 이름씨로 맺은 적바림도 일어난 일이다.
    @Test(arguments: [
        ("2085년 3월에 이사했다. 두 달 뒤 첫 휴가.", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 입대했다. 두 달 뒤 제대.", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 이사했다. 두 달 뒤 사고.", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 이사했다. 두 달 뒤 첫 외출.", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 이사했다. 두 달 뒤 신고.", "2085-05-01..2085-05-31 circa relative soft"),
    ])
    func headlinesAreDeeds(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 셀 자리가 아주 멀어도 찾는다 — 때를 말하지 않은 문장이 길게 이어져도 · 이름씨를 꾸미는 때가 열두 문장 뒤에 서도 같다.
    @Test func originsFarBackAreFound() {
        let plain = String(repeating: "날이 맑고 바람이 불었다. ", count: 60)
        #expect(reading("2085년 3월 5일에 출발했다. " + plain + "사흘 뒤에 도착했다.") == "2085-03-08..2085-03-08 exact relative soft")
        #expect(reading(plain + "2080년에 지은 집을 3년 전에 팔았다") == "2093-01-01..2093-12-31 year relative none")
        #expect(reading(plain + "2084년에 산 시계를 며칠 전에 잃어버렸다") == "ask:noExpression")
    }

    /// 한 문장이 아주 길어도 읽는 시간은 글 길이의 제곱이 아니다 — 길이가 여덟 배면 시간도 여덟 배 안팎이다(제곱이면 예순네 배).
    @Test(.timeLimit(.minutes(1)), arguments: [
        ("2085년 3월 5일에 결혼했고 사흘 뒤에 이사했으며 ", "며칠 전에 비가 왔고 ", "눈이 왔다."),
        ("2085년 3월 5일에 출발했다. ", "비가 오고 바람이 불었다. ", "사흘 뒤에 도착했다."),
        ("", "친구를 3년 만에 만났고 ", "눈이 왔다."),
        ("", "2085년 3월 5일에 출국했다. 사흘 뒤에 귀국할 거야. ", "눈이 왔다."),
        ("2085년 3월에 이사했다. ", "두 달 뒤에 갈 걸 그랬다. ", "눈이 왔다."),
        ("", "3월에 결혼 10주년을 준비했다. ", "눈이 왔다."),
        ("", "2085년에 구경했고 여름에 산책했고 ", "이사했고 두 달 뒤에 취직했다."),
    ])
    func longSentencesAreReadInTime(_ head: String, _ unit: String, _ tail: String) {
        let took = { (n: Int) -> Double in
            let start = spent()
            _ = reading(head + String(repeating: unit, count: n) + tail)
            return spent() - start
        }
        let limit = (0..<3).map { _ in took(120) }.min()! * 32
        #expect((0..<3).lazy.map { _ in took(960) }.contains { $0 < limit }, "120 마디의 32배(\(limit)초)를 넘는다")
    }

    /// 해 없는 때가 거듭 서는 긴 글도 작은 스택(512 KB — 뒤에서 도는 일의 스레드)에서 읽는다.
    @Test func aLongTextIsReadOnASmallStack() async {
        let days = (0..<120).map { "\($0 / 28 + 1)월 \($0 % 28 + 1)일에 쉬었다. " + String(repeating: "꽃과 나무를 오래 보며 걸었다. ", count: 12) }
        let text = days.joined() + "두 달 뒤에 취직했다."
        let found = await withCheckedContinuation { done in
            let thread = Thread { done.resume(returning: reading(text)) }
            thread.stackSize = 512 << 10
            thread.start()
        }
        #expect(found == "2096-07-01..2096-07-31 circa relative soft")
    }
}
