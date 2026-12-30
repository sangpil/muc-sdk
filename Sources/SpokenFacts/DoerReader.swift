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
    /// 「10만 원 주고 샀다」의 산 일을 값을 치른 말과 한 덩이로 보는 글자 수.
    private static let nextDeed = 10
    /// 다음 일의 임자가 서는 낱말 수(「3만 원 주고 삼촌은 안 줬다」).
    private static let fewWords = 3
    /// 꾸미는 일이나 든 값의 뒤를 이어 말하는지 보는 일의 수 — 일이 많은 긴 글에서도 일마다 드는 품이 같다.
    private static let nextDeeds = 8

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

    /// 그 자리의 일을 「…고」로 끝맺었나(「3만 원 냈고 · 결제했고 저녁에」) — 뒤의 말은 딴 일이다.
    func isPassed(in area: Range<Int>) -> Bool { deed(in: area).map { Rx.has(text.after($0.range.upperBound), p.passedOn) } ?? false }

    /// 앞사람이 낸 돈을 갚은 일인가 — 받는 이를 말했으면 그가 앞에서 낸 사람이어야 한다(「친구가 내줬는데 내가 동생에게 용돈을 줬다」는 딴 일이다).
    private func isBack(_ back: Deed, to d: Deed) -> Bool {
        guard let to = text.wordsBefore(back.at).first(where: { Rx.has($0.text, p.toWhom) }), to.range.lowerBound > d.at else { return true }
        let him = PeopleReader.split(to.text, text.words.people).base
        return text.wordsBefore(d.at).contains { $0.text.contains(him) && !Rx.has($0.text, p.toWhom) }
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
            // 「3만 원 납부하는 걸 잊어서 연체료 냈다」 — 낸 것은 말하지 않은 연체료다
            if isUnreal(d) || isLateFee(d, from: area.lowerBound) { continue }
            if isAsked(d) {
                asked = asked ?? d
                continue
            }
            if yields(d, to: near[(k + 1)...].prefix(Self.nextDeeds)) {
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

    /// 바로 뒤에 이어 말한 일(`later`)이 뜻을 정하는 일인가.
    private func yields(_ d: Deed, to later: ArraySlice<Deed>) -> Bool {
        // 「환불 불가, 그래도 결제했어」 — 돌려받지 못한다는 말 뒤에 값을 치렀다
        if d.act == .idle, Rx.has(text[d.range], p.returnAsked), later.contains(where: { [.pay, .buy].contains($0.act) && !isUnreal($0) }) { return true }
        // 「산 운동화 환불받았어 · 보낸 3만 원 다시 받았어」 — 돌려받았다고 이어 말하면 앞의 꾸미는 일은 어떤 돈인지를 댄 것이다
        if isModifying(d), later.contains(where: { isReturn($0, of: d) && !isUnreal($0) && !isModifying($0) }) { return true }
        // 「총 6만 원 들었는데 형이 냈다」 — 든 값을 말하고 낸 사람을 따로 말했다
        return Rx.has(text[d.range], p.costIs) && Rx.has(text.after(d.range.upperBound), p.yet) && later.contains { [.pay, .give].contains($0.act) && doer(of: $0) == .other }
    }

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
        if isAsked(d) { return who == .other || isWeighed(d) ? .notMine : .mine(.unknown) }
        let isHeard = Rx.has(text.after(d.at), p.hearsay)
        if d.act == .regain, Rx.has(text.after(d.range.upperBound), p.refunds) {
            // 「가게가 나한테 3만 원 환불해 줬다」 · 「손님한테 3만 원 환불해 줬다」 — 돌려준 사람과 돌려받은 사람을 말했다
            if whom == .me || who == .other && whom == nil { return isHeard ? .notMine : .mine(.incoming) }
            if who == .me || whom == .other && who != .other { return .mine(.outgoing) }
            // 「3만 원 환불해 줬어」 — 금액 말고는 앞선 말 없이 잘라 말하면 내가 돌려준 것이다
            if who == nil, !isHeard, Rx.has(text.after(d.range.upperBound), p.refundedFlat), isBare(before: d),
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
}

/// 임자를 찾는 걷기(`DoerWalk`)가 드는 것.
extension DoerReader {
    /// 풀이말에서 임자까지 거슬러 오며 지난 말.
    struct Passed {
        /// 이름씨를 꾸미는 일(「엄마가 준 용돈으로 샀다」의 준) · 달라고 한 말(「달라고」)은 하지 않은 일이다.
        var via: Act?
        /// 옮겨 말한 말(「생일이라고」) · 온 말(「놀러 와서」) · 이은 말(「사 주고」) · 까닭(「취직해서 · 친절해」).
        var isQuoted = false, hasCome = false, isCarried = false, isCaused = false
        /// 내가 빌려준 돈이라고 꾸민 말을 지났다(「지훈이가 내가 빌려준 3만 원 갚았다」).
        var isLent = false
        /// 고마운 까닭을 지났다(「밥 사 줘서 고맙다고」) · 쓸 곳을 시킨 말을 지났다(「책 사라며」).
        var isThanked = false, isBid = false
        /// 풀이말까지 사이에 금액과 꾸밈말만 섰다 · 그렇게 선 「…라고」를 지났다(「타고 가라고 2만 원 줬어」) — 건네며 한 말이다.
        var isPlain = true, isSent = false
        /// 사람이 하는 일로 꾸민 말(「하는 · 이사 간 · 먹을」)을 지났고 그 임자를 아직 만나지 않았다 — 자리나 때(「백화점에서 입을 옷」)를 지나면 그친다(`isDone` — 「작년에 연 가게에서」면 아니다).
        var isDoing = false, isDone = false
        /// 마디를 잇는 말을 지났다 · 쉼표나 남의 말을 듣고 한 까닭(「배고프다고 해서 · 춥다니까」)을 지났다 — 그 너머의 임자는 건넨 사람이 아니다.
        var isJoined = false, isCut = false
        /// 풀이말까지 사이에 끝난 마디의 끝 — 「…서」 · 「…길래」 · 「…니까 · …데 · …지만」 · 「끝나고 · 졸업하고」 · 「서」 없이 이은 말. 「고마워서 · 미안해서」는 치지 않는다.
        var isSince = false, isSighted = false, isLoose = false
        /// 돈을 받을 만한 그 사람의 일이나(「생일인데 · 결혼하는데 · 아프니까」) 그들끼리 하라는 말을(「지들끼리 먹으라고」) 지났다 — 그 일의 임자는 받는 쪽이다.
        var isNews = false
        /// 그 사람의 일을 때로 댄 마디(「군대 가기 전에 · 이사 간 뒤에 · 이사 가고」)를 지났다 — 손아래 사람의 것이면 그때 내가 줬는지 갈린다.
        var isAround = false
        /// 내가 듣거나 본 까닭(「급하다고 해서 · 조르길래」)을 지났다 — 그 까닭의 임자에게 내가 줬다.
        var isHeard = false
        var isClaused: Bool { isSince || isSighted || isLoose }
        /// 바로 지난 낱말 · 풀이말까지 사이에 선, 임자를 앞에 둔 꾸미는 말(「부탁한 · 사 온」).
        var next = "", modifier: String?
    }
    /// 남이 임자이면 그가 내게 건네거나 사 온 것으로 읽는 풀이말 — 「쥐여줬어」 · 「줬어」 · 「사 왔더라」.
    struct Handing {
        var isHandOver = false, isGiven = false, isBrought = false
    }
}
