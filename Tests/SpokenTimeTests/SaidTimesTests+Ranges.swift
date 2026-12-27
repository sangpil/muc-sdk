import Foundation
import Testing
@testable import SpokenTime

// 연대와 학년 · 달력 물결 · 범위 끝의 고침 · 「지난 · 오는 + 달」.

extension SaidTimesTests {
    /// 이름씨에 딸린 연대(「70년대 노래를 · 70년대에 나온 노래를」)는 학년에 진다(학년에 때 표지가 설 때) — 한 풀이말에 함께 걸리면 연대고, 앞의 일의 연대는 뒤의 일의 때가 더 옛날이면 묻는다.
    @Test(arguments: [
        Said("70년대 노래를 고3 때 들었다", "2068-03-01..2069-02-28 year grade none", in: "born", now: later),
        Said("70년대 말 노래를 동무랑 고3 때 들었다", "2068-03-01..2069-02-28 year grade none", in: "born", now: later),
        Said("2060년대 노래를 고3 때 들었다", "2068-03-01..2069-02-28 year grade none", in: "born", now: later),
        Said("70년대 노래를 고3 때 들었다", "ask:needsBirth", now: later),
        Said("70년대에 나온 노래를 고3 때 들었다", "2068-03-01..2069-02-28 year grade none", in: "born", now: later),
        Said("70년대 노래를 고3 때 6월에 들었다", "2068-06-01..2068-06-30 month grade none", in: "born", now: later),
        Said("60년대 노래를 고3 때 6월에 들었다", "2068-06-01..2068-06-30 month grade none", in: "born", now: later),
        Said("70년대 노래를 고3 때 6월 그대로 들었다", "2068-06-01..2068-06-30 month grade none", in: "born", now: later),
        Said("고3 때 6월에 70년대 노래를 들었다", "2068-06-01..2068-06-30 month grade none", in: "born", now: later),
        Said("70년대 노래를 고3 때 6월에 들었다", "ask:needsBirth", now: later),
        Said("70년대에 나온 노래를 고3 때 6월에 들었다", "2068-06-01..2068-06-30 month grade none", in: "born", now: later),
        Said("70년대에 고3 때 6월에 들었다", "2070-01-01..2079-12-31 period absolute soft", in: "born", now: later),
        Said("70년대에 고3 때 놀았다", "2070-01-01..2079-12-31 period absolute soft", in: "born", now: later),
        Said("70년대 고3 때 놀았다", "2070-01-01..2079-12-31 period absolute soft", in: "born", now: later),
        Said("70년대 섬에 살았고 고3 때 옮겼다", "ask:conflict", ["2070-01-01..2079-12-31", "2068-03-01..2069-02-28"], in: "born", now: later),   // 뒤의 일이 더 옛날이다
        Said("80년대에 섬에 살았고 70년대에 옮겼다", "ask:conflict", ["2080-01-01..2089-12-31", "2070-01-01..2079-12-31"], now: later),
        Said("70년대에 섬에 살았고 80년대에 옮겼다", "2080-01-01..2089-12-31 period absolute soft", now: later),
        Said("70년대 노래를 고3 형이 불렀다", "2070-01-01..2079-12-31 period absolute soft", in: "born", now: later),
        Said("70년대 노래를 고등학교 때 들었다", "2066-03-01..2069-02-28 period schoolStage soft", in: "born", now: later),
    ])
    func decadeYieldsToGrade(_ r: Said) { r.check() }

    /// 달력 물결은 「부터 … 까지」다 — 양쪽이 년 · 월 · 일 꼴이거나 뒤가 날 낱말(「오늘 · 그저께」)이고 뒤가 「전 · 후 · 뒤 · 동안 · 걸리-」가 아니고 문장의 때가 그 시작일 때만. 구간으로 읽지 못한 물결은 앞의 때다.
    @Test(arguments: [
        Said("5월 3일~8일에 섬에 갔다", "2040-05-03..2040-05-08 month absolute none"),
        Said("5월 3~8일에 섬에 갔다", "2040-05-03..2040-05-08 month absolute none"),
        Said("5월 3일 ~ 6월 8일에 섬에 갔다", "2040-05-03..2040-06-08 year absolute none"),
        Said("5월 3일～8일에 섬에 갔다", "2040-05-03..2040-05-08 month absolute none"),
        Said("5월 3일〜8일에 섬에 갔다", "2040-05-03..2040-05-08 month absolute none"),
        Said("5월 3일∼8일에 섬에 갔다", "2040-05-03..2040-05-08 month absolute none"),
        Said("5월~7월에 섬에 살았다", "2040-05-01..2040-07-31 year absolute none"),
        Said("3~5월에 섬에 살았다", "2040-03-01..2040-05-31 year absolute none"),
        Said("11월~2월에 섬에 살았다", "2040-11-01..2041-02-28 year absolute none"),
        Said("작년 5월~7월에 섬에 살았다", "2039-05-01..2039-07-31 year relative none"),
        Said("2081~2084년에 섬에 살았다", "2081-01-01..2084-12-31 period absolute none"),
        Said("2031년~2034년에 섬에 살았다", "2031-01-01..2034-12-31 period absolute none"),
        Said("2031년 5월~2034년 7월에 섬에 살았다", "2031-05-01..2034-07-31 period absolute none"),
        Said("지난달 3일~8일에 섬에 갔다", "2040-09-03..2040-09-08 month relative none"),
        Said("5월 3일~8일쯤 섬에 갔다", "2040-05-03..2040-05-08 circa absolute soft"),
        Said("3~5월에 섬에 간다", "2041-03-01..2041-05-31 year absolute none", direction: .future),
        Said("고3 때 5월~7월에 섬에 살았다", "2068-05-01..2068-07-31 year grade none", in: "born", now: later),
        Said("5월 3일~8일 전시를 봤다", "2040-05-03..2040-05-08 month absolute none"),
        Said("5월 3일~8일 전에 봤다", "2040-10-02..2040-10-02 exact relative none"),
        Said("5월 3일~8일 동안 쉬었다", "2040-05-03..2040-05-03 exact absolute none"),
        Said("5월 2~3일 걸렸다", "2040-05-01..2040-05-31 month absolute none"),
        Said("5월 2~3일 정도 쉬었다", "2040-05-01..2040-05-31 month absolute none"),
        Said("2~3년 전에 심었다", "2037-01-01..2037-12-31 year relative none"),
        Said("3~4일 걸렸다", "ask:noExpression"),
        Said("5월 3일-8일에 섬에 갔다", "2040-05-03..2040-05-03 exact absolute none"),
        Said("그저께 5월~7월 뱃길을 잡았다", "2040-10-08..2040-10-08 exact relative none"),
        Said("5월~8일에 쉬었다", "2040-05-01..2040-05-31 month absolute none"),
        Said("2031년~5월에 쉬었다", "2031-01-01..2031-12-31 year absolute none"),
        Said("그저께 5월 3일~8일 뱃길을 잡았다", "2040-10-08..2040-10-08 exact relative none"),
        Said("그저께~ 쉬었다", "2040-10-08..2040-10-08 exact relative none"),
        Said("5월~그저께", "2040-05-01..2040-10-08 year absolute none"),
        Said("3월 2일~오늘 배를 고쳤다", "2040-03-02..2040-10-10 year absolute none"),
        Said("5월부터 그저께까지 배를 고쳤다", "2040-05-01..2040-10-08 year absolute none"),
        Said("2034년~2031년에 섬에 살았다", "2034-01-01..2034-12-31 year absolute none"),
    ])
    func calendarTilde(_ r: Said) { r.check() }

    /// 맞닿지 않은 고름은 말한 차례 · 방향과 상관없이 묻는다 — 맞닿은 고름은 합친 구간 그대로 · 고름 말이 아닌 「나」(「나올 · 나」) 둘레의 때는 맡은 일로 고른다.
    @Test(arguments: [
        Said("5월 3일이나 8일에 심었다", "ask:conflict", ["2040-05-03..2040-05-03", "2040-05-08..2040-05-08"]),
        Said("5월 3일 또는 8일에 심었다", "ask:conflict", ["2040-05-03..2040-05-03", "2040-05-08..2040-05-08"]),
        Said("작년 5월 3일이나 8일에 심었다", "ask:conflict", ["2039-05-03..2039-05-03", "2039-05-08..2039-05-08"]),
        Said("작년 봄이나 가을에 심었다", "ask:conflict", ["2039-03-01..2039-05-31", "2039-09-01..2039-11-30"]),
        Said("작년 봄이었나 재작년 봄이었나 심었다", "ask:conflict", ["2039-03-01..2039-05-31", "2038-03-01..2038-05-31"]),
        Said("작년 봄이었나 재작년 봄이었나 심었다", "ask:conflict", ["2039-03-01..2039-05-31", "2038-03-01..2038-05-31"], direction: .future),
        Said("재작년 봄이었나 작년 봄이었나 심었다", "ask:conflict", ["2038-03-01..2038-05-31", "2039-03-01..2039-05-31"]),
        Said("올봄이었나 재작년 봄이었나 심었다", "ask:conflict", ["2040-03-01..2040-05-31", "2038-03-01..2038-05-31"]),
        Said("작년 5월이었나 재작년 5월이었나 심었다", "ask:conflict", ["2039-05-01..2039-05-31", "2038-05-01..2038-05-31"]),
        Said("4년 전 봄이었나 6년 전 봄이었나 심었다", "ask:conflict", ["2036-01-01..2036-12-31", "2034-01-01..2034-12-31"]),
        Said("작년 봄이었나 재작년 봄이었나 4년 전이었나 심었다", "ask:conflict", ["2039-03-01..2039-05-31", "2038-03-01..2038-05-31", "2036-01-01..2036-12-31"]),
        Said("작년 1월이었나 재작년 12월이었나 심었다", "2038-12-01..2039-01-31 circa relative soft"),
        Said("작년 봄이었나 재작년 봄에 4년 전 그림을 봤다", "ask:conflict", ["2039-03-01..2039-05-31", "2038-03-01..2038-05-31"]),   // 이름씨의 때(「4년 전 그림」)는 후보가 아니다
        Said("3월이었나 작년 5월이었나 4년 전 7월이었나 심었다", "ask:conflict", ["2040-03-01..2040-03-31", "2039-05-01..2039-05-31", "2036-07-01..2036-07-31"]),
        Said("작년이었나 재작년이었나 심었다", "2038-01-01..2039-12-31 period relative soft"),
        Said("5월 3일이나 4일에 심었다", "2040-05-03..2040-05-04 circa absolute soft"),
        Said("5월 3일이나 8일 동안 쉬었다", "2040-05-03..2040-05-03 exact absolute none"),
        Said("5월 3일이나 8일 걸렸다", "2040-05-03..2040-05-03 exact absolute none"),
        Said("5월 3일이나 8일 먼저 마쳤다", "2040-05-03..2040-05-03 exact absolute none"),
        Said("5월 3일이나 8일에 심었고 그저께 또 심었다", "2040-10-08..2040-10-08 exact relative none"),
        Said("내년에 나올 5월 달력을 골랐다", "ask:noExpression"),   // 「나올」의 나는 고름 말이 아니다
        Said("작년에 나올 5월에 심었다", "2039-05-01..2039-05-31 month relative none"),
        Said("작년 봄 나 재작년 봄에 간 섬에 또 갔다", "2039-03-01..2039-05-31 circa relative+season soft"),   // 대이름씨 「나」
        Said("언제나 작년 봄이 그립다", "2039-03-01..2039-05-31 circa relative+season soft"),
        Said("작년 봄이었나 재작년 봄이었나 그저께 떠올렸다", "2040-10-08..2040-10-08 exact relative soft"),
        Said("3월이나 2031년에 심었다", "2031-01-01..2031-12-31 year absolute none"),
    ])
    func choiceApartAsks(_ r: Said) { r.check() }

    /// 「A부터 B까지」의 끝만 고치면 시작은 그대로다.
    @Test(arguments: [
        Said("2033년 5월 3일부터 6일 아니 8일까지 쉬었다", "2033-05-03..2033-05-08 month absolute none"),
        Said("5월 3일부터 6일, 아 아니다, 8일까지 쉬었다", "2040-05-03..2040-05-08 month absolute none"),
        Said("5월 3일부터 6일이 아니라 8일까지 쉬었다", "2040-05-03..2040-05-08 month absolute none"),
        Said("5월 3일부터 6월 6일 아니 8일까지 쉬었다", "2040-05-03..2040-06-08 year absolute none"),
        Said("5월 3일부터 6일 아니 6월 8일까지 쉬었다", "2040-05-03..2040-06-08 year absolute none"),
        Said("5월 3일부터 6일 아니면 8일까지 쉬었다", "2040-05-03..2040-05-06 month absolute none"),
        Said("5월 3일부터 6일까지 쉬었다", "2040-05-03..2040-05-06 month absolute none"),
        Said("5월 3일 아니 6일까지 쉬었다", "2040-05-03..2040-05-03 exact absolute none"),
    ])
    func rangeEndCorrected(_ r: Said) { r.check() }

    /// 「그 다음에 · 그다음에」는 이음 낱말이다(「다음에 · 이 다음에」는 그대로).
    @Test(arguments: [
        Said("그 다음에 밥을 지었다", "ask:noExpression"),
        Said("그다음에 밥을 지었다", "ask:noExpression"),
        Said("그다음에 예전에 살던 섬에 갔다", "ask:unbounded"),
        Said("다음에 또 간다", "ask:unbounded"),
        Said("이 다음에 크면 간다", "ask:unbounded"),
        Said("블로그 다음에 적었다", "ask:unbounded"),
        Said("그 다음에 다음에 간다", "ask:unbounded"),
    ])
    func thenIsNotAhead(_ r: Said) { r.check() }

    /// 「지난 · 오는 · 이번 · 올 + 달」은 제 해를 가진다 — 앞에 떨어져 선 해 낱말과 잇지 않는다. 맞닿은 두 때가 어긋나면 묻는다.
    @Test(arguments: [
        Said("작년에 타던 배를 지난 5월에 팔았다", "2040-05-01..2040-05-31 month absolute none"),
        Said("작년에 심어서 올 5월에 거뒀다", "2040-05-01..2040-05-31 month absolute none"),
        Said("재작년에 심은 나무를 이번 4월에 옮겼다", "2040-04-01..2040-04-30 month absolute none"),
        Said("작년에 만난 동무를 오는 12월에 만난다", "2040-12-01..2040-12-31 month absolute none"),
        Said("작년 3월에 산 배를 지난 5월 5일에 팔았다", "2040-05-05..2040-05-05 exact absolute none"),
        Said("작년 여름에 산 배를 지난 5월에 팔았다", "2040-05-01..2040-05-31 month absolute none"),
        Said("4년 전 3월에 산 배를 작년에 고쳐서 지난 5월에 팔았다", "2040-05-01..2040-05-31 month absolute none"),
        Said("4년 전 3월에 팠고 작년에 메워서 지난 5월에 덮었다", "2040-05-01..2040-05-31 month absolute none"),
        Said("작년 이맘때 지난 3월에 만났다", "ask:conflict", ["2039-10-01..2039-10-31", "2040-03-01..2040-03-31"]),
        Said("작년 겨울에 다쳐서 지난 3월에 나았다", "2040-03-01..2040-03-31 month absolute none"),
        Said("작년 봄에 심어서 올 3월에 거뒀다", "2040-03-01..2040-03-31 month absolute none"),
        Said("작년 말에 심어서 올 4월에 거뒀다", "2040-04-01..2040-04-30 month absolute none"),
        Said("작년 말에 심어서 올 4월 말에 거뒀다", "2040-04-21..2040-04-30 circa absolute soft"),
        Said("작년 겨울에 지난 5월 그림을 봤다", "2039-12-01..2040-02-29 circa relative+season soft"),
        Said("작년 여름 지난 7월에 심었다", "2039-07-01..2039-07-31 circa relative soft"),
        Said("작년 말 올 4월에 심었다", "ask:conflict", ["2039-10-01..2039-12-31", "2040-04-01..2040-04-30"]),
        Said("작년 겨울 올 1월에 심었다", "2040-01-01..2040-01-31 month relative none"),
        Said("작년 초 지난 3월에 심었다", "2039-03-01..2039-03-31 circa relative soft"),
        Said("올해 말에 오는 12월에 심는다", "2040-12-01..2040-12-31 month relative none"),
        Said("올해 말 오는 12월에 심는다", "2040-12-01..2040-12-31 circa relative soft"),
        Said("작년 이맘때 지난 10월에 심었다", "2039-10-01..2039-10-31 circa relative soft"),
        Said("작년에 심어 돌아올 5월에 거둔다", "2039-01-01..2039-12-31 year relative none"),
        Said("작년에 쓴 글이 나올 5월을 기다린다", "2039-01-01..2039-12-31 year relative none"),
        Said("작년에 만난 동무가 올 5월에 왔다", "2040-05-01..2040-05-31 month absolute none"),
        Said("지난 5월에 산 배를 작년에 고쳤다", "2039-01-01..2039-12-31 year relative none"),
        Said("작년 봄에 심어서 올 3월쯤 거뒀다", "2040-03-01..2040-03-31 circa absolute soft"),
        Said("작년 겨울 지난 2월에 심었다", "2039-02-01..2039-02-28 circa relative soft", now: "2040-01-15"),
        Said("작년 겨울 올 1월에 심었다", "2040-01-01..2040-01-31 month relative none", now: "2040-01-15"),
        Said("작년 겨울 지난 1월에 심었다", "2040-01-01..2040-01-31 month relative none", now: "2040-02-20"),
        Said("작년 겨울 지난 2월에 심었다", "2040-02-01..2040-02-29 month relative none", now: "2040-12-05"),
        Said("올해 겨울 지난 1월에 심었다", "2040-01-01..2040-01-31 circa relative soft", now: "2040-01-15"),
        Said("올해 겨울 지난 2월에 심었다", "2040-02-01..2040-02-29 circa relative soft", now: "2040-02-20"),
        Said("작년 겨울 오는 2월에 심는다", "2041-02-01..2041-02-28 month absolute none", now: "2040-12-05"),
        Said("올해 겨울 오는 2월에 심는다", "2041-02-01..2041-02-28 month relative none", now: "2040-12-05"),
        Said("작년에 지난 5월 그림을 봤다", "2039-01-01..2039-12-31 year relative none"),
        Said("올해는 지난 5월에 심었다", "2040-05-01..2040-05-31 month relative none"),
        Said("올해 지난 5월에 심었다", "2040-05-01..2040-05-31 month relative none"),
        Said("내년에는 오는 3월에 심는다", "2041-03-01..2041-03-31 month relative none"),
        Said("작년 지난 5월에 심었다", "2039-05-01..2039-05-31 month relative none"),
        Said("작년에 저번 5월에 심었다", "2039-05-01..2039-05-31 month relative none"),
        Said("작년에 우리는 5월에 심었다", "2039-05-01..2039-05-31 month relative none"),
    ])
    func shiftedMonthKeepsItsYear(_ r: Said) { r.check() }

    /// 달력 물결은 손 넷이 같다 — `day` = 시작 · `end` = 끝 · 기간 신호 · 구간을 열지 않는 물결은 아무 손도 아니다.
    @Test func calendarTildeForEveryHand() {
        let now = day("2040-10-10")
        for (s, a, b) in [("5월 3일~8일에 섬에 갔다", "2040-05-03", "2040-05-08"), ("5월 3~8일에 섬에 갔다", "2040-05-03", "2040-05-08"), ("11월~2월에 섬에 살았다", "2040-11-01", "2041-02-01"),
                          ("2081~2084년에 섬에 살았다", "2081-01-01", "2084-01-01"), ("지난달 29일~3일에 섬에 갔다", "2040-09-29", "2040-10-03"), ("2월 29일~3월 1일에 섬에 갔다", "2040-02-29", "2040-03-01"), ("다음 달 30일~2일에 섬에 간다", "2040-11-30", "2040-12-02"), ("3월 2일~오늘 배를 고쳤다", "2040-03-02", "2040-10-10")] {
            let x = SpokenReading.day(s, now: now, zone: zone)
            #expect(x?.text == a && (x?.precision == .exact) == s.contains("일"), "\(s)")
            #expect(SpokenReading.end(s, start: x, now: now, zone: zone)?.text == b, "\(s)")
            #expect(SpokenReading.hasSpanSignal(s), "\(s)")
        }
        for s in ["그저께 5월 3일~8일 뱃길을 잡았다", "3~4일 걸렸다", "5월 3일~8일 전에 봤다", "그저께~ 쉬었다", "3일~8일에 쉬었다", "10~20년 동안 살았다"] {
            let x = SpokenReading.day(s, now: now, zone: zone)
            #expect(SpokenReading.end(s, start: x, now: now, zone: zone) == nil, "\(s)")
            #expect(SpokenReading.hasSpanSignal(s) == s.contains("동안"), "\(s)")
        }
        // 기준 날에 없는 날(윤년 · 달의 길이)이어도 신호는 같다
        for s in ["작년 2월 29일~3월 1일에 갔다", "재작년 2월 29일~3월 1일에 갔다", "내년 2월 29일~3월 1일에 간다", "3년 전 2월 29일~3월 1일에 갔다", "20년 뒤 2월 29일~3월 1일에 간다", "180년 전 2월 29일~3월 1일에 갔다", "28년 뒤 2월 29일~3월 1일에 간다"] { #expect(SpokenReading.hasSpanSignal(s), "\(s)") }
        guard case .span(let q) = spoken("5월 3~8일에 섬에 갔다") else { Issue.record("구간이 아니다"); return }
        #expect(q.phrase == "5월3~8일")
    }
}
