import Foundation
import Testing
@testable import SpokenTime

// 글자가 비슷한 말 — 하지 않은 일과 일어난 일 · 맥락의 사건. 날은 합성 값.

extension SaidBaseTests {
    /// 계획 · 바람 · 옮긴 말 · 뉘우침의 거리는 버리고 말한 때를 낸다.
    @Test(arguments: [
        ("2085년 3월에 이사했는데 두 달 뒤에 만나자는 연락이 왔다", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월에 이사했는데 두 달 뒤에 떠나라는 통보를 받았다", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월에 이사했는데 두 달 뒤에 가게를 열 생각이었다", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월에 이사했는데 두 달 뒤에 비가 그치기를 바랐다", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월에 이사했는데 두 달 뒤에 이사하고 결혼한다고 했어", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월에 이사했는데 두 달 뒤에 떠나기로 가족과 합의했다", "2085-03-01..2085-03-31 month absolute none"),
        ("작년에 결혼했고 두 달 뒤에 유럽에 가기로 남편과 약속했어", "2095-01-01..2095-12-31 year relative none"),
        ("작년에 결혼했고 두 달 뒤에 유럽에 가기로 확정했어", "2095-01-01..2095-12-31 year relative none"),
        ("2085년 3월에 이사했는데 두 달 뒤에 팔 걸 그랬다", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월에 이사했는데 두 달 뒤에 할 걸 왜 지금 했을까", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월에 김장을 했는데 열흘 뒤에 할 걸 괜히 서둘렀어", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월에 이사했는데 두 달 뒤에 옮길 걸 하고 후회했다", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월에 이사하고 두 달 뒤에 결혼하고 떠날 걸 그랬다", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월에 이사했는데 두 달 뒤에 치르는 시험 때문에 바빴다", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월에 이사했는데 두 달 뒤에 돈을 갚아 달랬어", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월에 김장을 했는데 열흘 뒤에 할 걸 서둘렀어", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월에 이사했는데 두 달 뒤에 다시 오라는 말씀을 들었다", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월에 이사했는데 두 달 뒤에 놀러가자는 연락이 왔다", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월에 이사했는데 두 달 뒤에 새 차를 사자는 말이 나왔다", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월에 이사했는데 두 달 뒤에 배우는 내용이 더 재미있었어", "2085-03-01..2085-03-31 month absolute none"),
    ])
    func whatDidNotHappenKeepsTheSaidTime(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 글자만 비슷한 일어난 일은 센다 — 「남자는 · 바다는」은 옮긴 말이 아니고, 「경기를 · 아기를」은 바람이 아니며, 산 「먹을 걸」은 뉘우침이 아니며, 지금 꼴로 꾸민 것이 달라진 일(「배우는 아이가 늘었다」)은 그 때의 일이다.
    @Test(arguments: [
        ("2085년 3월에 이사했는데 두 달 뒤에 그 남자는 전화를 걸어왔다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 이사했는데 두 달 뒤에 바다는 생각보다 차가웠다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 이사했는데 두 달 뒤에 우리나라는 결정을 바꿨다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 이사했는데 두 달 뒤에 딸 생각에 울었다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 이사했는데 두 달 뒤에 아기를 바라보며 울었다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 이사했는데 두 달 뒤에 결승 경기를 기다렸다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 이사했는데 두 달 뒤에 담배에 다시 손댔어", "2085-05-01..2085-05-31 circa relative soft"),
        ("작년에 결혼했고 두 달 뒤에 우는 조카를 달랬어", "2095-03-01..2096-02-29 circa relative soft"),
        ("2085년 3월에 이사했는데 두 달 뒤에 먹을 걸 샀다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 이사했다. 두 달 뒤에 해야 할 걸 끝냈다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 이사했는데 두 달 뒤에 편지가 와서 돌아오라는 말을 전했다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 이사했는데 두 달 뒤에 전화가 왔고 이사한다는 소식을 들었다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 이사했는데 두 달 뒤에 퇴사하고 나서 괜히 했다고 후회했다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 이사하고 두 달 뒤에 결혼하고 나서 더 늦게 할 걸 그랬다고 후회했다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 이사했는데 두 달 뒤에 가르치는 일을 시작했다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 결혼했고 두 달 뒤 봄에 이사했다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 이사했는데 두 달 뒤에 배우는 아이가 늘었다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 이사했는데 두 달 뒤에 술 생각이 없어졌다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 이사했는데 두 달 뒤에 감기로 친구와 약속을 취소했다", "2085-05-01..2085-05-31 circa relative soft"),
    ])
    func deedsThatOnlyLookUndoneAreCounted(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 앞일을 읽을 때 계획의 거리는 지금에서 센다.
    @Test(arguments: [
        ("2085년 3월에 이사했는데 두 달 뒤에 차를 팔 생각 중이야", "2096-12-01..2096-12-31 month relative none"),
        ("2085년 3월에 이사했는데 두 달 뒤에 가게를 열 계획이 있어", "2096-12-01..2096-12-31 month relative none"),
        ("작년에 결혼했고 두 달 뒤에 유럽에 가기로 남편과 약속했어", "2096-12-01..2096-12-31 month relative none"),
    ])
    func plansAreCountedFromNowReadingAhead(_ sentence: String, _ expect: String) {
        #expect(reading(sentence, direction: .future) == expect, "\(sentence)")
    }

    /// 맥락의 첫 직장은 처음 들어간 회사다 — 다른 회사에 들어간 날은 기록에 없다.
    @Test func anotherWorkplaceIsNotTheFirstJob() {
        let job = SpokenReading.Context(birth: nil, anchors: [.init(key: "first-job", start: day("2085-03-04"))])
        #expect(told("회사에 들어가고 두 달 뒤에 이사했다", context: job) == "2085-05-01..2085-05-31 month lifeEvent none")
        for other in ["두 번째", "새", "다른"] { #expect(told(other + " 회사에 들어가고 두 달 뒤에 이사했다", context: job) == "ask:noExpression", "\(other)") }
    }

    /// 학교의 처음과 끝은 이름을 다 말했을 때만 생년에서 센다 — 「그리고 · 미국」의 끝 글자(고 · 국)가 뒤의 학교와 이어져 이름이 되지 않는다.
    @Test func schoolNamesAreWholeWords() {
        let born = SpokenReading.Context(birth: day("2060-05-05"))
        #expect(told("고등학교를 졸업하고 석 달 뒤에 취직했다", context: born) == "2079-05-01..2079-05-31 circa lifeEvent soft")
        #expect(told("초교를 졸업하고 두 달 뒤에 이사했다", context: born) == "2073-04-01..2073-04-30 circa lifeEvent soft")
        for name in ["그리고", "미국", "중국"] { #expect(told(name + " 학교를 졸업하고 석 달 뒤에 취직했다", context: born) == "ask:noExpression", "\(name)") }
    }

    /// 미리 챙긴 돌은 그 해가 아니다.
    @Test func preparingForAnAnniversaryIsNotTheAnniversary() {
        let wed = SpokenReading.Context(birth: nil, anchors: [.init(key: "wedding", start: day("2084-05-19"))])
        #expect(told("결혼 10주년에 여행을 갔다", context: wed) == "2094-01-01..2094-12-31 year lifeEvent none")
        #expect(told("결혼 10주년을 준비했다", context: wed) == "ask:noExpression")
        #expect(told("결혼 10주년 선물을 미리 샀다", context: wed) == "ask:noExpression")
        for past in ["결혼 10주년을 맞아 오래 계획했던 여행을 갔다", "결혼 10주년이 되는 날 미리 기차표를 샀다", "결혼 10주년 여행을 갔다. 미리 예약하길 잘했어"] {
            #expect(told(past, context: wed) == "2094-01-01..2094-12-31 year lifeEvent none", "\(past)")
        }
    }

    /// 나이 · 학년도 가장 가까운 때면 셀 자리다 — 이름씨를 꾸미면 아니고, 생년을 모르면 앞에 말한 때 그대로다. 생년에서 센 날이 오늘 뒤인 지난 일은 묻는다.
    @Test func agesAfterACalendarTime() {
        let born = SpokenReading.Context(birth: day("2050-05-05"))
        #expect(told("2060년 3월에 소풍을 갔다. 고3 때 기타를 배웠다. 두 달 뒤에 연주했다", context: born) == "2068-05-01..2069-04-30 circa relative soft")
        #expect(told("2060년 3월에 이사했고 고3 때 기타를 배웠고 두 달 뒤에 연주했다", context: born) == "2068-05-01..2069-04-30 circa relative soft")
        #expect(told("2060년 3월에 소풍을 갔다. 고3 때 기타를 배웠다. 두 달 뒤에 연주했다", context: .empty) == "2060-03-01..2060-03-31 month absolute none")
        #expect(told("2085년 3월에 모임에 갔다. 스무 살에 헤어진 친구를 거기서 만났다. 두 달 뒤에 또 만났다", context: born) == "2085-05-01..2085-05-31 circa relative soft")
        #expect(told("고3 때 기타를 배웠다. 두 달 뒤에 연주했다", context: born) == "2068-05-01..2069-04-30 circa relative soft")
        #expect(told("40살에 결혼한 지 2년 만에 이사했다", context: .init(birth: day("2080-01-01"))) == "ask:conflict:wedding")
        #expect(told("서른 살에 이사했다. 다음 달에 병원에 갔다", context: .init(birth: day("2078-07-08"))) == "ask:conflict")
    }
}
