import Foundation
import SpokenBase

/// 금액이 들어왔나 나갔나를 가르는 손 — 다른 금액을 말하는 자리는 보지 않는다.
struct DirectionReader {
    let text: MoneyText
    let said: [Told]
    private var p: FactWords.Patterns { text.p }

    /// `k` 번째 금액의 방향 — 금액을 말하는 자리의 말이 먼저이고, 없으면 그 문장의 앞말, 그래도 없으면 벌여 말한 다음 금액의 풀이말, 끝으로 글의 나머지다. 금액이 없는 글(`k` 가 nil)은 글 전체에서 본다.
    func read(_ k: Int?) -> SpokenMoney.Direction {
        let all = 0..<text.c.count
        guard let k else { return text.way(text[all]) ?? .unknown }
        let whole = text.sentence(said[k].about.lowerBound), lead = text[whole.lowerBound..<said[k].about.lowerBound]
        if let w = own(k, lead) { return w }
        if Rx.has(lead, p.givenBy) { return .incoming }
        return text.way(outside(k, whole)) ?? shared(k, lead) ?? text.way(outside(k, all)) ?? .unknown
    }

    /// 금액을 말하는 자리의 말이 이르는 방향.
    private func own(_ k: Int, _ lead: String) -> SpokenMoney.Direction? {
        let about = text[said[k].about]
        return given(about, lead) ?? text.way(about)
    }

    /// 가까운 사람이 준 돈은 들어온 돈이고, 그 사람이 남에게 준 돈은 내 돈이 아니다. 준 것이 아니면 nil.
    private func given(_ about: String, _ lead: String) -> SpokenMoney.Direction? {
        guard let gave = Rx.first(about, p.given)?.range else { return nil }
        if Rx.has(lead, p.giverToOther) { return .unknown }
        guard Rx.has(lead, p.giver) else { return nil }
        // 「용돈 5만 원 줬고 동생한테 …」 — 이은 말 뒤의 받는 이는 다음 일의 것이다
        let ends = Rx.has(String(about[gave.upperBound...]), p.linked) ? gave.upperBound : about.endIndex
        return Rx.has(String(about[..<ends]), p.toOther) ? .unknown : .incoming
    }

    /// 벌여 말한 금액이 함께 받는 풀이말의 방향(「택시비 3만 원과 통행료 5천 원을 냈다」) — 쉼표로 벌인 것 가운데 치르는 돈 이름은 들어온 말을 받지 않는다(「택시비 3만 원, 용돈 5만 원 받았다」).
    private func shared(_ k: Int, _ lead: String) -> SpokenMoney.Direction? {
        var j = k, jointly = true
        while said[j].goesOn {
            let between = text[said[j].rest]
            if !Rx.has(between, p.jointly) {
                guard Rx.has(between, p.listed) else { return nil }
                jointly = false
            }
            j += 1
            guard let w = own(j, lead) else { continue }
            return !jointly && w == .incoming && Rx.has(lead, p.costLead) ? nil : w
        }
        return nil
    }

    /// `whole` 에서 다른 금액들을 말하는 자리를 뺀 글.
    private func outside(_ k: Int, _ whole: Range<Int>) -> String {
        var out = "", at = whole.lowerBound
        for (j, o) in said.enumerated() where j != k && o.span.lowerBound >= at && o.span.lowerBound < whole.upperBound {
            out += text[at..<o.span.lowerBound] + " "
            at = o.span.upperBound
        }
        return at < whole.upperBound ? out + text[at..<whole.upperBound] : out
    }
}
