import Testing
@testable import SpokenTime

// 「A부터 N 뒤」 — 기준 시각(2096-10-10)이 아니라 A 에서 센다.
struct SinceStartTests {
    /// 끝을 말하는 풀이말 · 일 하나 · 앞일 — 모두 A 에서 센다.
    @Test(arguments: [
        ("2080년 3월 20일부터 사흘 뒤에 끝났다", "2080-03-23..2080-03-23 exact relative none"),
        ("2080년 3월 20일부터 일주일 뒤에 퇴원했다", "2080-03-27..2080-03-27 exact relative none"),
        ("2080년 3월 20일부터 두 달 뒤에 그만뒀다", "2080-05-01..2080-05-31 month relative none"),
        ("2080년부터 3년 뒤에 결혼했다", "2083-01-01..2083-12-31 year relative none"),
        ("2080년 3월부터 두 달 뒤에 이사했다", "2080-05-01..2080-05-31 month relative none"),
        ("내일부터 사흘 뒤에 시작해", "2096-10-14..2096-10-14 exact relative none"),
        ("다음 달부터 두 달 뒤에 이사할 거야", "2097-01-01..2097-01-31 month relative none"),
        ("지난주 금요일부터 사흘 뒤에 끝났다", "2096-10-08..2096-10-08 exact relative none"),
        ("작년 5월 2일부터 3일 뒤에 끝났다", "2095-05-05..2095-05-05 exact relative none"),
    ])
    func theDistanceIsCountedFromTheStart(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 「부터」 앞뒤의 토씨 · 시각 · 꾸밈 · 거리 뒤의 흐림 · 고름 · 물결 — 같은 셈이다.
    @Test(arguments: [
        ("2080년 3월 5일부터 약 두 달 뒤에 끝났다", "2080-05-01..2080-05-31 month relative none"),
        ("2080년 3월 5일부터 한 사흘 뒤에 끝났다", "2080-03-08..2080-03-08 exact relative none"),
        ("2080년 3월 5일부터 사흘 뒤쯤 끝났다", "2080-03-08..2080-03-08 exact relative soft"),
        ("2080년 3월 5일부터 사흘 뒤더라", "2080-03-08..2080-03-08 exact relative none"),
        ("2080년 3월 5일부터 사흘뒤퇴원했다", "2080-03-08..2080-03-08 exact relative none"),
        ("2080년 3월 5일에서부터 사흘 뒤에 끝났다", "2080-03-08..2080-03-08 exact relative none"),
        ("2080년 3월 5일부터 다시 사흘 뒤에 끝났다", "2080-03-08..2080-03-08 exact relative none"),
        ("2080년 3월 20일 아침 아홉 시부터 사흘 뒤에 끝났다", "2080-03-23..2080-03-23 exact relative none"),
        ("2080년 3월 20일 오전 9시 반부터 사흘 뒤에 끝났다", "2080-03-23..2080-03-23 exact relative none"),
        ("2080년 3월 5일부터 3~4일 뒤에 끝났다", "2080-03-09..2080-03-09 exact relative none"),
        ("2080년 3월 5일부터 사흘 뒤인가 나흘 뒤에 끝났다", "2080-03-08..2080-03-09 circa relative soft"),
    ])
    func wordsAroundTheDistanceDoNotChangeTheBase(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 시작이 달 · 해 · 토막까지만이면 그보다 곱게 내지 않는다 · 앞서 말한 해는 해 없는 시작이 잇는다.
    @Test(arguments: [
        ("2080년 3월부터 사흘 뒤에 끝났다", "2080-03-01..2080-03-31 month relative none"),
        ("2080년 3월 말부터 사흘 뒤에 끝났다", "2080-03-24..2080-04-03 circa relative soft"),
        ("2080년에 3월 5일부터 사흘 뒤에 끝났다", "2080-03-08..2080-03-08 exact relative none"),
        ("2080년 11월 20일부터 두 달 뒤 1월에 그만뒀다", "2081-01-01..2081-01-31 month relative none"),
        ("2080년부터 사흘 뒤 5월 행사를 준비했다", "2080-01-01..2080-12-31 year relative none"),
    ])
    func theAnswerIsNoFinerThanTheStart(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 시작이 오늘이거나 「부터」 앞에 때가 없으면 기준 시각에서 센다.
    @Test(arguments: [
        ("오늘부터 사흘 뒤에 간다", "2096-10-13..2096-10-13 exact relative none"),
        ("사흘 뒤에 끝난다", "2096-10-13..2096-10-13 exact relative none"),
    ])
    func theReferenceDayStaysTheBase(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 길이(「동안」)는 거리가 아니고, 「뒤 · 후」로 시작하는 다른 낱말은 이 셈이 아니다 · 「부터」에서 떨어진 거리는 앞에 말한 때에서 센다(흐림).
    @Test(arguments: [
        ("2080년 3월 20일부터 사흘 동안", "2080-03-20..2080-03-20 exact absolute none"),
        ("2080년 3월 20일부터 아팠고 사흘 뒤에 나았다", "2080-03-23..2080-03-23 exact relative soft"),
        ("2080년부터 3년 후임을 맡았다", "2080-01-01..2080-12-31 year absolute none"),
    ])
    func onlyADistanceRightAfterTheStartCounts(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 「로부터」 뒤는 앞 사건에서 세는 갈래가 읽는다 — 「만에 · 안에」도 그대로 읽힌다.
    @Test(arguments: [
        ("2080년 3월 5일로부터 3년 만에 돌아왔다", "2083-01-01..2083-12-31 circa relative soft"),
        ("2080년 3월 5일로부터 3년 안에 끝냈다", "2080-03-01..2083-03-31 period relative soft"),
        ("2080년 3월 5일로부터 두 달 뒤에 끝났다", "2080-05-01..2080-05-31 circa relative soft"),
    ])
    func theFormalParticleStaysWithEventCounting(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 낸 글은 시작 · 「부터」 · 거리다.
    @Test func thePhraseHoldsTheStartAndTheDistance() {
        guard case .span(let s) = SpokenReading.read("2080년 3월 20일부터 사흘 뒤에 끝났다", now: day("2096-10-10"), zone: zone) else {
            Issue.record("구간이 아니다")
            return
        }
        #expect(s.phrase == "2080년3월20일부터사흘뒤", "\(s.phrase)")
    }
}
