import Foundation
import SpokenBase

// 「N 먼저 · 앞서 · 일찍」이 무엇보다 앞선 것인가 — 앞의 때가 이름씨의 날인가(마감 · 잔치) · 다른 것에 견준 말인가 · 한 사람의 다른 두 일인가.
//   어느 자리에서 셀지는 `CountedSaid.swift` 의 차례가 정하고, 이 파일은 그 앞뒤의 글을 보기만 한다.

extension SpanReader {
    /// 때가 이름씨의 날을 말했는가(「마감이 [9월 30일]이었는데 · [지난 목요일]이 마감이었는데」) — 그 날에 일어난 일을 말한 것이 아니다. 때가 풀이말이거나 그 임자일 때만이다(「3월에는 방학이라서」의 3월은 그 일이 있던 때다).
    ///   하루로 말한 때(`isDay`)는 앞일로 잡아 둔 날의 이름씨면 「은」이 붙거나 토씨 없이 이어 서도 그 날이다(「[9월 30일] 마감이었는데 · [11월 14일]은 잔치인데」).
    func namesDay(_ after: String, isDay: Bool) -> Bool {
        let said = after.split(separator: " ").map { $0.trimmingCharacters(in: .punctuationCharacters) }
        guard let k = said.firstIndex(where: { closes($0) || Rx.has($0, p.nounIs) }), Rx.has(said[k], p.nounIs) else { return false }
        if k == 0, !after.hasPrefix(" ") || said[0].hasPrefix(words.until) { return true }
        return Rx.has(after, p.asSubject) || isDay && Rx.has(after, p.asTopic) && Rx.has(said[k], p.plannedDay) && !said[..<k].dropFirst(after.hasPrefix(" ") ? 0 : 1).contains { Rx.has($0, p.withParticle) }
    }

    /// 거리가 다른 것에 견준 말인가(「어제 보고서를 냈는데 계획보다 동생이 이틀 먼저」) — `before` = 셀 자리와 거리 사이의 글 · `head` = 셀 자리 앞의 글. 말한 사람이나 앞에서 말한 그 일(「마감이 30일이었는데 마감보다 사흘 먼저」)에 견준 것은 아니다.
    func comparesElse(_ before: String, head: Substring) -> Bool {
        let said = before.split(separator: " ").map { $0.trimmingCharacters(in: .punctuationCharacters) }, from = (said.lastIndex { closes($0) || Rx.has($0, p.nounIs) } ?? -1) + 1
        return said[from...].contains { word in
            guard let what = Rx.groups(word, p.againstWhat)?.first else { return false }
            return !said[..<from].contains { $0.hasPrefix(what) } && !Rx.holds(String(head.suffix(SpanReader.originReach)), what)
        }
    }

    /// 한 사람이 한 다른 두 일인가(「지난달에 이사했는데 두 달 먼저 계약했다」) — 무엇보다 먼저인지 말하지 않았다. 같은 일을 다시 말한 것(「졸업했는데 한 학기 먼저 졸업했다」)은 아니다.
    func isOtherDeed(_ before: String, _ rest: Substring) -> Bool {
        guard let former = Rx.groups(before, p.didDeed)?.first, let later = Rx.first(String(rest.prefix(SpanReader.tailReach)), p.deedSaid)?.g.first else { return false }
        return former != later
    }
}
