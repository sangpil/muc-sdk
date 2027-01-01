import Foundation
import Testing
import SpokenBase
@testable import SpokenTime

// 손 사이의 같은 답 · 거름 · 폭주하지 않음 · 묻기의 부호화.

extension SaidTimesTests {
    /// 끝만 고친 말의 끝 날.
    @Test func correctedRangeEnd() {
        let now = day("2040-10-10")
        for (s, e) in [("5월 3일부터 6일 아니 8일까지 쉬었다", "2040-05-08"), ("5월 3일부터 6월 6일 아니 8일까지 쉬었다", "2040-06-08")] {
            #expect(SpokenReading.end(s, start: SpokenReading.day(s, now: now, zone: zone), now: now, zone: zone)?.text == e, "\(s)")
        }
    }
    /// 끝의 날 낱말도 원문에 붙어 있을 때만 날이다 — 이웃한 두 낱말에 걸친 것(가린 말이 낀 「그 5월생 제자」도)은 끝이 아니고, 곁의 때(띄어 쓴 「3 일」 · 「내 일」 앞의 「말 · 중순 · 년대 · 뒤」도)는 그대로 읽는다.
    @Test(arguments: [
        ("오늘부터 내일까지 쉰다", "2040-10-11"), ("오늘부터 모레 저녁까지 쉰다", "2040-10-12"),
        ("오늘부터 내 일 마칠 때까지 쉰다", nil), ("오늘부터 그 제품 나올 때까지 쉰다", nil), ("오늘부터 서류를 적어 제출할 때까지 쉰다", nil),
        ("오늘부터 그 5월생 제자가 올 때까지 쉰다", nil), ("오늘부터 그 글피까지 쉰다", "2040-10-14"),
        ("3월부터 이듬해 5월 그 제품 나올 때까지 쉰다", "2041-05-01"), ("3월부터 이듬해 5월 내 일 마칠 때까지 쉰다", "2041-05-01"), ("3월부터 처음 만난 5월 그 제품 나올 때까지 쉰다", "2040-05-01"),
        ("오늘부터 그 제품 나오는 모레까지 쉰다", "2040-10-12"), ("오늘부터 25 일 그 제품 나올 때까지 쉰다", "2040-10-25"), ("오늘부터 11 월 3 일 그 제품 나올 때까지 쉰다", "2040-11-03"),
        ("3월부터 올해 말 내 일정 끝날 때까지 바빴다", "2040-10-01"), ("3월부터 5월 말 내 일정 끝날 때까지 바빴다", "2040-05-21"),
        ("3월부터 5월 중순 국내 일정 끝날 때까지 바빴다", "2040-05-11"), ("오늘부터 3일 뒤 내 일정 끝날 때까지 쉰다", "2040-10-13"),
        ("1990년부터 98 년에 열린 그 제야 행사가 끝날 때까지 기다렸다", "1998-01-01"), ("3월 1일부터 3일 뒤 그 제품 나올 때까지 쉰다", "2040-03-04"), ("오늘부터 그 제품을 고르고 그제야 쉴 때까지 걷는다", nil),
        ("5년 전 오늘부터 3년 전 바로 어제까지 섬에 살았다", "2037-10-09"), ("오늘부터 내년 오늘까지 쉰다", "2041-10-10"),
    ])
    func rangeEndDayWord(_ s: String, _ expect: String?) {
        let now = day("2040-10-10")
        #expect(SpokenReading.end(s, start: SpokenReading.day(s, now: now, zone: zone), now: now, zone: zone)?.text == expect, "\(s)")
    }
    /// 「년대」 뒤의 「내 일」도 내일이 아니다.
    @Test func rangeEndBesideADecade() {
        let now = day("2090-10-10"), s = "2070년부터 80년대 내 일을 마칠 때까지 쉬었다"
        #expect(SpokenReading.end(s, start: SpokenReading.day(s, now: now, zone: zone), now: now, zone: zone)?.text == "2080-01-01")
    }
    /// 「그다음에 예전에」의 방향은 남은 낱말의 것이다.
    @Test func thenLeavesDirection() {
        guard case .ask(let a) = spoken("그다음에 예전에 살던 섬에 갔다") else { Issue.record("묻기가 아니다"); return }
        #expect(a.reason == .unbounded && a.direction == .past)
    }
    /// 견줌 · 고름이 여섯 넘게 선 글은 가리지도 가르지도 않는다(길이만큼만 일한다).
    @Test func manyMarksAreLeft() {
        #expect(said(String(repeating: "작년보다 ", count: 7) + "낫다") == "2039-01-01..2039-12-31 year relative none")
        #expect(said(String(repeating: "작년보다 ", count: 6) + "낫다") == "ask:noExpression")
    }
    /// 거르는 낱말(`gates`)은 그 꼴에 반드시 든다 — 맞는 글은 모두 거름을 지난다.
    @Test func gatesNeverHideAMatch() {
        let w = Words.shared, p = w.patterns
        let samples: [(String, String, [String])] = [
            ("namedTime", p.namedTime, ["모레라는 배", "모레란 배", "작년이라는 배"]), ("yearsCount", p.yearsCount, ["40년 전통", "사 년 전부 맡겼다"]),
            ("daysTogether", p.daysTogether, ["어제오늘 일"]), ("bornInMonth", p.bornInMonth, ["5월생", "12 월생이다"]), ("ageApart", p.ageApart, ["두 살 어린", "세 살 위"]),
            ("ageEach", p.ageEach, ["세 살짜리", "3살짜리"]), ("longNumberBlock", p.longNumberBlock, ["45678년", "12,345년도"]),
            ("correction", p.correction, ["4년 전 아니 6년 전", "작년 아냐 올해", "작년, 정정할게, 올해", "작년, 다시 말하면 올해", "작년, 아 아니다, 올해"]),
            ("deedEdge", p.deedEdge, ["연극을 보고 왔다", "책을 사고 왔다", "신발을 신고 왔다"]),
            ("comparedWith", p.comparedWith, ["작년보다", "작년보단", "작년보다도", "작년에 비해", "작년에 비하면", "작년과 비교하면", "작년 대비"]), ("thenNext", p.thenNext, ["그 다음에", "그다음에"]), ("afterDeed", p.afterDeed, ["배를 판 다음 5월에", "이사한 다음 봄에"]), ("frequency", p.frequency, ["4년에 한 번"]),
            ("length", p.length, ["한 달 동안", "반년 동안", "3일 동안에는", "일주일 동안"]),
            ("weekNoun", p.weekNoun, ["이 주 전체", "매일 주전자"]),
            ("unitEdge", p.unitEdge, ["이번 주문을", "지난 달력", "올 해변", "제작 년도", "돌아올 5월"]), ("dayEdge", p.dayEdge, ["국내일주", "언어제한", "내 일", "댓글피해", "꽃모레", "오늘날"]),
            ("countEdge", p.countEdge, ["세 달 전시", "이틀 전시회", "4일 후배", "일주일 후기를", "사흘 뒤척이다"]), ("anchoredBefore", p.anchoredBefore, ["결혼하기 세 달 전", "이사 가기 사흘 전"]),
            ("anchoredOffset", p.anchoredOffset, ["결혼하고 세 달 뒤", "결혼한 뒤 3개월 후", "결혼하고 세 달 안에", "결혼하고 세 달 이내"]),
            ("anchoredNoun", p.anchoredNoun, ["이사 사흘 전", "입사 3개월 후", "결혼 세 달 뒤", "결혼 세 달 안에", "결혼 세 달 이내"]),
            ("anchoredFar", p.anchoredFar, ["결혼하고 3년 뒤", "결혼 1년 6개월 후"]),
            ("countedAfter", p.countedAfter, ["결혼하고 세 달 뒤", "결혼한 지 세 달 만에", "수술하고 3일 안에", "전역하고 두 달 이내", "결혼하고 세 달이 지나", "결혼한 지 세 달, 이사했다"]),
            ("countedBefore", p.countedBefore, ["결혼하기 세 달 전", "이사 가기 사흘 전"]),
            ("countedNoun", p.countedNoun, ["이사 사흘 전", "입사 3개월 후", "결혼 세 달 뒤", "결혼 세 달 만에", "결혼 세 달 안에", "결혼 세 달 이내"]),
            ("countedYears", p.countedYears, ["결혼 10주년", "결혼 십 주년이 되던 해"]),
            ("stepAfter", p.stepAfter, ["두 달 뒤", "사흘 후", "3년 만에", "두 달이 지나", "두 달 지난 무렵", "사흘 지났을 때", "두 달이 흘러", "두 달 흐르고", "3년 넘어서", "사흘 있다가", "열흘 되던 날", "1년 된 날", "두 달째 되는 날", "사흘째에"]),
            ("stepBefore", p.stepBefore, ["그 이틀 전에", "그때보다 사흘 앞서", "오늘로부터 이틀 전에", "어제에서 이틀 전에", "3월 5일 기준으로 이틀 전에", "모레 날짜로 이틀 전에", "그제보다 이틀 전에"]), ("statedVague", p.statedVague, ["오늘로부터 며칠 전에", "어제에서 얼마 뒤에", "오늘 기준으로 몇 날 전에", "모레로부터 한참 뒤에"]), ("stepNamed", p.stepNamed, ["이튿날", "다음 날", "이듬해", "전날", "전해에", "전 해에", "그해에", "그 해에", "그달에", "그 달에", "그주에", "그 주에", "같은 해에"]),
            ("weekTouching", p.weekTouching, ["섬 일주 후", "세계 일주 후", "제주로 이주 뒤", "서울 이주 안에"]),
            ("fromNow", p.fromNow, ["두 달 뒤", "3일 전", "1년 후"]), ("withinNow", p.withinNow, ["두 달 안에", "3일 이내"]),
            ("agoMonth", p.agoMonth, ["4년 전 5월", "2년 뒤 3월", "1년 후 1월"]),
            ("otherCeremony", p.otherCeremony, ["소식을 올렸다", "음식 올리고"]), ("hangingVerb", p.hangingVerb, ["매달아 둔", "매달고 살았다"]),
            ("loneDay", p.loneDay, ["금요일에", "주말엔", "토요일 아침"]), ("stepEarly", p.stepEarly, ["이틀 먼저", "한 달 앞서", "1년 일찍"]),
            ("farEdge", p.farEdge, ["편지 지난주에", "바쁘다 다음 주에"]), ("everyTime", p.everyTime, ["12월마다", "12월 25일마다", "여름마다", "봄 마다"]),
        ]
        #expect(Set(samples.map(\.0)) == Set(w.gates.keys))
        for (name, pattern, texts) in samples { for s in texts { #expect(Rx.has(s, pattern) && w.may(name, s), "\(name) — \(s)") } }
        // 거르는 낱말을 뺀 글은 그 꼴에 맞지 않는다
        for (name, pattern, texts) in samples {
            for s in texts {
                var bare = s
                for g in w.gates[name]! { bare = bare.replacingOccurrences(of: g, with: "") }
                #expect(!Rx.has(bare, pattern), "\(name) — \(bare)")
            }
        }
    }
    /// 빈칸을 줄이는 손 — 바이트로 거른 것과 꼴로 줄인 것이 같다.
    @Test func oneSpace() {
        // 기대는 글자로 적는다 — 꼴로 다시 지으면 바이트 거름이 틀려도 같은 답이 된다
        for (s, e) in [("가 나", "가 나"), ("가  나", "가 나"), ("가   나  다", "가 나 다"), ("가\t나", "가 나"), ("가\n 나", "가 나"), ("가\u{B}나", "가 나"), ("가\r\n나", "가 나"), ("가\u{00A0}나", "가 나"),
                       ("가\u{3000}나", "가 나"), ("가\u{2009}나", "가 나"), ("가\u{2028}나", "가 나"), ("가\u{1680}나", "가 나"), (" 가 ", " 가 "), ("  가", " 가"), ("가  ", "가 "), ("", ""),
                       ("…가", "…가"), ("\u{1100}\u{1161} 나", "\u{1100}\u{1161} 나"), ("가~나", "가~나"), ("é 가", "é 가")] {
            #expect(Array(Rx.oneSpace(s).unicodeScalars) == Array(e.unicodeScalars), "\(s.debugDescription)")
        }
        #expect(Rx.holds("가나다", "나") && !Rx.holds("가나다", "라") && Rx.holds("가", "가") && !Rx.holds("", "가"))
    }

    /// 되풀이 입력에 폭주하지 않는다 — 꼴마다 제 글자의 낱말을 되풀이한 글(× 8 · 16 · 32 · 64)을 맞추는 시간이 길이에 비례하는 만큼만 는다
    /// (길이 두 배에 시간 스무 배까지 — 뒤돌아보는 꼴은 돌아볼 글이 다 찰 때까지 한 번 일곱 배쯤 뛴다 · 겹친 갈래의 되풀이는 256 배로 뛴다 · 절대 시간은 재지 않는다 · 짧은 것은 바닥 0.2 ms 로 본다
    /// · 첫 길이는 견줄 앞이 없는 잣대라 10 ms 까지 둔다 — 바쁜 기계의 CPU 시간은 몇 배로 부푼다).
    @Test func patternsDoNotBlowUp() throws {
        let floor = 0.0002
        var stuck: [String] = []
        for (name, pattern) in Mirror(reflecting: Words.shared.patterns).children.compactMap({ c in (c.value as? String).map { (c.label ?? "", $0) } }) {
            guard let rx = try? NSRegularExpression(pattern: pattern) else { continue }
            let own = Set(Rx.all(pattern, "[\\uAC00-\\uD7A3]+").map { String(pattern[$0]) })
            let words = own.union(["한 살", "지난주말", "이번 주말", "20대", "3월 2일", "어제", "작년에 ", "아니 ", "가나다라 ", "그리고 "])
            next: for w in words {
                for unit in [w, w + " "] {
                    var last = floor * 5
                    for n in [8, 16, 32, 64] {
                        let body = String(repeating: unit, count: n) + "갔다"
                        let limit = max(last, floor) * 20
                        // 맞추는 데 든 시간 — 문턱의 네 배를 넘으면 그 자리에서 멈춘다(끝없는 값)
                        let run = { () -> Double in
                            let start = spent()
                            var over = false
                            rx.enumerateMatches(in: body, options: [.reportProgress], range: NSRange(body.startIndex..., in: body)) { _, _, stop in
                                if spent() - start > limit * 4 { over = true; stop.pointee = true }
                            }
                            return over ? .infinity : spent() - start
                        }
                        // 한 번 튄 값은 폭주가 아니다 — 넘은 짝만 세 번 다시 재어 가장 짧은 값으로 본다
                        var took = run()
                        if took > limit { took = (0..<3).map { _ in run() }.min()! }
                        if took > limit { stuck.append("\(name) · \(w) × \(n)"); break next }
                        last = took
                    }
                }
            }
        }
        #expect(stuck.isEmpty, "\(stuck)")
    }
    /// 빈칸을 빼며 앞 글자에 붙는 자모가 있어도 멈추지 않는다.
    @Test func strayJamoDoesNotStop() {
        for s in ["그저께 \u{11A8}갔어? 매일 가", "매일 \u{11A8}가던 \u{11A8}집", "작년\u{0301} 아니 \u{11A8}올해"] { _ = said(s) }
    }
    /// 공개 손도 되풀이 입력에 길이만큼만 는다.
    @Test func readingDoesNotBlowUp() {
        let now = day("2040-10-10")
        for w in ["한 살 ", "한살", "지난주말 ", "이번 주말 ", "20대 ", "3월 2일 ", "그저께 ", "4년 전 ", "작년에 산 배를 ", "아니 6년 전 ", "서른 살에서 ", "『가", "\"가 ", "사흘 안에 ", "4년 전 5월 ", "고3 때 6월 ", "5월생 ", "내 일 ", "내일 ", "4일 후배 ", "두 살 어린 ", "작년보다 ", "어릴 때보다 ",
                  "70년대 노래를 고3 때 ", "5월 3일~8일 ", "2081~2084년 ", "5월 3일이나 8일 ", "5월 3일부터 6일 아니 8일까지 ", "그 다음에 ", "작년에 타던 배를 지난 5월에 ", "작년 봄이었나 재작년 봄이었나 ", "어제오늘 ", "하나 세워 ", "아 아니다, ", "~", "아, "] {
            var last = 0.005
            for n in [5, 10, 20, 40, 80] {
                let s = String(repeating: w, count: n) + "갔다"
                let took = (0..<3).map { _ in let start = spent(); _ = SpokenReading.read(s, now: now, zone: zone); return spent() - start }.min()!
                #expect(took <= max(last, 0.005) * 10, "\(w) × \(n) — \(took)초")
                if took > max(last, 0.005) * 10 { return }   // 폭주하면 더 긴 글을 재지 않는다
                last = took
            }
        }
    }

    /// 묻기의 새 칸 — 옛 글(칸 없음)이 읽히고 · 비면 옛 글과 같은 바이트 · 차면 오간다.
    @Test func askCoding() throws {
        let e = JSONEncoder(); e.outputFormatting = .sortedKeys
        for (old, reason) in [(#"{"reason":"noExpression","rule":"none"}"#, SpokenReading.Ask.Reason.noExpression),
                              (#"{"anchorKey":"wedding","reason":"needsAnchor","rule":"lifeEvent"}"#, .needsAnchor)] {
            let a = try JSONDecoder().decode(SpokenReading.Ask.self, from: Data(old.utf8))
            #expect(a.reason == reason && a.candidates.isEmpty && a.direction == nil)
            #expect(String(decoding: try e.encode(a), as: UTF8.self) == old)
        }
        guard case .ask(let plain) = spoken("연못을 팠다") else { Issue.record("묻기가 아니다"); return }
        #expect(String(decoding: try e.encode(plain), as: UTF8.self) == #"{"reason":"noExpression","rule":"none"}"#)
        guard case .ask(let way) = spoken("나중에 배를 사겠다") else { Issue.record("묻기가 아니다"); return }
        #expect(String(decoding: try e.encode(way), as: UTF8.self) == #"{"direction":"future","reason":"unbounded","rule":"vague"}"#)
        guard case .ask(let two) = spoken("재작년 그리고 올해 거뒀다") else { Issue.record("묻기가 아니다"); return }
        #expect(two.reason == .conflict && two.candidates.count == 2)
        #expect(try JSONDecoder().decode(SpokenReading.Ask.self, from: e.encode(two)) == two)
        #expect(try JSONDecoder().decode(SpokenReading.Ask.self, from: e.encode(way)) == way)
    }
}
