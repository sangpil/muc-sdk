import Foundation
import SpokenBase
import Testing
@testable import SpokenTime

// 남의 일 — 남을 가리키는 낱말 바로 뒤의 사건 · 학창 시절 · 나이 · 태어남은 내 날을 내지 않는다. 배우자 · 낳은 아이의 출산은 내 일이다.
// 기준 날 2096-10-10(수) · 시간대 UTC+9 고정 오프셋 · 생년월일 2070-05-10 · 날은 합성 값. 기대 글은 `CountedFromEventTests` 와 같은 꼴.

private let context = SpokenReading.Context(birth: day("2070-05-10"), anchors: [
    .init(key: "wedding", start: day("2094-05-20")), .init(key: "first-job", start: day("2086-03-02")),
    .init(key: "military-enlist", start: day("2081-04-15")), .init(key: "military-discharge", start: day("2082-10-14")),
    .init(key: "childbirth", start: day("2095-01-31")), .init(key: "retirement", start: day("2096-07-01")),
    .init(key: "move", start: day("2092-02-29")), .init(key: "university", start: day("2089-03-02"), end: day("2093-02-20")),
])

private func whose(_ sentence: String) -> String { told(sentence, context: context) }

@Suite struct OthersEventTests {
    @Test(arguments: [
        "아들이 결혼했을 때", "아들 결혼 때", "딸 결혼했을 때", "아빠 퇴직 때", "아버지가 퇴직했을 때", "아빠 은퇴하고 나서", "할머니 이사 전에",
        "조카 입대 후", "삼촌 결혼 때", "아들 군대 갔을 때", "아들 입대 때", "그녀가 결혼했을 때", "걔 입사 때", "할아버지 전역 후", "아들 첫 취업 때",
        "이모 결혼 때부터", "아들이 입사했을 때", "아내 입사 때", "남편이 퇴직한 뒤", "남편 입대 때", "아내가 퇴직한 때", "팀장님 퇴직 때", "너 결혼할 때",
        "동생이 결혼했을 때", "누나 결혼할 때", "형 결혼 무렵", "친구 결혼식 때",
        "아저씨 결혼할 때", "남친 입대 때", "애인이 입대했을 때", "원장님 퇴직 때", "이모부 퇴직 때", "처제 결혼식 때", "룸메 이사할 때",
    ])
    func othersEventsGiveNoDay(_ s: String) { #expect(whose(s) == "ask:noExpression", "\(s)") }

    /// 남의 태어남 · 학창 시절 · 나이 · 시험 — 내 생년에서 셈하지 않는다.
    @Test(arguments: [
        "삼촌 태어났을 때", "동생이 태어났을 때", "조카 태어났을 때", "손주 태어났을 때", "아빠 태어난 해", "막내 태어났을 때",
        "누나 초등학교 때", "아들 초등학교 때", "아들이 세 살 때", "동생이 스무 살 때", "아빠 서른 살 때", "아들 고등학교 졸업식 때", "누나 수능 때",
        "친구 환갑 때", "아빠 환갑 때", "딸 대학 때", "누나 대학교 때", "형 중2 때", "아들 어릴 때", "아이가 어릴 때", "형 학창시절",
        "우리 애 대학 때", "애 초등학교 때", "우리 애 세 살 때", "큰애 어릴 때", "둘째 애 유치원 때", "우리애 대학 때", "애들 어릴 때",
        "아이들 초등학교 때", "첫째 대학 때", "둘째 초등학교 때", "아들내미 대학 때", "자녀 대학 때", "우리 애 결혼했을 때", "누나의 결혼 때",
        "아들은 세 살 때 걸었다",
        "민성이 형 결혼했을 때", "지성 형 입대 때", "근데 너 결혼할 때", "내가 너 결혼할 때", "엄마가 너 태어났을 때",
        "동생은 대학 때 만난 여자친구와 결혼했다", "언니는 고등학교 때 사귄 사람과 헤어졌다", "친구 아내의 출산 때", "친구 아내 출산 때", "막내가 출산했을 때",
    ])
    func othersLifeGivesNoDay(_ s: String) { #expect(whose(s) == "ask:noExpression", "\(s)") }

    /// 내 일 — 배우자 · 낳은 아이의 출산 · 함께 한 일 · 내가 말한 나이.
    @Test(arguments: [
        ("아들이 태어났을 때", "2095-01-31..2095-01-31 exact lifeEvent soft"),
        ("아들 태어났을 때", "2095-01-31..2095-01-31 exact lifeEvent soft"),
        ("딸 낳았을 때", "2095-01-31..2095-01-31 exact lifeEvent soft"),
        ("아내가 출산했을 때", "2095-01-31..2095-01-31 exact lifeEvent soft"),
        ("아들 출산 때", "2095-01-31..2095-01-31 exact lifeEvent soft"),
        ("우리 애 태어났을 때", "2095-01-31..2095-01-31 exact lifeEvent soft"),
        ("첫째 태어났을 때", "2095-01-31..2095-01-31 exact lifeEvent soft"),
        ("결혼했을 때", "2094-05-20..2094-05-20 exact lifeEvent soft"),
        ("우리 결혼할 때", "2094-05-20..2094-05-20 exact lifeEvent soft"),
        ("아내랑 결혼했을 때", "2094-05-20..2094-05-20 exact lifeEvent soft"),
        ("남편 만나 결혼했을 때", "2094-05-20..2094-05-20 exact lifeEvent soft"),
        ("내가 입대했을 때", "2081-04-15..2081-04-15 exact lifeEvent soft"),
        ("친구랑 이사했을 때", "2092-02-29..2092-02-29 exact lifeEvent soft"),
        ("남동생이랑 이사할 때", "2092-02-29..2092-02-29 exact lifeEvent soft"),
        ("아버지랑 이사했을 때", "2092-02-29..2092-02-29 exact lifeEvent soft"),
        ("아빠 되고 나서", "ask:noExpression"),
        ("내가 세 살 때 동생이 태어났다", "2072-01-01..2073-12-31 period age soft"),
        ("동생이 태어난 건 내가 세 살 때", "2072-01-01..2073-12-31 period age soft"),
        ("동생이 태어났을 때 나는 세 살", "2072-01-01..2073-12-31 period age soft"),
        ("초등학교 때 친구", "2077-03-01..2083-02-28 period schoolStage soft"),
        ("친구들이랑 대학 때", "2089-03-01..2096-02-29 period schoolStage soft"),
        ("내가 태어났을 때", "2070-05-10..2070-05-10 exact lifeEvent none"),
        ("나의 결혼 때", "2094-05-20..2094-05-20 exact lifeEvent soft"),
        ("우리의 결혼 때", "2094-05-20..2094-05-20 exact lifeEvent soft"),
        ("저의 입대 때", "2081-04-15..2081-04-15 exact lifeEvent soft"),
        ("막내딸 낳았을 때", "2095-01-31..2095-01-31 exact lifeEvent soft"),
        ("캐나다로 건너가 결혼했을 때", "2094-05-20..2094-05-20 exact lifeEvent soft"),
        ("허락을 받아내 결혼했을 때", "2094-05-20..2094-05-20 exact lifeEvent soft"),
        ("아내는 대학 때 만났다", "2089-03-01..2096-02-29 period schoolStage soft"),
        ("아내는 대학 때 나를 만났다", "2089-03-01..2096-02-29 period schoolStage soft"),
        ("남편은 대학 때 저를 처음 만났다", "2089-03-01..2096-02-29 period schoolStage soft"),
        ("그 친구는 초등학교 때 만났다", "2077-03-01..2083-02-28 period schoolStage soft"),
        ("우리 아내의 출산 때", "2095-01-31..2095-01-31 exact lifeEvent soft"),
        ("우리 애 낳았을 때","2095-01-31..2095-01-31 exact lifeEvent soft"),
        ("연애하던 대학 때", "2089-03-01..2096-02-29 period schoolStage soft"),
        ("동생이 2090년에 결혼했을 때", "2090-01-01..2090-12-31 year absolute none"),
    ])
    func myOwnDay(_ s: String, _ expect: String) { #expect(whose(s) == expect, "\(s)") }

    /// 남을 가리키는 낱말은 함께 쓰는 사람 낱말과 이 읽개의 것 모두 같은 판정이다 — 그 사람의 사건은 날이 없고, 그 사람이 선 거리는 거리다.
    @Test func everyoneListedOwnsTheirOwnEvents() {
        let named = ["그녀", "걔", "얘", "쟤", "팀장", "부장", "과장", "선생"]
        let own = listed(Words.shared.patterns.othersPerson).filter { !PeopleWords.shared.kin.contains($0) && !named.contains($0) }
        let people = PeopleWords.shared.kin + named + own + ["너", "너희"]
        #expect(people.count > 40)
        for who in people {
            #expect(whose("\(who) 결혼할 때") == "ask:noExpression", "\(who)")
            #expect(whose("\(who) 퇴직 때") == "ask:noExpression", "\(who)")
            #expect(told("\(who) 일주 전에 수술했어", context: .empty) == "2096-10-03..2096-10-03 exact relative none", "\(who)")
        }
    }

    /// 사람 낱말로 끝나는 다른 말은 남이 아니다 — 읽개는 빈칸을 뺀 글의 끝에 선 낱말을 맞댄다. 배우자를 이르는 말의 출산도 내 일이다.
    @Test(arguments: [
        ("판매부 퇴직 때", "2096-07-01..2096-07-01 exact lifeEvent soft"),
        ("경제부 입사 때", "2086-03-02..2086-03-02 exact lifeEvent soft"),
        ("장애인 이사 때", "2092-02-29..2092-02-29 exact lifeEvent soft"),
        ("마누라 출산 때", "2095-01-31..2095-01-31 exact lifeEvent soft"),
        ("우리 가족 이사할 때", "2092-02-29..2092-02-29 exact lifeEvent soft"),
    ])
    func wordsThatOnlyEndLikeAPersonStayMine(_ s: String, _ expect: String) { #expect(whose(s) == expect, "\(s)") }

    /// 사건 낱말 뒤의 센 거리는 기록이 없으면 날을 짓지 않는다 — 낱말은 자원의 것 모두.
    @Test func noEventNounGivesADayWithoutARecord() {
        let nouns = listed(Words.shared.patterns.eventNoun)
        #expect(nouns.count > 20)
        for noun in nouns {
            let read = told("\(noun) 이후 두 달 뒤에 취직했다", context: .empty)
            #expect(read.hasPrefix("ask:"), "\(noun) → \(read)")
        }
    }
}
