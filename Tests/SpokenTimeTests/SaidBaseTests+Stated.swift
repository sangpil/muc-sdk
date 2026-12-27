import Testing
@testable import SpokenTime

// 무엇에서 세는지를 밝혀 말한 거리와, 밝히지 않은 지난 일의 거리. 기준 날은 `reading` 의 기본값 · 날은 합성 값.
extension SaidBaseTests {
    /// 「오늘로부터 · 오늘에서 · 오늘 기준으로 · 오늘 날짜로」는 「지금으로부터」와 같다 — 오늘이 그 일의 날이 아니다.
    @Test(arguments: [
        ("오늘로부터 한 달 전에 등대를 떠났다", "2096-09-01..2096-09-30 month relative none"),
        ("오늘로부터 10년 전에 섬에 닿았다", "2086-01-01..2086-12-31 year relative none"),
        ("오늘에서 딱 일 년 전에 돛을 올렸다", "2095-01-01..2095-12-31 year relative none"),
        ("오늘을 기준으로 세 해 전에 닻을 내렸다", "2093-01-01..2093-12-31 year relative none"),
        ("오늘 날짜로 딱 사흘 전에 그물을 걷었다", "2096-10-07..2096-10-07 exact relative none"),
        ("오늘로 딱 2년 전에 문을 열었다", "2094-01-01..2094-12-31 year relative none"),
        ("오늘부터 1년 전에 배를 샀다", "2095-01-01..2095-12-31 year relative none"),
        ("작년에 섬으로 갔고 오늘로부터 한 달 전에 돌아왔다", "2096-09-01..2096-09-30 month relative none"),
        ("오늘로부터 며칠 전에 배를 봤다", "ask:noExpression"),
    ])
    func todayAsTheStatedBase(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 앞일도 같다 · 그 거리까지의 구간은 오늘에서 시작한다.
    @Test(arguments: [
        ("오늘로부터 한 달 뒤에 등대에서 만나자", "2096-11-01..2096-11-30 month relative none"),
        ("오늘 기준으로 3년 뒤에 문을 열자", "2099-01-01..2099-12-31 year relative none"),
        ("오늘에서 딱 두 달 뒤에 닻을 올리자", "2096-12-01..2096-12-31 month relative none"),
        ("오늘로부터 사흘 뒤까지 배를 고친다", "2096-10-10..2096-10-13 month relative none"),
    ])
    func todayAsTheStatedBaseAhead(_ sentence: String, _ expect: String) {
        #expect(reading(sentence, direction: .future) == expect, "\(sentence)")
    }

    /// 다른 때를 밝혀 말했으면 그 때에서 센다 — 견준 날(「작년 오늘보다」)도 같고, 하루가 아닌 때와 견주거나 그 거리가 이름씨를 꾸미면 날을 모른다.
    @Test(arguments: [
        ("어제로부터 사흘 전에 그물을 고쳤다", "2096-10-06..2096-10-06 exact relative soft"),
        ("어제로부터 1년 전에 돛을 갈았다", "2095-01-01..2095-12-31 circa relative soft"),
        ("2085년 3월 5일에서 이틀 전에 배가 떠났다", "2085-03-03..2085-03-03 exact relative soft"),
        ("작년 오늘보다 사흘 뒤에 닻을 올렸다", "2095-10-13..2095-10-13 exact relative soft"),
        ("작년보다 사흘 뒤에 벚꽃이 피었다", "ask:noExpression"),
        ("어제로부터 1년 전에 산 등을 버렸다", "ask:noExpression"),
        ("어제로부터 며칠 뒤에 배를 봤다", "ask:noExpression"),
    ])
    func anotherStatedBase(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 표지가 셀 자리의 것이 아니면 그대로다 — 시작한 때 · 곳 · 이름씨를 꾸미는 거리.
    @Test(arguments: [
        ("오늘부터 1년 전 일기를 읽기 시작했다", "2096-10-10..2096-10-10 exact relative none"),
        ("오늘부터 1년 전에 산 책을 읽기 시작했다", "2096-10-10..2096-10-10 exact relative none"),
        ("오늘로 3년째 등대를 지킨다", "2096-10-10..2096-10-10 exact relative none"),
        ("포구에서 사흘 전에 헤어졌다", "2096-10-07..2096-10-07 exact relative none"),
        ("2085년 3월 5일에서부터 사흘 뒤에 끝났다", "2085-03-08..2085-03-08 exact relative none"),
    ])
    func aMarkOfSomethingElse(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 앞에 때도 기록의 사건도 말하지 않은 지난 일의 거리는 지금에서 센 앞날이 아니다 — 날을 내지 않는다.
    @Test(arguments: [
        "배를 샀는데 일주일 뒤에 팔았어", "그물을 고쳤다. 사흘 뒤에 또 찢어졌다", "예정일보다 사흘 뒤에 배가 들어왔다", "한 달 뒤 등대로 돌아왔다", "그 사흘 전에 배를 봤다", "두 달 뒤에 잃어버린 우산을 찾았다",
    ])
    func aDeedWithoutABaseHasNoDay(_ sentence: String) {
        #expect(reading(sentence) == "ask:noExpression", "\(sentence)")
    }

    /// 아직 오지 않은 때는 지금에서 센다 — 계획 · 옮긴 말 · 제 때를 지닌 지금 꼴의 마디 · 옮긴 끝 · 밝혀 말한 지금.
    @Test(arguments: [
        ("일주일 뒤에 배를 팔 거야", "2096-10-17..2096-10-17 exact relative none"),
        ("일주일 뒤에 섬으로 옮기기로 했어", "2096-10-17..2096-10-17 exact relative none"),
        ("일주일 뒤에 오라고 했다", "2096-10-17..2096-10-17 exact relative none"),
        ("일주일 뒤가 시험인데 공부를 하나도 못 했다", "2096-10-17..2096-10-17 exact relative none"),
        ("일주일 뒤에 시험을 보는데 공부를 안 했다", "2096-10-17..2096-10-17 exact relative none"),
        ("한 달 뒤로 잔치를 미뤘다", "2096-11-01..2096-11-30 month relative none"),
        ("지금부터 사흘 뒤에 떠나기로 했다", "2096-10-13..2096-10-13 exact relative none"),
    ])
    func whatIsStillToComeIsCountedFromNow(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 쉼표로 끊은 때는 뒤에 말한 일의 때다 — 제 사건에서 센 거리는 그 때에서 세지 않는다. 쉼표가 없거나 이음 꼴로 이은 두 일이면 앞의 일의 때에서 센다.
    @Test(arguments: [
        ("2080년 3월, 등대에 온 지 두 달 만에 떠났다", "2080-03-01..2080-03-31 month absolute none"),
        ("2080년 3월, 입사한 지 두 달 만에 그만뒀다", "2080-03-01..2080-03-31 month absolute none"),
        ("2080년 3월, 전역하기 두 달 전에 다리를 다쳤다", "2080-03-01..2080-03-31 month absolute none"),
        ("2080년 3월, 결혼 두 달 전에 배를 샀다", "2080-03-01..2080-03-31 month absolute none"),
        ("2080년 3월, 개업 후 두 달 만에 배를 탔다", "2080-03-01..2080-03-31 month absolute none"),
        ("2080년 3월 5일, 결혼 이틀 전에 반지를 잃어버렸다", "2080-03-05..2080-03-05 exact absolute none"),
        ("2080년 3월에 입사한 지 두 달 만에 그만뒀다", "2080-05-01..2080-05-31 circa relative soft"),
        ("2080년 3월, 결혼하고 두 달 뒤에 배를 샀다", "2080-05-01..2080-05-31 circa relative soft"),
        ("2080년 3월, 섬으로 떠났다. 떠난 지 두 달 만에 돌아왔다", "2080-05-01..2080-05-31 circa relative soft"),
    ])
    func aTimeBeforeACommaIsOfTheWholeDeed(_ sentence: String, _ expect: String) {
        #expect(reading(sentence) == expect, "\(sentence)")
    }

    /// 거리에 맞닿은 계절은 그 거리가 닿는 해의 것이다 — 다음에 오는 계절이 아니다.
    @Test(arguments: [
        ("4년 뒤 봄에 섬으로 간다", "2100-01-01..2100-12-31 circa relative soft"),
        ("두 해 뒤 여름에 배를 살 거야", "2098-01-01..2098-12-31 circa relative soft"),
        ("봄에 섬으로 간다", "2097-03-01..2097-05-31 circa relative+season soft"),
    ])
    func aSeasonAfterADistance(_ sentence: String, _ expect: String) {
        #expect(reading(sentence, direction: .future) == expect, "\(sentence)")
    }
}
