import Testing

// 센 때의 끝 — 낱말로 선 걸음 · 걸음 뒤에 붙은 좁힘 · 「만에」 · 「로부터」 · 이름씨에 딸린 「N년 전」. 날은 합성 값.

extension SaidBaseTests {
    /// 「다음 달 · 전해」는 낱말일 때만 걸음이다 — 다른 낱말의 앞 글자(「전해 줬다 · 다음 해법 · 다음 주인」)면 말한 때 그대로다.
    @Test(arguments: [
        ("2085년 3월에 이사했는데 친구가 소식을 전해 줬어", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월에 이사했는데 친구가 편지를 전해 왔다", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년에 이사했는데 전 해 본 적 없는 일이었어요", "2085-01-01..2085-12-31 year absolute none"),
        ("2085년 3월에 일본에 갔고 다음 해외여행은 미국이었다", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월 5일에 첫 문제를 풀었고 다음 해법을 발표했다", "2085-03-05..2085-03-05 exact absolute none"),
        ("2085년 3월에 이사했다. 다음 주인을 만났다", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월에 이사했다. 다음 날씨가 궁금했다", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월에 이사했다. 다음 달리기를 준비했다", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월에 이사했다. 다음 달력을 샀다", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월에 이사했다. 다음 주문을 넣었다", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년에 이사했는데 전해에 결혼했다", "2084-01-01..2084-12-31 circa relative soft"),
        ("2085년에 이사했는데 전 해에 결혼했다", "2084-01-01..2084-12-31 circa relative soft"),
        ("2085년 3월 5일에 이사했다. 다음날 아침에 비가 왔다", "2085-03-06..2085-03-06 exact relative soft"),
        ("2085년 3월 5일에 이사했다. 다음날인 6일에 비가 왔다", "2085-03-06..2085-03-06 exact relative soft"),
        ("2085년 3월 5일에 이사했는데 다음날부터 비가 왔다", "2085-03-06..2085-03-06 exact relative soft"),
        ("2085년 3월에 이사했다. 다다음 해에 취직했다", "2087-01-01..2087-12-31 circa relative soft"),
    ])
    func aStepIsAWordOfItsOwn(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 걸음 뒤에 말한 날 · 초 · 말 · 요일 · 철은 센 달 · 주 · 해를 그만큼 좁힌다 — 날 수(「3일간 · 3일 연속」)와 다른 낱말(「말 없이 · 초대를」)은 좁히지 않는다.
    @Test(arguments: [
        ("2085년 2월에 이사했는데 다음 달 초에 취직했다", "2085-03-01..2085-03-10 circa relative soft"),
        ("2085년 11월에 이사했는데 다음 달 말에 취직했다", "2085-12-21..2085-12-31 circa relative soft"),
        ("2085년 3월에 이사했고 다음 달 중순에 취직했다", "2085-04-11..2085-04-20 circa relative soft"),
        ("2085년 2월에 이사했고 다음 달 5일에 취직했다", "2085-03-05..2085-03-05 exact relative soft"),
        ("2085년 3월 5일에 이사했고 한 달 뒤 5일에 출근했다", "2085-04-05..2085-04-05 exact relative soft"),
        ("2085년 3월 5일에 이사했고 한 달 뒤인 4월 5일에 출근했다", "2085-04-05..2085-04-05 exact relative soft"),
        ("2085년 3월 5일에 계약했고 다음 주 금요일에 잔금을 치렀다", "2085-03-16..2085-03-16 exact relative soft"),
        ("2085년 3월 5일에 이사했고 2주 뒤 금요일에 출근했다", "2085-03-23..2085-03-23 exact relative soft"),
        ("2084년에 이사했고 이듬해 겨울에 결혼했다", "2085-12-01..2086-02-28 circa relative soft"),
        ("2085년에 이사했다. 이듬해 3월 5일에 취직했다", "2086-03-05..2086-03-05 exact relative soft"),
        ("2085년 3월에 이사했다. 다음 해 여름에 취직했다", "2086-06-01..2086-08-31 circa relative soft"),
        ("2085년 3월에 이사했고 다음 달 3일간 앓았다", "2085-04-01..2085-04-30 circa relative soft"),
        ("2085년 3월 5일에 이사했고 두 달 뒤 5일 동안 여행을 갔다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 이사했고 두 달 뒤 말없이 떠났다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 이사했고 두 달 뒤 초대를 받았다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년에 이사했고 이듬해 말을 샀다", "2086-01-01..2086-12-31 circa relative soft"),
        ("2085년 3월에 이사했다. 두 달 뒤에 말 없이 떠났다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 이사했고 두 달 뒤 말 타기를 배웠다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 이사했다. 두 달 뒤에 3일 연속 야근했다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 이사했고 다음 달 3일 가량 입원했다", "2085-04-01..2085-04-30 circa relative soft"),
        ("2085년 3월에 이사했고 다음 달 5일도 못 버티고 집을 나왔다", "2085-04-01..2085-04-30 circa relative soft"),
        ("2085년 3월 5일에 이사했다. 다음 주말에 짐을 정리했다", "2085-03-17..2085-03-18 circa relative soft"),
    ])
    func wordsAfterTheStepNarrowIt(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 「N 만에」 — 때와 같은 마디의 일 · 다시 만난 일 · 오랜만에 간 고향은 말한 때다. 앞 마디의 일에서 끝났거나 처음인 일은 그 때에서 센다.
    @Test(arguments: [
        ("2085년 3월에 3년 만에 고향에 내려갔다", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월, 드디어 2년 만에 고향에 갔다", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월에 서울에서 2년 만에 형을 만났다", "2085-03-01..2085-03-31 month absolute none"),
        ("작년 가을에 우리는 5년 만에 바다에 갔다", "2095-09-01..2095-11-30 circa relative+season soft"),
        ("2085년 3월에 이사했다. 3년 만에 고향에 내려갔다", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월에 가게를 열었고 2년 만에 가족을 봤다", "2085-03-01..2085-03-31 month absolute none"),
        ("2085년 3월에 가게를 열었어. 2년 만에 문을 닫았어", "2087-01-01..2087-12-31 circa relative soft"),
        ("2085년 3월에 가게를 열었어. 2년 만에 문을 닫았어. 다들 아쉬워하는 걸 봤어", "2087-01-01..2087-12-31 circa relative soft"),
        ("2085년 3월에 서울로 올라왔는데 2년 만에 자격시험을 봤다", "2087-01-01..2087-12-31 circa relative soft"),
        ("2085년 3월에 서울로 올라왔는데 2년 만에 지금 아내를 만났어", "2087-01-01..2087-12-31 circa relative soft"),
        ("2085년 3월에 가게를 열었고 2년 만에 처음 쉬었다", "2087-01-01..2087-12-31 circa relative soft"),
        ("2085년 3월에 유학을 떠났다. 3년 만에 고향에 돌아왔다", "2088-01-01..2088-12-31 circa relative soft"),
        ("2085년 3월에 회사를 그만뒀는데 두 달 만에 새 일을 찾았다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월 5일에 심었는데 열흘 만에 싹이 났다", "2085-03-15..2085-03-15 exact relative soft"),
        ("재작년에 이사했다. 1년 만에 처음 고향에 갔다", "2095-01-01..2095-12-31 circa relative soft"),
        ("2085년 3월에 이사했다. 두 달 만에 여행을 갔다", "2085-05-01..2085-05-31 circa relative soft"),
        ("2085년 3월에 다리를 다쳤는데 두 달 만에 산에 갔다", "2085-05-01..2085-05-31 circa relative soft"),
    ])
    func sinceTheLastTimeIsTheSaidTime(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 어제 · 오늘에서 세어 오늘 뒤가 되는 지난 일은 없다 — 낼 때가 없으니 후보 없이 묻는다. 「A로부터 N 뒤」에 일이 없으면 센 그대로다.
    @Test(arguments: [
        ("12월로부터 두 달 뒤에 이사했다", "ask:conflict"),
        ("2096년 10월 9일로부터 사흘 뒤에 끝났다", "ask:conflict"),
        ("어제로부터 사흘 뒤에 집을 팔았다", "ask:conflict"),
        ("어제로부터 사흘 뒤", "2096-10-12..2096-10-12 exact relative soft"),
        ("2096년 8월로부터 두 달 뒤에 이사했다", "2096-10-01..2096-10-31 circa relative soft"),
        ("어제부터 사흘 뒤에 이사했다", "ask:conflict"),
        ("오늘 이사했고 이틀 뒤에 짐을 풀었다", "ask:conflict:move"),
        ("어제 이사했고 오늘 짐을 풀었다. 이틀 뒤에 출근했다", "ask:conflict"),
    ])
    func aPastDeedCountedFromAStartIsNotAhead(_ sentence: String, _ expect: String) {
        #expect(told(sentence, context: .empty) == expect, "\(sentence)")
    }

    /// 「N년 전」이 이름씨에 딸리면(「3년 전 이야기 · 모델」) 말한 때가 답이고, 풀이말에 걸리면 그 거리가 답이다.
    @Test(arguments: [
        ("작년에 만난 친구에게 3년 전 이야기를 했다", "2095-01-01..2095-12-31 year relative none"),
        ("작년에 산 차를 3년 전 모델로 바꿨다", "2095-01-01..2095-12-31 year relative none"),
        ("작년에 만난 친구에게 3년 전 사진을 보여 줬다", "2095-01-01..2095-12-31 year relative none"),
        ("작년에 만난 친구와 며칠 전 일을 이야기했다", "2095-01-01..2095-12-31 year relative none"),
        ("2080년에 지은 집에서 3년 전 이사했다", "2093-01-01..2093-12-31 year relative none"),
        ("2080년에 산 차를 3년 전 친구에게 팔았다", "2093-01-01..2093-12-31 year relative none"),
        ("2080년에 지은 집을 팔았다. 3년 전 일이다", "2093-01-01..2093-12-31 year relative none"),
        ("2080년에 지은 가게에서 3년 전 일을 시작했다", "2093-01-01..2093-12-31 year relative none"),
    ])
    func aThingFromYearsAgoIsNotATime(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }
}
