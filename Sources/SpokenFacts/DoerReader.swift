import Foundation
import SpokenBase

/// 돈이 움직인 일을 내 쪽에서 본 뜻.
enum Verdict: Equatable {
    /// 내 돈이 움직였다 — 들어왔는지 나갔는지 갈리면 `unknown` 이다.
    case mine(SpokenMoney.Direction)
    /// 남의 돈이거나 움직이지 않은 돈이다(「형이 냈다 · 안 샀다」).
    case notMine
}

/// 일을 누가 했고 누구에게 갔는지 읽는 손 — 풀이말 앞의 낱말을 가까운 것부터 본다. 말하지 않았으면 나다.
struct DoerReader {
    /// 일을 한 사람이나 받은 사람 — `unclear` 는 둘 다로 읽히는 임자다(「지훈이가 생일이라고 5만 원 보냈다」 — 보낸 사람이 지훈인지 나인지 갈린다).
    enum Who { case me, other, unclear }
    /// 풀이말에서 임자까지 거슬러 오며 지난 말.
    private struct Passed {
        /// 이름씨를 꾸미는 일(「엄마가 준 용돈으로 샀다」의 준) · 달라고 한 말(「달라고」)은 하지 않은 일이다.
        var via: Act?
        /// 옮겨 말한 말(「생일이라고」) · 온 말(「놀러 와서」) · 이은 말(「사 주고」) · 까닭(「취직해서 · 친절해」).
        var isQuoted = false, hasCome = false, isCarried = false, isCaused = false
        /// 내가 빌려준 돈이라고 꾸민 말을 지났다(「지훈이가 내가 빌려준 3만 원 갚았다」).
        var isLent = false
        /// 고마운 까닭을 지났다(「밥 사 줘서 고맙다고」) · 쓸 곳을 시킨 말을 지났다(「책 사라며」).
        var isThanked = false, isBid = false
    }
    /// 이름씨를 꾸미는 풀이말의 받침(「준 · 빌려간 · 꿨던」의 ㄴ).
    private static let adnominal = 4
    /// 「10만 원 주고 샀다」의 산 일을 값을 치른 말과 한 덩이로 보는 글자 수.
    private static let nextDeed = 10
    /// 다음 일의 임자가 서는 낱말 수(「3만 원 주고 삼촌은 안 줬다」).
    private static let fewWords = 3

    let text: MoneyText
    let deeds: Deeds
    var p: FactWords.Patterns { text.p }

    /// 그 자리에서 먼저 말한 일의 뜻 — 일이 없으면 nil.
    func verdict(in area: Range<Int>) -> Verdict? {
        func judged(_ d: Deed) -> Verdict { judge(d, doer(of: d), receiver(of: d, until: area.upperBound)) }
        guard let d = deed(in: area) else { return nil }
        let v = judged(d)
        if let way = settled(d, v, in: area) { return .mine(way) }
        guard v == .notMine, d.act == .pay || d.act == .idle else { return v }
        let rest = deeds.said(in: d.range.upperBound..<area.upperBound).filter { $0.act.moves && !isUnreal($0) }
        // 「형이 안 내서 내가 냈다 · 안 갚길래 받아 냈다」 — 남이 하지 않은 일을 내가 한 것이 이 금액의 일이다
        if d.act == .idle { return rest.first { doer(of: $0) == .me || Rx.has(text[d.range], p.owing) && [.take, .regain].contains($0.act) }.map(judged) ?? v }
        // 「친구가 커피값 4천 원 내줘서 갚았다」 — 남이 낸 돈을 내가 갚은 것이 이 금액의 일이다
        let back = rest.first { [.repay, .give].contains($0.act) }
        // 「정우가 만 원 내 줬고 저녁에 갚았다」 — 갚은 사람은 나다
        return back.map { (judged($0) == .mine(.outgoing) || $0.act == .repay && judged($0) == .mine(.unknown)) && isBack($0, to: d) } ?? false ? .mine(.outgoing) : v
    }

    /// 그 자리에서 값을 매긴 것(`name` 을 이르거나 `unit` 으로 센 것)을 대며 내가 사고 치렀다고 말한 일의 뜻 — 없으면 nil.
    func ownPaying(in area: Range<Int>, naming name: String?, unit: String) -> Verdict? {
        var from = area.lowerBound
        for d in deeds.said(in: area) {
            let said = text[from..<max(from, d.at)].split(whereSeparator: \.isWhitespace).map(String.init)
            from = max(from, d.range.upperBound)
            // 단위는 수 뒤에 선 낱말만이다 — 「매장」의 「장」은 센 것이 아니다
            let isNamed = said.indices.contains { i in
                name.map(said[i].hasPrefix) == true || i > 0 && said[i].hasPrefix(unit) && (NumberWords.shared.native(said[i - 1]) ?? Int(said[i - 1])) != nil
            }
            if [.pay, .buy].contains(d.act), isNamed, !isUnreal(d), !isAsked(d), doer(of: d) == .me { return .mine(d.act.mine) }
        }
        return nil
    }

    /// 빌리거나 빌려준 돈을 다 갚았다고 이어 말했으면(「작년에 빌려줬는데 오늘 돌려받았다 · 빌렸다가 갚았다」) 마지막에 움직인 쪽 — 반만 갚았거나 아직이면 nil.
    private func settled(_ d: Deed, _ v: Verdict, in area: Range<Int>) -> SpokenMoney.Direction? {
        // 「빌려 달래서 줬는데 이틀 만에 갚았다」
        let isLoan = d.act == .lend || d.act == .borrow || d.act == .give && Rx.has(text.lead(to: d.at, from: 0), p.askedLoan)
        guard isLoan, case .mine(let way) = v, way != .unknown else { return nil }
        let rest = text[d.range.upperBound..<area.upperBound]
        // 「5만 원 빌려줬는데 동생이 받았다」의 받은 사람은 빌려 간 사람이다
        if way == .outgoing, let got = Rx.first(rest, p.gotBack), !hasOther(String(rest[got.range])) { return .incoming }
        let ends: [Act] = way == .outgoing ? [.repay, .regain, .take] : [.repay]
        guard let back = deeds.said(in: d.range.upperBound..<area.upperBound).first(where: { ends.contains($0.act) }), !isUnreal(back) else { return nil }
        // 빌려준 돈은 남이 갚고 내가 받으며, 빌린 돈은 내가 갚는다
        guard doer(of: back) != (back.act == .repay && way == .outgoing ? Who.me : .other) else { return nil }
        let between = text[d.range.upperBound..<back.at]
        guard Rx.has(text.after(back.at), p.completed), !Rx.has(between, p.unsettled), back.act != .take || !Rx.has(between, p.incomeNoun) else { return nil }
        return way == .outgoing ? .incoming : .outgoing
    }

    private func hasOther(_ s: String) -> Bool { s.split { !Hangul.isWord($0) }.contains { PeopleReader.subjectWord(String($0), text.words.people) != nil } }

    /// 합한 값을 나 혼자 치렀거나(「내가 다 냈다」) 남에게 건넸나(「총 6만 원을 두 명에게 보냈다」).
    func isWholly(in area: Range<Int>) -> Bool {
        guard let d = deed(in: area), d.act.moves else { return false }
        let who = doer(of: d)
        if [.give, .repay, .lend].contains(d.act), who != .other, receiver(of: d, until: area.upperBound) == .other { return true }
        return who == .me && !text.wordsBefore(d.at).contains { Rx.has($0.text, p.usDoer) }
    }

    /// 앞사람이 낸 돈을 갚은 일인가 — 받는 이를 말했으면 그가 앞에서 낸 사람이어야 한다(「친구가 내줬는데 내가 동생에게 용돈을 줬다」는 딴 일이다).
    private func isBack(_ back: Deed, to d: Deed) -> Bool {
        guard let to = text.wordsBefore(back.at).first(where: { Rx.has($0.text, p.toWhom) }), to.range.lowerBound > d.at else { return true }
        let him = PeopleReader.split(to.text, text.words.people).base
        return text.wordsBefore(d.at).contains { $0.text.contains(him) && !Rx.has($0.text, p.toWhom) }
    }

    /// 아직 하지 않은 일인가(「내기 전에 · 갚으려고 · 받았어야 했는데 · 내야 되는데 · 내는 걸 깜빡」).
    private func isUnreal(_ d: Deed) -> Bool {
        let after = text.after(d.range.upperBound)
        guard d.act != .idle else { return false }
        return Rx.has(after, p.unreal) || Rx.has(after, p.forgotTo) || Rx.has(text.after(d.at), p.mustDo) || Rx.has(text.after(d.at), p.andThen) && Rx.has(Rx.strip(after), p.unreal)
    }

    /// 했는지 묻는 일인가(「냈었나 · 줬던가 · 보냈는지 모르겠다」) — 움직였는지 갈린다. 까닭 · 자리를 모르는 말(「왜 샀는지」)은 아니다.
    private func isAsked(_ d: Deed) -> Bool {
        guard d.act.moves else { return false }
        let after = text.after(d.at)
        return Rx.has(after, p.questioned) || Rx.has(after, p.wondering) && !Rx.has(before(d), p.askedWhy)
    }

    /// 그 일 앞의 같은 문장.
    private func before(_ d: Deed) -> String {
        let from = text.sentence(d.range.lowerBound).lowerBound
        return text[max(from, d.range.lowerBound - MoneyText.reach)..<d.range.lowerBound]
    }

    /// 그 자리에서 뜻을 정하는 일 — 하지 않은 일(「사려다」)은 건너뛰고, 때를 말한 일(「월급 들어오자마자 돌려줌」)과 마음만 먹은 일(「고민하다가 샀다 · 안 사려다 샀다」)은 다른 일이 없을 때만 본다.
    func deed(in area: Range<Int>) -> Deed? {
        var aside: Deed?, asked: Deed?, wavered: Deed?
        let near = deeds.said(in: area)
        for (k, d) in zip(near.indices, near) {
            let after = text.after(d.range.upperBound), isAnd = Rx.has(text.after(d.at), p.andThen)
            if d.act == .waver || d.act == .idle && Rx.has(after, p.undone) {
                wavered = wavered ?? d
                continue
            }
            if isUnreal(d) { continue }
            if isAsked(d) {
                asked = asked ?? d
                continue
            }
            // 「산 운동화 환불받았어 · 보낸 3만 원 다시 받았어」 — 돌려받았다고 이어 말하면 앞의 꾸미는 일은 어떤 돈인지를 댄 것이다
            if isModifying(d), near[(k + 1)...].contains(where: { isReturn($0, of: d) && !isUnreal($0) && !isModifying($0) }) {
                aside = aside ?? d
                continue
            }
            // 「총 6만 원 들었는데 형이 냈다」 — 든 값을 말하고 낸 사람을 따로 말했다
            if Rx.has(text[d.range], p.costIs), Rx.has(after, p.yet), near[(k + 1)...].contains(where: { [.pay, .give].contains($0.act) && doer(of: $0) == .other }) {
                aside = aside ?? d
                continue
            }
            // 「10만 원 주고 샀대 · 3만 원 주고는 못 사겠다」 — 값을 치르고 한 일이 뜻을 정한다
            if isAnd, k + 1 < near.endIndex, isMeans(d, to: near[k + 1]) { continue }
            if Rx.has(after, p.onTheWay) {
                aside = aside ?? d
                continue
            }
            return d
        }
        return aside ?? asked ?? wavered
    }

    /// `d` 를 돌려받은 일이나 돌려받지 못하고 있다는 말(「환불 신청했어」)인가. 값을 치렀다고 뚜렷이 말한 것(「5만 원 주고 산」)은 돌려받기 전까지 치른 값이다.
    private func isReturn(_ next: Deed, of d: Deed) -> Bool {
        if next.act == .regain { return true }
        let bought = text[max(0, d.range.upperBound - MoneyText.reach)..<d.range.upperBound]
        return next.act == .idle && Rx.has(text[next.range], p.returnAsked) && !Rx.has(bought, p.boughtAt)
    }

    /// 이름씨를 꾸미는 꼴의 풀이말인가(「산 운동화 · 결제된 돈 · 환불받은 돈」).
    private func isModifying(_ d: Deed) -> Bool { Rx.has(text.word(d.at).text, p.modifying) }

    /// 바로 뒤의 일을 하려고 치른 값인가(「10만 원 주고 샀대」) — 사이에 딴 임자가 섰거나 번 돈이면(「5만 원 벌고 옷 샀다」) 아니다.
    private func isMeans(_ d: Deed, to next: Deed) -> Bool {
        guard next.range.lowerBound - d.range.upperBound <= Self.nextDeed, [.idle, .waver].contains(next.act) || next.act == .buy && d.act != .take else { return false }
        // 「아빠가 5만 원 주고 나는 안 썼다」 — 준 사람이 따로 있으면 나를 임자로 세운 말도 딴 일이다
        let front = text.wordsBefore(next.at).prefix(Self.fewWords).filter { $0.range.lowerBound > d.at }
        return !front.contains { PeopleReader.subjectWord($0.text, text.words.people) != nil } && !(front.contains { Rx.has($0.text, p.meDoer) } && doer(of: d) == .other)
    }

    /// 남이 일부만 낸 돈인가(「한정식 22만 원 형이 절반 냈다」) — 나머지가 누구의 것인지는 말하지 않았다.
    func isPartly(in area: Range<Int>) -> Bool { deed(in: area).map { $0.act == .pay && Rx.has(text.lead(to: $0.range.lowerBound, from: 0), p.partly) } ?? false }

    private func judge(_ d: Deed, _ who: Who?, _ whom: Who?) -> Verdict {
        guard d.act.moves else { return .notMine }
        if isAsked(d) { return who == .other ? .notMine : .mine(.unknown) }
        let isHeard = Rx.has(text.after(d.at), p.hearsay)
        if d.act == .regain, Rx.has(text.after(d.range.upperBound), p.refunds) {
            // 「가게가 나한테 3만 원 환불해 줬다」 · 「손님한테 3만 원 환불해 줬다」 — 돌려준 사람과 돌려받은 사람을 말했다
            if whom == .me || who == .other && whom == nil { return isHeard ? .notMine : .mine(.incoming) }
            if who == .me || whom == .other && who != .other { return .mine(.outgoing) }
            // 「3만 원 환불해 줬어」 — 돌려준 쪽(「가게가 · 카드사에서」)도 앞선 사정(「따졌더니」)도 없이 잘라 말하면 내가 돌려준 것이다
            if who == nil, !isHeard, Rx.has(text.after(d.range.upperBound), p.refundedFlat), !Rx.has(before(d), p.refundTold),
               !text.wordsBefore(d.at).contains(where: { Rx.has($0.text, p.sourced) }) { return .mine(.outgoing) }
        }
        // 「동생이 취직해서 나한테 10만 원 줬다」 — 나한테 온 일은 남이 한 일이다
        if whom == .me, who != .me, let way = d.act.theirs(toMe: true) { return .mine(Rx.has(text[d.range], p.enters) ? .incoming : way) }
        switch who {
        case .me: return .mine(d.act.mine)
        // 「언니가 아빠 칠순이라고 50만 원 부쳤대」 — 전해 들은 일은 남이 했다
        case .unclear: return isHeard ? .notMine : .mine(.unknown)
        case nil:
            if isHeard { return .notMine }
            let isSelling = Rx.has(text.lead(to: d.at, from: 0), p.selling)
            // 「4만 원에 줬다」 — 판 사람도 산 사람도 그렇게 말한다(「드렸다」와 파는 글의 것은 내가 판 것이다)
            if d.act == .trade, !isSelling, !Rx.has(text.word(d.at).text, p.humble) { return .mine(.unknown) }
            // 「만 원 깎아 줬다」 — 내가 파는 글이 아니면 파는 사람이 깎아 준 것이다
            return .mine(d.act == .discount && !isSelling ? .outgoing : d.act.mine)
        case .other:
            // 「친구가 내 카드로 8만 원 긁었다」 — 내 돈이 나갔다
            if whom == nil, !isHeard && isCharged(d) || [.pay, .buy].contains(d.act) && Rx.has(text.lead(to: d.at, from: 0), p.myMoney) { return .mine(.outgoing) }
            // 「친구가 3만 원 빌렸다」 — 누구에게 빌렸는지 말하지 않았다(「빌려 갔다」는 내 돈이다)
            if d.act == .borrow, whom == nil, !Rx.has(text.after(d.at), p.away), !isHeard { return .mine(.unknown) }
            guard let way = d.act.theirs(toMe: false), whom != .other, !isHeard else { return .notMine }
            return .mine(way)
        }
    }

    /// 판 사람이 나에게서 받은 값인가(「사장님이 6만 원만 받으셨다」) — 「동생이 용돈 5만 원 받았다」와 「사장님이 2만 원 벌었다」는 그 사람의 돈이다.
    private func isCharged(_ d: Deed) -> Bool {
        let before = text.wordsBefore(d.at)
        guard d.act == .take, Rx.has(text[d.range], p.charged), !Rx.has(text.lead(to: d.at, from: 0), p.incomeNoun), !before.contains(where: { Rx.has($0.text, p.payer) }) else { return false }
        return Rx.has(text[d.range], p.onlyTook) || before.contains { Rx.has($0.text, p.seller) }
    }

    /// 벌여 말한 앞 금액에서 본 그 일의 뜻 — 임자와 받는 이를 앞 금액의 자리에서 찾는다(「형은 3만 원, 나는 2만 원 냈다」의 3만 원은 형의 돈이다).
    /// 임자가 마지막 금액(`end` 에서 끝난다) 뒤에 섰으면 함께 한 일이고(「3만 원과 5천 원을 친구가 냈다」), 두 금액 사이에 섰으면 앞 금액의 일이 아니다(「커피 4천 원, 엄마가 용돈 5만 원 줬다」).
    func shared(_ d: Deed, from i: Int, past end: Int) -> Verdict? {
        var who = doer(d.act, before: i) ?? (isHonored(d) ? .other : nil)
        if who == nil, let last = doer(of: d), last != .me {
            guard text.wordsBefore(d.at).contains(where: { $0.range.lowerBound >= end && named($0.text, d.act) != nil }) else { return last == .other ? nil : judge(d, nil, receiver(before: i)) }
            who = last
        }
        return judge(d, who, receiver(before: i) ?? receiver(of: d, until: d.range.upperBound))
    }

    // ── 한 사람

    /// 일을 한 사람 — 말하지 않았거나 다른 풀이말의 임자이면 nil.
    private func doer(of d: Deed) -> Who? {
        if isHonored(d) || Rx.has(text[d.range], p.arrives) { return .other }
        let isSeen = Rx.has(text.word(d.at).text, p.witnessed)
        let who = doer(d.act, before: d.at, from: d.range.lowerBound, isHumble: Rx.has(text.word(d.at).text, p.humble))
        // 「친구가 급하다고 50만 원 빌려 갔다」 — 가져간 사람은 남이다
        if d.act == .borrow, who != .me, Rx.has(text.after(d.at), p.away) { return .other }
        // 「3만 원 주더라」 — 본 일을 옮긴 말이면 남이 했다 · 「3만 원 냈다 이모가」
        if isSeen, who == .unclear { return .other }
        return who ?? (isSeen ? .other : Rx.groups(text.after(text.word(d.at).range.upperBound), p.afterDoer)?.first.flatMap { named($0, d.act) })
    }

    /// 높여 말한 풀이말인가(「내셨다 · 주고 가셨다」) — 남이 한 일이다.
    private func isHonored(_ d: Deed) -> Bool { Rx.has(text.word(d.at).text, p.honored) || Rx.has(text.after(d.at), p.honoredNext) }

    /// `start` 는 그 일의 꼴이 시작한 자리다 — 꼴 안의 이음말(「3만 원 주고 신발 샀다」)은 마디를 끊지 않는다.
    private func doer(_ act: Act, before i: Int, from start: Int? = nil, isHumble: Bool = false) -> Who? {
        let isHonored = Rx.has(text.word(i).text, p.honored), told = text[min(start ?? i, i)..<i + 1], whom = receiver(before: i)
        var passed = Passed(), next = ""
        let before = text.wordsBefore(i)
        // 「친구가 택시비 5천 원까지 해서 3만 원 냈다」 — 값을 더한 말은 마디를 끊지 않는다
        for (k, w) in before.enumerated() where !Rx.has(text.lead(to: w.range.upperBound, from: 0), p.summing) {
            defer { next = w.text }
            // 「우리 가족이 냈다」
            let isUs = Rx.has(w.text, p.usAs) && k + 1 < before.count && Rx.has(before[k + 1].text, p.us)
            // 「나 대신 · 내 줬어」의 나와 내는 일을 한 사람이 아니다
            let isMe = isUs || Rx.has(w.text, p.meDoer) && !Rx.has(text.after(w.range.lowerBound), p.forMe), isModified = Rx.has(next, p.relative)
            // 「내가 도와줘서 고맙다고 3만 원 줬다」 — 고마워한 사람이 줬다
            if isMe, passed.via == nil, !isModified { return passed.isThanked ? .other : .me }
            if Rx.has(next, p.thanks), Rx.has(w.text, p.reasoned) {
                passed.isThanked = true
                continue
            }
            // 「학원에서 5만 원 돌려줬다」 — 돈을 돌려준 곳은 남이다(「모임에서 갚았다」의 모임은 일이 있던 자리다)
            if act == .repay, passed.via == nil || passed.via == .pay, whom == nil, Rx.has(w.text, p.placeWord), Rx.has(told, p.returns) { return !isAdnominal(next) || Rx.has(next, p.overpaid) ? .other : passed.via == nil ? nil : .unclear }
            // 「다은이, 시현이, 준우 셋이 놀러 와서 떡볶이 시켜 줬다」 — 놀러 온 이들에게 내가 했다
            if passed.via == nil, !isHumble, isWholeRow(w) { return passed.hasCome ? nil : passed.isCaused ? .unclear : .other }
            // 「친구 둘이 3만 원씩 냈고」 — 나를 넣어 세었는지 갈린다
            if passed.via == nil, act == .pay, Rx.has(w.text, p.counted), k + 1 < before.count, PeopleReader.personWord(before[k + 1].text, text.words.people) != nil { return .unclear }
            if let who = isMe ? .me : isPlace(w.text, act, whom, told, isNext: k == 0) ? nil : named(w.text, act, whom, at: before.prefix(k).allSatisfy { Rx.has($0.text, p.payerGap) } ? i : nil), !isOwner(w.text, of: next) {
                // 「지훈이가 내가 낸 밥값을 보내 줬다 · 오빠가 대준 학원비 갚았다 · 친구가 추천한 집에서 샀다」 — 꾸미는 말의 임자다. 그 일을 한 사람은 더 앞에 선다
                if passed.via != nil || isModified {
                    guard skip(w.text, act, isMe: isMe, &passed) else { return .other }
                    continue
                }
                // 「나랑 형이 10만 원씩 냈다」
                if passed.via == nil, k + 1 < before.count, Rx.has(before[k + 1].text, p.withMe) { return .me }
                // 「이모가 50만 원 부쳐 드림」 — 드린 사람은 나다(「지훈이가 할머니께 드렸다」는 지훈이다)
                return owner(who, isYounger: isYounger(w.text), act, passed, isHumble: isHumble, whom)
            }
            // 「아들이 첫 월급 탔다고 20만 원 줬다」 — 번 사람이 준 사람이다
            let isEarned = k + 1 < before.count && Rx.has(w.text, p.earned) && Rx.has(before[k + 1].text, p.incomeNoun)
            if !isEarned, !pass(w, act, isHonored: isHonored, isNext: k == 0, from: start, &passed) { break }
        }
        // 「빌려준 5만 원을 갚았다 · 작년에 빌려 간 6만 원 드디어 돌려줬다」 — 내가 빌려준 돈은 남이 갚는다
        return (passed.via == .lend || passed.isLent) && act == .repay || [.repay, .give].contains(act) && Rx.has(text.lead(to: i, from: 0), p.lentOut) ? .other : nil
    }

    /// 꾸미는 말의 임자를 지난다 — 빌려 간 돈은 그 사람이 돌려주므로(「지훈이가 빌려간 2만 원 돌려줌」) 지나지 않고 false.
    private func skip(_ word: String, _ act: Act, isMe: Bool, _ passed: inout Passed) -> Bool {
        if passed.via == .borrow, [.repay, .give].contains(act), !Rx.has(word, p.placeWord), !isMe { return false }
        passed.isLent = passed.isLent || passed.via == .lend && isMe
        passed.via = nil
        return true
    }

    /// 「회사에서」가 돈을 준 곳이 아니라 내가 있던 자리인가 — 받는 이를 따로 말했거나(「은행에서 엄마한테 보냈다」), 낸 일이면 바로 앞에 서거나 내 준 것만 그곳이 낸 돈이다(「회식비는 회사에서 냈다 · 보험에서 내 줬다」).
    private func isPlace(_ word: String, _ act: Act, _ whom: Who?, _ told: String, isNext: Bool) -> Bool {
        guard Rx.has(word, p.payer) else { return false }
        // 「은행에서 100만 원 갚았다」 — 갚은 자리다(「학원에서 돌려줬다」는 학원이 준 돈이다)
        if act == .repay, !Rx.has(told, p.returns) { return true }
        return act == .pay ? !(Rx.has(told, p.paidFor) || isNext && Rx.has(word, p.funder)) : whom == .other
    }

    /// 이름씨를 꾸미는 풀이말인가(「주운 · 박힌」) — 「5만 · 5만원」은 금액이다.
    private func isAdnominal(_ word: String) -> Bool { word.last.flatMap(Hangul.final) == Self.adnominal && !Rx.has(word, p.moneyWord) }

    /// 거슬러 오다 만난 사람이 그 일의 임자인가 — 사이에 지난 말이 가른다.
    private func owner(_ who: Who, isYounger: Bool, _ act: Act, _ passed: Passed, isHumble: Bool, _ whom: Who?) -> Who? {
        // 「할머니가 놀러 와서 용돈 줬다」 — 놀러 온 손아래 사람에게는 내가 준다(「동생이 놀러 와서 아빠에게 줬다」는 동생이 줬다)
        if passed.hasCome { return act == .repay || act == .give && !isHumble && (!isYounger || whom != nil) ? .other : nil }
        if isHumble, whom == nil { return isYounger ? .unclear : nil }
        if passed.isCaused, !passed.isCarried, isYounger, [.give, .pay, .buy].contains(act) { return nil }
        return passed.isQuoted || passed.isCarried || passed.isCaused || passed.isThanked ? .unclear : who
    }

    /// 임자를 찾아 지나는 말을 적는다 — 마디가 끊겨 더 거슬러 보지 않으면 false.
    private func pass(_ w: MoneyText.Word, _ act: Act, isHonored: Bool, isNext: Bool, from start: Int?, _ passed: inout Passed) -> Bool {
        // 「기념일이라고 책 사라며 3만 원 줬다」 — 쓸 곳을 시킨 사람이 준 사람이다
        if act == .give, Rx.has(w.text, p.bids) { passed.isBid = true }
        if Rx.has(w.text, p.asks) {
            passed.via = passed.via ?? .idle
        } else if Hangul.final(w.text.last ?? " ") == Self.adnominal, let front = deeds.said(in: w.range).first ?? gone(w) {
            passed.via = front.act
        } else if Rx.has(w.text, p.states) {
            // 「회사에서 명절이라고 10만 원 줬다」 — 날을 대고 준 곳이 낸 돈이다
            let isPayers = Rx.has(w.text, p.occasion) && text.wordsBefore(w.range.lowerBound).first.map { Rx.has($0.text, p.payer) } ?? false
            passed.isQuoted = passed.isQuoted || !isPayers && !passed.isBid
        } else if Rx.has(w.text, p.came) {
            passed.hasCome = true
        } else if Rx.has(w.text, p.carries), isHonored || !Rx.has(w.text, p.honored) {
            passed.isCarried = true
        } else if [.give, .repay].contains(act) && isCause(w.text) || !isNext && w.range.lowerBound < start ?? .max && deeds.said(in: w.range).isEmpty && Self.isLinked(w.text, p) {
            // 「지원해 줬다」의 지원해는 준 일과 한 풀이말이다
            passed.isCaused = true
        } else if Rx.has(w.text, p.whiling) || Rx.has(w.text, p.needing), act != .take || !Rx.has(w.text, p.needing) {
            // 「이모가 웃으면서 5만 원 줬다 · 전화하더니 보냈다」 — 이렇게 이은 두 일은 한 사람이 한다(「결혼하면서 · 급하다면서」는 받을 까닭이기도 해 갈린다)
            passed.isCaused = passed.isCaused || Rx.has(w.text, p.needing)
        } else if closes(w.text), w.range.lowerBound < start ?? .max {
            return false
        }
        return true
    }

    /// 띄어 쓴 「빌려 간」의 간인가 — 앞말과 한 풀이말이니 앞말의 일이다.
    private func gone(_ w: MoneyText.Word) -> Deed? {
        guard Rx.has(w.text, p.gone), let front = text.wordsBefore(w.range.lowerBound).first else { return nil }
        return deeds.said(in: front.range).first
    }

    func closes(_ word: String) -> Bool { Rx.has(word, p.closes) && !Rx.has(word, p.keepsDoer) }

    /// 「서」 없이 이은 풀이말인가(「친절해 · 바뀌어 · 고장 나」) — 임자가 이 풀이말의 것인지 뒤엣것의 것인지 갈린다. 「…아 · …어」는 받침 뒤에서만 본다(「영어 · 연어」처럼 ㅇ · ㄴ 뒤의 것은 이름씨가 흔하다).
    static func isLinked(_ word: String, _ p: FactWords.Patterns) -> Bool {
        if Rx.has(word, p.linking) { return true }
        guard Rx.has(word, p.linkingEnd), let last = word.dropLast().last, let final = Hangul.final(last) else { return false }
        return final != 0 && final != adnominal && final != 21 && !Rx.has(word, p.notLinking)
    }

    /// 나 아닌 임자 — 「엄마가 · 지훈이가 · 민수는 · 회사가」. 「회사에서」는 준 일의 임자일 때만이다(「은행에서 빌렸다」). 임자가 아니면 nil.
    /// 토씨 없이 부른 이름(「하준이 신발 사 줬다」)과 낱말표에 없는 임자(「손녀딸이 스카프 사 줬다」)는 흐리다.
    /// `i` 는 임자와 풀이말 사이에 금액 · 부림말 · 어찌말만 섰을 때 그 풀이말의 자리다.
    private func named(_ word: String, _ act: Act, _ whom: Who? = nil, at i: Int? = nil) -> Who? {
        let people = text.words.people
        if Rx.has(word, p.someone) || [.give, .repay, .lend, .pay].contains(act) && Rx.has(word, p.payer) || [.give, .repay, .lend].contains(act) && Rx.has(word, p.stranger) { return .other }
        if PeopleReader.subjectWord(word, people) != nil {
            let name = PeopleReader.called(word, people)
            // 성까지 부른 이름 뒤의 「이」는 임자 토씨다(「김민준이 3만 원 줬다」)
            return name != word && name.count == 2 && PeopleReader.isGivenName(name, people) ? .unclear : .other
        }
        if PeopleReader.isFolk(word, people) { return .other }
        // 「지수가 3만 원 냈다 · 정지선이 3만 원 냈다」 — 낱말과 꼴이 같은 이름도 돈을 치른 임자로 서면 사람이다(「진주는 3만 원에 샀다」의 진주는 산 것이기도 하다)
        // 낱말로 더 쓰는 이름(「배수지가 3만 원 줬다」)은 치른 일에서만 사람이고 준 일에서는 갈린다
        let isWordy = [.give, .repay, .lend].contains(act) && people.notName.contains(String(word.dropLast()))
        if let i, !isWordy, PeopleReader.isNamedPayer(word, people), Rx.has(text.word(i).text, p.pays) { return .other }
        // 「이모만 3만 원 줬다」 — 준 사람인지 받은 사람인지 갈린다
        if let who = Rx.groups(word, p.onlyHim), PeopleReader.personWord(who[0], people) != nil { return [.pay, .buy].contains(act) && !who[1].isEmpty ? .other : .unclear }
        // 「지수가 민수에게 3만 원 줬다」 — 받는 이를 말했으면 낱말이기도 한 이름도 준 사람이다
        if whom != nil, [.give, .repay, .lend].contains(act), PeopleReader.isNamedToo(word, people) { return .other }
        if [.give, .repay, .lend].contains(act) {
            // 「도윤씨 3만 원 보내 줌」 — 준 사람인지 받은 사람인지 갈린다
            if word.hasSuffix(people.mister), PeopleReader.untitled(word, people) != nil { return .unclear }
            if people.subjectMarks.contains(where: { word.hasSuffix($0) && PeopleReader.isFullName(String(word.dropLast($0.count)), people) }) { return .unclear }
        }
        return [.buy, .pay, .sell, .rent].contains(act) && Rx.has(word, p.stranger) ? .unclear : nil
    }

    /// 준 까닭을 말한 이음말인가(「언니가 취직해서 용돈 줬다」) — 돈을 치른 까닭이면(「지수가 계산해서 만 원 보냈다」) 준 사람은 나다.
    private func isCause(_ word: String) -> Bool { Rx.has(word, p.causes) && !Rx.has(word, p.keepsDoer) && !Rx.has(word, p.pays) }

    /// 임자가 아니라 뒷말의 주인으로 선 이름인가(「지훈이 생일 · 재민이 어머님」).
    private func isOwner(_ word: String, of next: String) -> Bool {
        let name = PeopleReader.called(word, text.words.people)
        // 「삼촌이 생일 선물로 3만 원 줬다」 — 호칭 뒤의 「이」는 임자 토씨다
        guard name != word, !PeopleReader.isKin(name, text.words.people) else { return false }
        return Rx.has(next, p.ownEvent) || PeopleReader.isGivenName(name, text.words.people) && PeopleReader.isPerson(next, text.words.people)
    }

    /// 이름을 댄 사람만큼의 수를 말한 임자인가(「태호, 준기, 성훈 셋이 모아서」) — 나는 들지 않았다(「민수랑 지현이랑 셋이」에는 들었다).
    private func isWholeRow(_ w: MoneyText.Word) -> Bool {
        guard let n = Rx.groups(w.text, p.counted)?.first, let count = NumberWords.shared.native(n) ?? Int(n), count > 1 else { return false }
        return PeopleReader(text.lead(to: w.range.lowerBound, from: 0), words: text.words).lastRow() == count
    }

    private func isYounger(_ word: String) -> Bool { Rx.has(word, p.kid) || PeopleReader.subjectWord(word, text.words.people).map { who in text.words.people.younger.contains(where: who.hasSuffix) } ?? false }
}
