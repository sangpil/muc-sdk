import Foundation
import SpokenBase

/// 말한 일이 일어났는지 — 아직 안 한 것 · 묻는 것 · 돌려받아 뒤집힌 것.
extension DoerReader {
    /// 아직 하지 않은 일인가(「내기 전에 · 갚으려고 · 빌려줄까 말까 · 받았어야 했는데 · 내야 되는데 · 내는 걸 깜빡 · 납부를 깜빡」).
    func isUnreal(_ d: Deed) -> Bool {
        let after = text.after(d.range.upperBound)
        guard d.act != .idle else { return false }
        return Rx.has(after, p.unreal) || Rx.has(after, p.forgotTo) || [p.mustDo, p.mayDo].contains { Rx.has(text.after(d.at), $0) } || Rx.has(text.after(d.at), p.andThen) && Rx.has(Rx.strip(after), p.unreal)
    }

    /// 그 자리에서 하기로 한 일을 잊었나(「3만 원 납부를 깜빡해서」) — 그 금액은 움직이지 않았다.
    func isForgotten(in area: Range<Int>) -> Bool { Rx.has(text[area], p.forgotten) && deed(in: area) == nil }

    /// 잊어서 붙은 돈을 치른 일인가(「3만 원 납부를 깜빡해서 연체료 냈다」) — 말한 금액이 아니다.
    func isLateFee(_ d: Deed, from: Int) -> Bool { d.act == .pay && Rx.has(text.lead(to: d.range.lowerBound, from: from), p.lateFee) }

    /// 그 자리에서 치른 것이 잊어서 붙은 돈뿐인가.
    func isOnlyLateFee(in area: Range<Int>) -> Bool { deeds.said(in: area).contains { isLateFee($0, from: area.lowerBound) } && deed(in: area) == nil }

    /// 했는지 묻는 일인가(「냈었나 · 줬던가 · 보냈는지 모르겠다 · 언제 보냈지?」) — 움직였는지 갈린다. 같은 마디에서 까닭 · 자리를 물으면(「왜 샀는지 · 왜 냈어?」) 아니다.
    func isAsked(_ d: Deed) -> Bool {
        guard d.act.moves else { return false }
        let after = text.after(d.at)
        return isWeighed(d) || Rx.has(after, p.askedEnd) && Rx.has(text.lead(to: text.wordRange(d.at).lowerBound, from: 0), p.askedWhen) || (Rx.has(after, p.questioned) || Rx.has(after, p.wondering)) && !Rx.has(clause(before: d), p.askedWhy)
    }

    /// 그 일이 선 마디의 앞말.
    private func clause(before d: Deed) -> String {
        let front = before(d)
        return String(front[(Rx.all(front, p.clauseHead).last?.upperBound ?? front.startIndex)...])
    }

    /// 할지 묻거나 망설이는 일인가(「갚아야 돼? · 내야 할까 · 결제할까 고민」) — 한 일이 아니다.
    func isWeighed(_ d: Deed) -> Bool { Rx.has(text.after(d.at), p.mustAsk) || Rx.has(text.after(d.range.upperBound), p.considering) }

    /// 그 일 앞의 같은 문장.
    func before(_ d: Deed) -> String {
        let from = text.sentence(d.range.lowerBound).lowerBound
        return text[max(from, d.range.lowerBound - MoneyText.reach)..<d.range.lowerBound]
    }

    /// 그 일 앞에 같은 문장의 금액 말고는 선 말이 없나.
    func isBare(before d: Deed) -> Bool {
        text.sentence(d.range.lowerBound).lowerBound >= d.range.lowerBound - MoneyText.reach && Rx.has(before(d), p.bareBefore)
    }

    /// `d` 를 돌려받은 일이나 돌려받지 못하고 있다는 말(「환불 신청했어」)인가. 값을 치렀다고 뚜렷이 말한 것(「5만 원 주고 산」)은 돌려받기 전까지 치른 값이다.
    func isReturn(_ next: Deed, of d: Deed) -> Bool {
        // 「산 옷은 잘 입고 모자는 환불받았어」 — 딴 것을 새로 임자로 세웠으면 다른 거래다
        let between = text[d.range.upperBound..<max(d.range.upperBound, min(next.range.lowerBound, d.range.upperBound + 2 * MoneyText.reach))]
        if Rx.has(between, p.otherTopic) { return false }
        if next.act == .regain { return true }
        // 「샀던」의 던은 꼴 밖에 선다 — 낱말의 끝까지 본다
        let end = text.wordRange(d.at).upperBound, bought = text[max(0, end - MoneyText.reach)..<end]
        return next.act == .idle && Rx.has(text[next.range], p.returnAsked) && !Rx.has(bought, p.boughtAt)
    }

    /// 이름씨를 꾸미는 꼴의 풀이말인가(「산 운동화 · 결제된 돈 · 환불받은 돈」).
    func isModifying(_ d: Deed) -> Bool { Rx.has(text.word(d.at).text, p.modifying) }
}
