import Foundation
import Testing
import SpokenBase
@testable import SpokenTime

// 말한 때 읽기 — 날 하나 · 두 자리 해 · 연대 · 범위 · 지난 꼴 · 되풀이.

extension SpokenReadingTests {
    /// 구간 읽기(빈 맥락)의 저장 꼴 「YYYY-MM-DD 정밀도」 · 구간이 아니면 nil.
    func stored(_ s: String, now: Date, _ direction: SpokenReading.Direction) -> String? {
        guard case .span(let r) = SpokenReading.read(s, now: now, zone: zone, direction: direction) else { return nil }
        return "\(text(r.anchor)) \(r.precision.rawValue)"
    }

    /// 두 자리 해 · 연대가 해를 정하는 날 하나 — 해 = year · 쯤 · 계절 = circa · 달 = month · 날 = exact · 달의 때 = circa · 연대 = period(구간 첫 날).
    /// 함께 말한 달 · 계절은 그 해 안이다(기준 해로 채우지 않는다). 앞일도 구간 읽기와 같은 셈.
    @Test(arguments: [
        ("87년에 도자기를 배웠다", SpokenReading.Direction.past, "1987-01-01 year"),
        ("93년쯤 텃밭을 일궜다", .past, "1993-01-01 circa"),
        ("88년 가을에 감나무를 심었다", .past, "1988-09-01 circa"),
        ("91년 겨울에 연못이 얼었다", .past, "1991-12-01 circa"),
        ("73년 6월에 울타리를 세웠다", .past, "1973-06-01 month"),
        ("73년 6월 9일에 울타리를 세웠다", .past, "1973-06-09 exact"),
        ("73년 6월 말에 울타리를 세웠다", .past, "1973-06-21 circa"),
        ("45년에 정원을 넓혔다", .past, "1945-01-01 year"),                 // 기준 해보다 뒤면 앞 세기
        ("80년대에 온실을 지었다", .past, "1980-01-01 period"),
        ("80년대 말에 온실을 지었다", .past, "1987-01-01 period"),
        ("2050년대 초반에 온실을 지었다", .past, "2050-01-01 period"),      // 네 자리 연대도 연대
        ("45년에 정원을 넓히고 싶다", .future, "2045-01-01 year"),
        ("45년 봄에 정원을 넓히고 싶다", .future, "2045-03-01 circa"),
        ("52년 4월에 정원을 넓히고 싶다", .future, "2052-04-01 month"),
        ("40년대에 정원을 넓히고 싶다", .future, "2040-01-01 period"),       // 끝나지 않은 가장 가까운 연대
        ("30년대에 정원을 넓히고 싶다", .future, "2130-01-01 period"),
    ])
    func dayFromShortYear(_ s: String, _ direction: SpokenReading.Direction, _ expect: String) {
        let now = day("2040-10-10")
        let d = SpokenReading.day(s, now: now, zone: zone, direction: direction)
        #expect((d.map { "\($0.text) \($0.precision.rawValue)" } ?? "nil") == expect, "\(s) · \(direction)")
        #expect(d.map { "\($0.text) \($0.precision.rawValue)" } == stored(s, now: now, direction), "\(s) · 구간 읽기와 같은 답")
    }

    /// 두 자리 해의 달 · 날 · 계절을 기준 해로 채우지 않는다(지난 일 · 앞일) · 해와 달 사이의 「의 · 쉼표 · 도」는 그 해의 달 · 「인가」는 해를 흐리게 말한 것(circa).
    @Test func shortYearIsNotThisYear() {
        let now = day("2040-10-10")
        for (s, dir) in [("73년 3월에 우물을 팠다", SpokenReading.Direction.past), ("73년 3월 2일에 우물을 팠다", .past), ("73년 여름에 우물을 팠다", .past),
                         ("52년 여름에 우물을 파고 싶다", .future), ("52년 3월에 우물을 파고 싶다", .future)] {
            let d = SpokenReading.day(s, now: now, zone: zone, direction: dir)
            #expect(d != nil, "\(s)")
            #expect(d.map { $0.year != 2040 && $0.year != 2041 } == true, "\(s) · \(dir) — 기준 해 · 다음 해로 채우지 않는다")
        }
        for s in ["73년의 3월에 우물을 팠다", "73년, 3월에 우물을 팠다", "73년도 3월에 우물을 팠다", "1973년도 3월에 우물을 팠다", "1973년의 3월에 우물을 팠다"] {
            #expect(SpokenReading.day(s, now: now, zone: zone).map { "\($0.text) \($0.precision.rawValue)" } == "1973-03-01 month", "\(s)")
            #expect(said(s) == "1973-03-01..1973-03-31 month absolute none", "\(s)")
        }
        #expect(said("1973년, 3월 2일에 우물을 팠다") == "1973-03-02..1973-03-02 exact absolute none")
        #expect(said("73년인가 3월에 우물을 팠다") == "1973-03-01..1973-03-31 circa absolute soft")
        #expect(SpokenReading.day("73년인가 3월에 우물을 팠다", now: now, zone: zone).map { "\($0.text) \($0.precision.rawValue)" } == "1973-03-01 circa")
        #expect(said("73년도에 우물을 팠다") == "1973-01-01..1973-12-31 year absolute none")   // 「도」 뒤가 때 표지면 그 해
        // 네 자리 해 · 해 없는 달은 그대로
        #expect(SpokenReading.day("1973년 3월에 우물을 팠다", now: now, zone: zone).map { "\($0.text) \($0.precision.rawValue)" } == "1973-03-01 month")
        #expect(SpokenReading.day("3월에 우물을 팠다", now: now, zone: zone).map { "\($0.text) \($0.precision.rawValue)" } == "2040-03-01 month")
        // 날 단위 상대 표현은 그대로 때다
        #expect(SpokenReading.day("어제 73년 사진을 정리했다", now: now, zone: zone).map { "\($0.text) \($0.precision.rawValue)" } == "2040-10-09 exact")
        // 되풀이는 말한 시작
        #expect(SpokenReading.day("73년 3월부터 매달 5일에 우물을 살폈다", now: now, zone: zone).map { "\($0.text) \($0.precision.rawValue)" } == "1973-03-05 exact")
    }

    /// 「A부터 B까지」 — 날 하나는 A 의 제 꼴 · 끝은 B 의 제 꼴(두 자리 · 네 자리 해가 같은 답 · 구간 전체 꼴로 끌어오지 않는다) · 연대 끝은 그 연대 첫 날.
    @Test func rangeOwnEnds() {
        let now = day("2040-10-10")
        let f = { (d: SpokenReading.Day?) in d.map { "\($0.text) \($0.precision.rawValue)" } ?? "nil" }
        for s in ["1973년 3월부터 6월까지 울타리를 고쳤다", "73년 3월부터 6월까지 울타리를 고쳤다"] {
            let a = SpokenReading.day(s, now: now, zone: zone)
            #expect(f(a) == "1973-03-01 month", "\(s)")
            #expect(f(SpokenReading.end(s, start: a, now: now, zone: zone)) == "1973-06-01 month", "\(s)")
            #expect(said(s) == "1973-03-01..1973-06-30 year absolute none", "\(s) · 구간은 구간 꼴")
        }
        let y = "73년부터 75년까지 울타리를 고쳤다"
        let ys = SpokenReading.day(y, now: now, zone: zone)
        #expect(f(ys) == "1973-01-01 year")
        #expect(f(SpokenReading.end(y, start: ys, now: now, zone: zone)) == "1975-01-01 year")
        let d = "80년대부터 2050년대까지 온실을 가꿨다"
        let ds = SpokenReading.day(d, now: now, zone: zone)
        #expect(f(ds) == "1980-01-01 period")
        #expect(f(SpokenReading.end(d, start: ds, now: now, zone: zone)) == "2050-01-01 period")
    }

    /// 연대는 문장의 다른 때 표현(날 단위 상대 · 해 · 달)에 진다 — 「80년대 노래」는 노래를 꾸민다 · 홀로 선 연대는 그대로.
    /// 「N년에 한 번 · 두 번」은 빈도(되풀이)지 해가 아니다. 두 손이 같은 답.
    @Test func decadeYieldsAndFrequency() {
        let now = day("2040-10-10")
        let f = { (s: String) in SpokenReading.day(s, now: now, zone: zone).map { "\($0.text) \($0.precision.rawValue)" } ?? "nil" }
        #expect(said("어제 80년대 노래를 틀었다") == "2040-10-09..2040-10-09 exact relative none")
        #expect(f("어제 80년대 노래를 틀었다") == "2040-10-09 exact")
        #expect(said("2031년에 80년대 영화를 봤다") == "2031-01-01..2031-12-31 year absolute none")
        #expect(f("2031년에 80년대 영화를 봤다") == "2031-01-01 year")
        #expect(said("지난 5월에 80년대 음반을 샀다") == "2040-05-01..2040-05-31 month absolute none")
        #expect(said("80년대에 온실을 지었다") == "1980-01-01..1989-12-31 period absolute soft")
        #expect(said("80년대 노래를 좋아한다") == "1980-01-01..1989-12-31 period absolute soft")
        for s in ["10년에 한 번 대나무 꽃이 핀다", "4년에 두 번 연못을 비운다", "100년에 한 번 오는 혜성", "76년에 한 번 오는 혜성을 봤다", "10년마다 연못을 비웠다"] {
            #expect(said(s) == "recurring", "\(s)")
            #expect(f(s) == "nil", "\(s)")
        }
        // 뒤의 풀이말이 지난 꼴이면 그 해에 한 번 — 빈도가 아니다(두 자리 · 네 자리 같은 셈)
        for (s, y) in [("73년에 한 번 가 봤다", "1973"), ("40년에 한 번 온실에 갔었다", "2040"), ("73년에 두 번 연못을 비웠다", "1973")] {
            #expect(said(s) == "\(y)-01-01..\(y)-12-31 year absolute none", "\(s)")
            #expect(f(s) == "\(y)-01-01 year", "\(s)")
        }
        #expect(said("2031년에 10년에 한 번 피는 꽃을 봤다") == "2031-01-01..2031-12-31 year absolute none")   // 빈도 밖의 때는 그대로
        // 네 자리 해는 빈도가 아니다 · 「번째」는 차례지 빈도가 아니다 — 그 해
        for (s, y) in [("2031년에 한 번 온실에 갔다", "2031"), ("2031년에 두 번 연못을 비웠다", "2031"), ("2031년에 두 번째 온실을 지었다", "2031"),
                       ("73년에 두 번째 온실을 지었다", "1973")] {
            #expect(said(s) == "\(y)-01-01..\(y)-12-31 year absolute none", "\(s)")
            #expect(f(s) == "\(y)-01-01 year", "\(s)")
        }
        // 지난 꼴이 아니어도 네 자리 해 · 「번째」는 해다(앞일)
        for (s, y) in [("2045년에 한 번 온실에 가 보고 싶다", "2045"), ("45년에 두 번째 온실을 지을 거다", "2045")] {
            #expect(said(s, direction: .future) == "\(y)-01-01..\(y)-12-31 year absolute none", "\(s)")
        }
        // 연대는 최근에 진다 · 해 없는 달 · 계절에는 지지 않는다(기준 해로 채우지 않는다)
        #expect(said("요즘 80년대 노래를 자주 튼다") == "2039-10-10..2040-10-10 period relative soft")
        #expect(f("요즘 80년대 노래를 자주 튼다") == "2039-10-10 period")
        #expect(said("80년대 초반에 살던 골목이 요즘 자꾸 떠오른다") == "1980-01-01..1983-12-31 period absolute soft")   // 때 토씨가 붙은 연대는 사건의 때
        #expect(said("80년대 어느 5월에 이사했다") == "1980-01-01..1989-12-31 period absolute soft")
        #expect(f("80년대 어느 5월에 이사했다") == "1980-01-01 period")
        #expect(SpokenReading.day("30년대 여름에 떠나고 싶다", now: now, zone: zone, direction: .future).map { "\($0.text) \($0.precision.rawValue)" } == "2130-01-01 period")
    }

    /// 햇수는 해 · 연대가 아니다 — 「N년 대장정」 · 「N년도 넘 · 더」 · 「N년에 걸쳐」 · 「N년 동안」 · 띄우지 않은 「N년대장정」. 연대 꼴은 빈칸 있는 원문에서 때 표지와 함께만.
    @Test func yearCountsAreNotYears() {
        let now = day("2040-10-10")
        let none = "ask:noExpression"
        for s in ["30년 대장정으로 온실을 지었다", "30년대장정으로 온실을 지었다", "온실을 지은 지 20년도 넘었다", "온실을 지은 지 20년도 더 됐다",
                  "빚을 15년에 걸쳐 갚았다", "20년 동안 텃밭을 가꿨다", "온실을 지은 지 20년도 됐다", "온실을 지은 지 10년도 안 됐다",
                  "온실을 지은 지 20년도 훨씬 넘었다", "30년에 가까운 세월을 보냈다", "20년에 이르는 세월을 보냈다"] {
            #expect(said(s) == none, "\(s)")
            #expect(SpokenReading.day(s, now: now, zone: zone) == nil, "\(s)")
        }
        #expect(said("작년에 30년 대장정을 시작했다") == "2039-01-01..2039-12-31 year relative none")
    }

    /// 흐림 「인가」는 해 수에 붙은 「…년인가」만(두 자리 · 네 자리 · 빈칸 없이) — 띄어 쓴 「인가」는 이름씨(허가)라 흐림이 아니다 · 해 낱말 · 달에 붙어도 흐림이 아니다.
    /// 띄어 써도 해 수와 달 · 계절 사이의 「인가」는 흐림 — 그 해의 달 · 계절(두 자리 · 네 자리 같은 답).
    @Test func spacedIngaIsNotVague() {
        let now = day("2040-10-10")
        let f = { (s: String) in SpokenReading.day(s, now: now, zone: zone).map { "\($0.text) \($0.precision.rawValue)" } ?? "nil" }
        for (s, y) in [("지난해 인가 서류가 나왔다", "2039"), ("재작년 인가 심사를 마쳤다", "2038"), ("작년인가 온실을 지었다", "2039")] {
            #expect(said(s) == "\(y)-01-01..\(y)-12-31 year relative none", "\(s)")
            #expect(f(s) == "\(y)-01-01 year", "\(s)")
        }
        #expect(said("5월인가 온실을 지었다") == "2040-05-01..2040-05-31 month absolute none")
        for s in ["61년인가 5월에 온실을 지었다", "1961년인가 5월에 온실을 지었다", "61년 인가 5월에 온실을 지었다", "1961년 인가 5월에 온실을 지었다"] {
            #expect(said(s) == "1961-05-01..1961-05-31 circa absolute soft", "\(s)")
            #expect(f(s) == "1961-05-01 circa", "\(s)")
        }
        #expect(said("61년 인가 가을에 온실을 지었다") == "1961-09-01..1961-11-30 circa absolute+season soft")
    }

    /// 「N년에 한 번」 뒤의 지난 꼴은 낱말 목록이 아니라 꼴 — 과거 선어말(받침 ㅆ — 있 · 겠 밖)이나 「-ㄴ 적」이면 그 해에 한 번.
    /// 앞에 꾸밈 · 이음(는 · 는데 · 지만 · 면서) · 지난 버릇(어간에 붙은 「곤 하다」 · 「번씩」)이 서면 거기서 끊는다 — 빈도(되풀이). 지금 · 앞일 꼴도 빈도.
    /// 빈도 바로 뒤가 「-던」 + 이름씨면 빈도는 이름씨를 꾸민 것 — 둘레에 때가 없으면 때 없음. 받침 ㄴ · ㄹ 관형 · 「는」은 이름씨 · 토씨와 꼴로 갈리지 않아 꾸밈으로 보지 않는다.
    @Test func pastTenseByForm() {
        let now = day("2040-10-10")
        let f = { (s: String) in SpokenReading.day(s, now: now, zone: zone).map { "\($0.text) \($0.precision.rawValue)" } ?? "nil" }
        for (s, y) in [("61년에 한 번 탈춤을 췄다", "1961"), ("67년에 한 번 등불을 껐다", "1967"), ("61년에 한 번 소원을 이뤘다", "1961"),
                       ("67년에 한 번 은반지를 꼈다", "1967"), ("61년에 한 번 담요를 갰다", "1961"), ("67년에 한 번 헛간을 없앴다", "1967"),
                       ("61년에 두 번 돛을 맸다", "1961"), ("67년에 한 번 그 섬에 가 본 적 있다", "1967"), ("61년에 한 번 등대에 들른 적이 있다", "1961"),
                       // 거르는 쪽 이웃 — 문장 가운데 「씩」 · 「피곤」 · 런던의 「던」은 끊지 않는다
                       ("67년에 한 번 다 같이 천 원씩 냈다", "1967"), ("67년에 한 번 조금씩 걸어 올라갔다", "1967"),
                       ("67년에 한 번 너무 피곤해서 쓰러졌다", "1967"), ("67년에 한 번 런던 갔다", "1967"),
                       // 받침 ㄴ · ㄹ 로 끝난 이름씨 · 대이름씨 토씨 「는」은 꾸밈도 끊음도 아니다
                       ("67년에 한 번 큰 산 너머로 이사했다", "1967"), ("67년에 한 번 저녁 반찬 일로 다퉜다", "1967"),
                       ("67년에 한 번 우리는 등대까지 걸었다", "1967"), ("67년에 한 번 런던 거리를 걸었다", "1967"), ("67년에 한 번 들른 찻집에 또 들렀다", "1967")] {
            #expect(said(s) == "\(y)-01-01..\(y)-12-31 year absolute none", "\(s)")
            #expect(f(s) == "\(y)-01-01 year", "\(s)")
        }
        for s in ["67년에 한 번 바닷가에 들르곤 했다", "67년에 한 번 바닷가에 들르곤했다", "67년에 한 번씩 바닷가에 들렀다", "67년에 한 번 바닷가를 걷는 편이다",
                  "6년에 한 번 우물을 판다", "6년에 한 번 바닷가에 들르곤 한다", "6년에 한 번 바닷가를 걷겠다", "6년에 한 번 섬에 갈 수 있다",
                  "60년에 한 번 인적이 드문 섬에 간다", "67년에 한 번 정말 재밌어"] {
            #expect(said(s) == "recurring", "\(s)")
            #expect(f(s) == "nil", "\(s)")
        }
        for s in ["67년에 한 번 서던 오일장에 들렀다", "50년에 한 번 피던 꽃을 봤다", "67년에 한 번 들렀던 찻집에 또 들렀다"] {
            #expect(said(s) == "ask:noExpression", "\(s)")
            #expect(f(s) == "nil", "\(s)")
        }
        #expect(said("2031년에 67년에 한 번 서던 오일장에 들렀다") == "2031-01-01..2031-12-31 year absolute none")   // 둘레의 때는 그대로
    }

    /// 되풀이 낱말은 문장의 끝 풀이말 마디에 걸릴 때만 문장 때를 되풀이로 바꾼다.
    /// 꾸미는 마디(「-던」 · 「-는」 + 이름씨)의 되풀이는 이름씨를 꾸밀 뿐 — 문장 때는 나머지에서(그 마디 안의 때 낱말도 가린다 · 「-는」은 날이 선 때가 따로 있을 때만).
    /// 여러 문장이면 되풀이는 제 문장의 일 — 다른 문장에 구간이 서면 그 구간 · 없으면 되풀이. 끝 풀이말 마디의 되풀이는 그대로.
    @Test func recurringBindsOnlyTheMainClause() {
        let now = day("2040-10-10")
        let f = { (s: String) in SpokenReading.day(s, now: now, zone: zone).map { "\($0.text) \($0.precision.rawValue)" } ?? "nil" }
        // 꾸미는 마디 — 나머지의 때
        for (s, w) in [("그저께 매주 들르던 꽃집에 들렀다", "2040-10-08..2040-10-08 exact relative none"),
                       ("그저께 매주 들르는 꽃집에 들렀다", "2040-10-08..2040-10-08 exact relative none"),
                       ("1987년에 날마다 오르던 언덕을 깎았다", "1987-01-01..1987-12-31 year absolute none"),
                       ("매주 목요일에 가던 서점이 지난달에 닫았다", "2040-09-01..2040-09-30 month relative none"),
                       ("석 달째 매주 가던 모임에 그저께 빠졌다", "2040-10-08..2040-10-08 exact relative none"),
                       ("그저께 매일 아침 일찍 열던 빵집이 쉬었다", "2040-10-08..2040-10-08 exact relative none")] {
            #expect(said(s) == w, "\(s)")
            #expect(f(s) == String(w.prefix(10)) + " " + w.split(separator: " ")[1], "\(s)")
        }
        #expect(said("비 올 때마다 걷던 둑길이 사라졌다") == "ask:noExpression")   // 다른 때가 없으면 때 없음
        #expect(said("매년 4월에 열던 장터가 사라졌다") == "ask:noExpression")   // 꾸미는 마디 안의 달도 문장 때가 아니다
        // 여러 문장 — 다른 문장의 구간
        #expect(said("그저께 삼촌을 만났다. 삼촌은 매일 낚시를 한다") == "2040-10-08..2040-10-08 exact relative none")
        #expect(said("삼촌은 날마다 낚시를 한다! 1987년에 시작했다") == "1987-01-01..1987-12-31 year absolute none")
        #expect(f("그저께 삼촌을 만났다. 삼촌은 매일 낚시를 한다") == "2040-10-08 exact")
        // 끝 풀이말 마디 · 날이 선 때가 없는 무른 꾸밈 · 매인 이름씨 · 꼴이 겹치는 이웃(받침 ㄴ 이름씨 · 대이름씨 토씨 · 런던 · 소수점) — 되풀이 그대로
        for s in ["매일 저녁 줄넘기를 한다", "비 올 때마다 둑길을 걸었다", "삼촌은 매주 낚시를 간다", "삼촌을 만났다. 삼촌은 매일 낚시를 한다",
                  "매주 들르는 꽃집이 문을 닫았다", "매일 줄넘기를 했던 것 같다", "1987년에 매일 하는 중이었다", "1987년에 매일 걷는 편이었다", "1987년에 매일 돈을 모았다",
                  "1987년에 매일 나는 둑길을 걸었다", "1987년에 매일 런던 거리를 걸었다", "그저께 2.5 킬로를 매일 걸었다"] {
            #expect(said(s) == "recurring", "\(s)")
            #expect(f(s) == "nil", "\(s)")
        }
        #expect(said("그저께부터 매일 줄넘기를 한다") == "2040-10-08..2040-10-08 exact relative none")   // 말한 시작은 그대로
    }

    /// 되풀이 마디 가름의 둘레 — 마디는 앞에 붙은 수 · 해 없는 달 · 날 · 계절까지 · 사이 낱말이 마디 밖이면(임자말 · 토씨 은 · 는 · 도 · 이음 · 맺음 · 해가 선 때) 꾸밈이 아니다 ·
    /// 「-는」은 바로 뒤 낱말 · 풀이말 줄기만 · 매인 이름씨는 끝 풀이말 · 빈도와 함께 서도 · 되풀이 문장이 제 구간을 세우면 그 답 · 문장 끝은 수 뒤 마침표가 아니다.
    @Test func recurringClauseBoundaries() {
        let now = day("2040-10-10")
        let f = { (s: String) in SpokenReading.day(s, now: now, zone: zone).map { "\($0.text) \($0.precision.rawValue)" } ?? "nil" }
        let ago2 = "2040-10-08..2040-10-08 exact relative none"
        // 마디의 왼쪽 — 수 · 단위 · 해 없는 달 · 날 · 계절은 되풀이의 낱말이라 함께 가린다(남은 글에 붙어 날이 되지 않는다)
        for s in ["4년마다 열리던 장터를 못 봤다", "3일마다 오던 문자가 끊겼다", "15일마다 가던 은행이 사라졌다", "6개월마다 가던 여행을 끊었다",
                  "5월 3일마다 가던 절이 없어졌다", "4월에 매년 열던 장터가 사라졌다", "1987년 4월에 매년 열던 장터가 사라졌다", "겨울에 주말마다 타던 썰매를 버렸다"] {
            #expect(said(s) == "ask:noExpression", "\(s)")
        }
        #expect(said("2주마다 보던 잡지를 그저께 끊었다") == ago2)
        #expect(said("겨울에 주말마다 타던 썰매를 고칠 거다", direction: .future) == "ask:noExpression")   // 앞일 — 계절이 남으면 오는 겨울로 읽힌다
        // 꾸밈 마디 안 — 목적어 · 마디 안 달이 끼어도 · 두 낱말까지
        for s in ["매일 신문을 보던 삼촌이 그저께 쓰러졌다", "그저께 매일 읽는 신문이 안 왔다", "그저께 매일 마시는 우유를 쏟았다",
                  "그저께 매일 걷던 거리를 걸었다", "그저께 매일 가는 게임방에 갔다", "매일 다니던 중학교에 그저께 갔다", "매일 가던 편의점이 그저께 닫았다",
                  "그저께 매일 먹는 수프를 쏟았다", "매일 보던 적군이 그저께 사라졌다", "그저께 매일 치는 줄넘기를 버렸다", "매일 듣던 건반 소리가 그저께 멎었다",
                  "그저께 매주 들르던 꽃집에서 10년에 한 번 피는 꽃을 샀다", "그저께 삼촌을 만났다. 삼촌은 매일 10년에 한 번 피는 꽃을 본다",
                  "그저께 갔어? 매일 가", "그저께 만났다... 삼촌은 매일 낚시를 한다", "그저께부터 매일 줄넘기를 한다. 1987년에도 그랬다",
                  "삼촌은 매일 10년에 한 번 피는 꽃을 본다. 그저께 만났다"] {
            #expect(said(s) == ago2, "\(s)")
        }
        #expect(said("매년 4월에 열던 장터가 사라졌다. 1987년에 처음 열렸다") == "1987-01-01..1987-12-31 year absolute none")
        // 되풀이 문장이 제 구간을 세우면 그 답(다른 문장의 때에 지지 않는다)
        #expect(said("1987년부터 매일 달렸다. 1990년까지 계속했다.") == "1987-01-01..1987-12-31 year absolute none")
        // 끝 풀이말 · 마디 밖 사이 낱말 · 이름씨 + 토씨 · 매인 이름씨 · 빈도 · 수 뒤 마침표 · 붙은 마침표 — 되풀이 그대로
        for s in ["날마다 아버지가 다니던 공장 앞을 지난다", "매일 내가 살던 집에 간다", "주말마다 삼촌도 살던 집에 갔다", "매주 예전에 머물던 마을에 간다",
                  "매일 걷다가 그저께 다니던 병원에 갔다", "매일 운동한다 다니던 헬스장이 닫았다", "매일 걸으며 지내던 삼촌이 쓰러졌다", "1987년에 매일 아침 먹는 약을 걸렀다", "매일 운동한다 그저께 다니던 헬스장에 갔다", "그저께 매일 같이 가던 친구를 만났다",
                  "그저께 하루도 빠짐없이 매일 열심히 아주 오래 다니던 학원에 갔다",
                  "1987년에 매일 누나는 시장에 갔다", "1987년에 매일 할머니는 시장에 갔다", "1987년에 매일 학교에서는 급식을 먹었다", "1987년에 매일 우리는 둑길을 걸었다",
                  "매일 누나는 그저께 산 신발을 신는다", "1987년에 매일 엄마가 일하는 가게에 들렀다",
                  "매일 운동하던 것이다", "매일 운동하던 거다", "매일 운동하던 거야", "매일 운동하던 겁니다", "매일 줄넘기를 하던 걸 기억한다", "작년에 매일 줄넘기를 하던 건 기억난다",
                  "매일 싸우던 모양이다", "매일 싸우던 듯하다", "매일 웃던 뿐이었다", "매일 싸우던 때가 있었다", "매일 가던 데가 있다", "매일 가던 수가 있다", "매일 가던 적이 있다",
                  "매일 가던 게 좋았다", "매일 가던 줄 알았다", "매일 가던 중이었다", "매일 가던 편이다", "그저께 매일 가는 줄 알았다", "그저께 매일 운동하는 수밖에 없다고 들었다",
                  "10년에 한 번 매일 가던 식당에 간다", "그저께 3. 5 킬로를 매일 걸었다", "매일 일기를 쓴다.그저께 시작했다"] {
            #expect(said(s) == "recurring", "\(s)")
            #expect(f(s) == "nil", "\(s)")
        }
        // 낸 토막에 가름 글자가 남지 않는다 · 가른 자리는 빈칸을 뺀 글에서도 둘레가 붙지 않는다
        if case .span(let s) = SpokenReading.read("그저께 매주 들르던 꽃집에 들렀다", now: now, zone: zone) { #expect(s.phrase == "그저께") } else { Issue.record("span") }
        #expect(!Rx.strip(SpanReader.gapped("12 매일 34", [3..<5])).contains("1234"))
    }
}
