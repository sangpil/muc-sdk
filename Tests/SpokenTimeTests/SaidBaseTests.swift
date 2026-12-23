import Testing
@testable import SpokenTime

// 「N 뒤에」를 무엇에서 세는가 — 앞에 말한 때 · 지금 · 세지 않음. 기준 날은 `reading` 의 기본값 · 맥락 없음 · 날은 합성 값.
@Suite struct SaidBaseTests {
    /// 뒤가 일어난 일이면 앞에 말한 때에서 센다 — 뒤의 이름씨를 꾸미는 그림씨 · 사는 곳 · 아는 사람 · 토씨가 달라도 같다.
    @Test(arguments: [
        ("2085년 3월에 결혼식을 올렸고 두 달 뒤에 이사했다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 결혼식을 올렸는데 두 달 뒤에 이사했다", "2085-05-01..2085-05-31 circa relative soft"),
        ("작년에 결혼했고 두 달 뒤에 이사했다고 들었어", "2095-03-01..2096-02-29 circa relative soft"),
        ("작년에 결혼했고 두 달 뒤에 큰 집으로 이사했어", "2095-03-01..2096-02-29 circa relative soft"),
        ("작년에 결혼했고 두 달 뒤에 서울 집으로 이사했어", "2095-03-01..2096-02-29 circa relative soft"),
        ("작년에 결혼했고 두 달 뒤에 부산 바다를 보러 갔어", "2095-03-01..2096-02-29 circa relative soft"),
        ("작년에 결혼했고 두 달 뒤에 아는 언니가 이사 왔어", "2095-03-01..2096-02-29 circa relative soft"),
        ("작년에 결혼했고 두 달 뒤에 모르는 사람한테 전화가 왔어", "2095-03-01..2096-02-29 circa relative soft"),
        ("작년에 결혼했고 두 달 뒤에 갑자기 일을 그만뒀어", "2095-03-01..2096-02-29 circa relative soft"),
        ("작년에 결혼했고 두 달 뒤에 제일 친한 친구가 결혼했어", "2095-03-01..2096-02-29 circa relative soft"),
        ("작년에 결혼했고 두 달 뒤에 서울에서 온 친구를 만났어", "2095-03-01..2096-02-29 circa relative soft"),
        ("작년에 결혼했고 두 달 뒤에 남편 회사로 옮겼어", "2095-03-01..2096-02-29 circa relative soft"),
        ("작년에 결혼했고 두 달 뒤에 조용한 동네로 이사했어", "2095-03-01..2096-02-29 circa relative soft"),
        ("작년에 결혼했고 두 달 뒤에 새 차를 샀어", "2095-03-01..2096-02-29 circa relative soft"),
        ("작년에 결혼했고 두 달 뒤에 이사할 뻔했어", "2095-03-01..2096-02-29 circa relative soft"),
        ("3년 전에 이사했고 두 달 뒤에 취직했다", "2093-03-01..2094-02-28 circa relative soft"),
        ("90년대에 입원했다가 석 달 뒤에 퇴원했다", "2090-04-01..2100-03-31 period relative soft"),
        ("2085년 3월에 이사했는데 한 달 뒤에 간 곳이 좋았다", "2085-04-01..2085-04-30 circa relative soft"),
    ])
    func aDeedThatHappenedIsCountedFromTheSaidTime(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 앞 마디에 말한 때가 없으면 뒤가 무엇이든 답이 달라지지 않는다 — 앞 사건의 날을 묻거나 · 때를 내지 않거나 · 지금에서 센다.
    @Test(arguments: [
        ("이사했는데 두 달 뒤에 갈 걸 그랬어", "ask:needsAnchor:move"),
        ("일주일 뒤에 나온 결과가 좋았다", "2096-10-17..2096-10-17 exact relative none"),
        ("결혼했고 두 달 뒤에 이사하기로 했어", "ask:noExpression"),
        ("이직했는데 1년 뒤에 다시 옮길 줄은 몰랐어", "ask:noExpression"),
        ("두 달 뒤에 이사할 거라고 했어", "2096-12-01..2096-12-31 month relative none"),
        ("한 달 뒤에 갔으면 좋았을 텐데", "2096-11-01..2096-11-30 month relative none"),
        ("두 달 뒤에 본 걸 기억한다", "2096-12-01..2096-12-31 month relative none"),
        ("한 달 뒤에 간 곳", "2096-11-01..2096-11-30 month relative none"),
        ("한 달 뒤에 간 곳이 좋았다", "2096-11-01..2096-11-30 month relative none"),
        ("이사하기로 했고 실제로 두 달 뒤에 갔다", "2096-12-01..2096-12-31 month relative none"),
        ("그로부터 세 달 뒤에 이사했다", "ask:noExpression"),
        ("결혼하고 두 달 뒤에 이사했다", "ask:needsAnchor:wedding"),
        ("작년에 만난 친구와 결혼하고 세 달 뒤에 이사했다", "ask:needsAnchor:wedding"),
    ])
    func withoutASaidTimeTheTailChangesNothing(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 뒤가 일어나지 않은 일(계획 · 옮긴 말 · 생각 · 꾸밈말)이거나 센 수를 모르면 말한 때 그대로다.
    @Test(arguments: [
        "2085년 3월에 이사했는데 그때는 3년 뒤에 또 이사할 거라고 생각도 못 했어",
        "2085년 3월에 제주도에 갔는데 한 달 뒤에 갔으면 꽃이 폈을 거야",
        "2085년 3월에 가게를 열었는데 1년 뒤에 닫을 생각이었어",
        "2085년 3월에 계약했는데 2년 뒤에 만기라 다시 알아봐야 해",
        "2085년 3월에 여행 갔는데 며칠 뒤에 돌아왔어",
        "2085년 3월에 두 달 뒤에 태어날 아이 방을 꾸몄어",
        "2085년 3월에 이사한 집은 1년 뒤에 재개발된대",
        "2085년 3월에 적금을 들었어 3년 뒤에 타는 걸로",
        "2085년 3월에 발령을 받았고 1년 뒤에 돌아오기로 했어",
    ])
    func aDeedThatDidNotHappenKeepsTheSaidTime(_ sentence: String) {
        #expect(reading(sentence) == "2085-03-01..2085-03-31 month absolute none", "\(sentence)")
    }

    /// 길이(「동안」) · 구간(「A부터 B까지」) · 상한(「안에」) · 끝(「…뒤까지」)은 센 때가 아니다.
    @Test(arguments: [
        ("2080년 3월 20일부터 사흘 동안", "2080-03-20..2080-03-20 exact absolute none"),
        ("2080년 3월 5일로부터 3년 만에 돌아왔다", "2083-01-01..2083-12-31 circa relative soft"),
        ("2080년 3월 5일로부터 3년 안에 끝냈다", "2080-03-01..2083-03-31 period relative soft"),
        ("2080년 3월 5일로부터 두 달 뒤에 끝났다", "2080-05-01..2080-05-31 circa relative soft"),
        ("2080년 3월 20일부터 사흘 뒤까지 쉬었다", "2080-03-20..2080-03-23 month absolute none"),
        ("2080년 3월부터 5월까지 일했다", "2080-03-01..2080-05-31 year absolute none"),
        ("2080년 3월 20일부터 사흘 뒤에 끝났다", "2080-03-23..2080-03-23 exact relative none"),
        ("2085년 3월부터 두 달 동안 일했다", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월부터 5월까지 일했고 두 달 뒤에 이사했다", "2085-03-01..2085-05-31 year absolute none"),
    ])
    func lengthsAndRangesStay(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 뒤가 앞일이거나 지금을 가리키는 말이 있으면 지금에서 센다 · 때만 나란한 말은 세지 않는다.
    @Test(arguments: [
        ("작년에 만난 친구가 두 달 뒤에 결혼할 거야", "2096-12-01..2096-12-31 month relative none"),
        ("두 달 뒤에 이사할 거야", "2096-12-01..2096-12-31 month relative none"),
        ("작년에 결혼했고 두 달 뒤에 이사할 거야", "2096-12-01..2096-12-31 month relative none"),
        ("작년에 결혼했고 두 달 뒤에 이사해", "ask:noExpression"),
        ("오늘부터 사흘 뒤에 간다", "2096-10-13..2096-10-13 exact relative none"),
        ("오늘은 바쁘고 3일 뒤에 만나자", "2096-10-13..2096-10-13 exact relative none"),
        ("내일 말고 3일 뒤에 만난다", "2096-10-13..2096-10-13 exact relative none"),
        ("어제 먹고 3일 뒤에 먹는다", "2096-10-13..2096-10-13 exact relative none"),
        ("내일 이사하고 사흘 뒤에 출근해", "2096-10-14..2096-10-14 exact relative soft"),
        ("다음 달, 그리고 5년 뒤 유럽에 가고 싶어", "ask:conflict{2096-11-01..2096-11-30,2101-01-01..2101-12-31}"),
        ("작년 두 달 뒤", "2095-01-01..2095-12-31 year relative none"),
        ("2096년 3일 뒤", "2096-10-13..2096-10-13 exact relative none"),
        ("5월 3일 두 달 뒤", "2096-05-03..2096-05-03 exact absolute none"),
        ("지난주 금요일에 산 책을 3일 후배에게 줬다", "2096-10-05..2096-10-05 exact relative none"),
        ("술을 끊은 지 오늘로 1년째다", "2096-10-10..2096-10-10 exact relative none"),
        ("어제 몇 달 만에 부모님을 만났지", "2096-10-09..2096-10-09 exact relative none"),
    ])
    func comingDeedsAndBareTimesStay(_ sentence: String, _ expect: String) {
        #expect(told(sentence, context: .empty) == expect, "\(sentence)")
    }
}
