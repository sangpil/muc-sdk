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
    private enum Who { case me, other, unclear }
    /// 풀이말에서 임자까지 거슬러 오며 지난 말.
    private struct Passed {
        /// 이름씨를 꾸미는 일(「엄마가 준 용돈으로 샀다」의 준) · 달라고 한 말(「달라고」)은 하지 않은 일이다.
        var via: Act?
        /// 옮겨 말한 말(「생일이라고」) · 온 말(「놀러 와서」) · 이은 말(「사 주고」) · 까닭(「취직해서 · 친절해」).
        var isQuoted = false, hasCome = false, isCarried = false, isCaused = false
    }
    /// 이름씨를 꾸미는 풀이말의 받침(「준 · 빌려간 · 꿨던」의 ㄴ).
    private static let adnominal = 4
    /// 「10만 원 주고 샀다」의 산 일을 값을 치른 말과 한 덩이로 보는 글자 수.
    private static let nextDeed = 10

    let text: MoneyText
    let deeds: Deeds
    private var p: FactWords.Patterns { text.p }

    /// 그 자리에서 먼저 말한 일의 뜻 — 일이 없으면 nil.
    func verdict(in area: Range<Int>) -> Verdict? {
        func judged(_ d: Deed) -> Verdict { judge(d, doer(of: d), receiver(of: d, until: area.upperBound)) }
        guard let d = deed(in: area) else { return nil }
        let v = judged(d)
        guard v == .notMine, d.act == .pay else { return v }
        // 「친구가 커피값 4천 원 내줘서 갚았다」 — 남이 낸 돈을 내가 갚은 것이 이 금액의 일이다
        let back = deeds.said(in: d.range.upperBound..<area.upperBound).first { [.repay, .give].contains($0.act) }
        return back.map { judged($0) == .mine(.outgoing) && isBack($0, to: d) } ?? false ? .mine(.outgoing) : v
    }

    /// 앞사람이 낸 돈을 갚은 일인가 — 준 일에 받는 이를 말했으면 그가 앞에서 낸 사람이어야 한다(「친구가 내줬는데 내가 동생에게 용돈을 줬다」는 딴 일이다).
    private func isBack(_ back: Deed, to d: Deed) -> Bool {
        guard back.act == .give, let to = text.wordsBefore(back.at).first(where: { Rx.has($0.text, p.toWhom) }), to.range.lowerBound > d.at else { return true }
        return text.lead(to: d.range.lowerBound, from: 0).contains(PeopleReader.split(to.text, text.words.people).base)
    }

    /// 그 자리에서 뜻을 정하는 일 — 하지 않은 일(「사려다」)은 건너뛰고, 때를 말한 일(「월급 들어오자마자 돌려줌」)과 마음만 먹은 일(「고민하다가 샀다 · 안 사려다 샀다」)은 다른 일이 없을 때만 본다.
    func deed(in area: Range<Int>) -> Deed? {
        var aside: Deed?, wavered: Deed?
        let near = deeds.said(in: area)
        for (k, d) in zip(near.indices, near) {
            let after = text.after(d.range.upperBound), isAnd = Rx.has(text.after(d.at), p.andThen)
            if d.act == .waver || d.act == .idle && Rx.has(after, p.undone) {
                wavered = wavered ?? d
                continue
            }
            if d.act != .idle, Rx.has(after, p.unreal) || isAnd && Rx.has(Rx.strip(after), p.unreal) { continue }
            // 「10만 원 주고 샀대 · 3만 원 주고는 못 사겠다」 — 값을 치르고 한 일이 뜻을 정한다
            if isAnd, k + 1 < near.endIndex, near[k + 1].range.lowerBound - d.range.upperBound <= Self.nextDeed, [.idle, .waver, .buy].contains(near[k + 1].act) { continue }
            if Rx.has(after, p.onTheWay) {
                aside = aside ?? d
                continue
            }
            return d
        }
        return aside ?? wavered
    }

    /// 남이 일부만 낸 돈인가(「한정식 22만 원 형이 절반 냈다」) — 나머지가 누구의 것인지는 말하지 않았다.
    func isPartly(in area: Range<Int>) -> Bool { deed(in: area).map { $0.act == .pay && Rx.has(text.lead(to: $0.range.lowerBound, from: 0), p.partly) } ?? false }

    private func judge(_ d: Deed, _ who: Who?, _ whom: Who?) -> Verdict {
        guard d.act.moves else { return .notMine }
        let isHeard = Rx.has(text.after(d.at), p.hearsay)
        // 「동생이 취직해서 나한테 10만 원 줬다」 — 나한테 온 일은 남이 한 일이다
        if whom == .me, who != .me, let way = d.act.theirs(toMe: true) { return .mine(way) }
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
            if whom == nil, isCharged(d) { return .mine(.outgoing) }
            guard let way = d.act.theirs(toMe: false), whom != .other, !isHeard else { return .notMine }
            return .mine(way)
        }
    }

    /// 판 사람이 나에게서 받은 값인가(「사장님이 6만 원만 받으셨다」) — 「동생이 용돈 5만 원 받았다」와 「사장님이 2만 원 벌었다」는 그 사람의 돈이다.
    private func isCharged(_ d: Deed) -> Bool {
        guard d.act == .take, Rx.has(text[d.range], p.charged), !Rx.has(text.lead(to: d.at, from: 0), p.incomeNoun) else { return false }
        return Rx.has(text[d.range], p.onlyTook) || text.wordsBefore(d.at).contains { Rx.has($0.text, p.seller) }
    }

    /// 벌여 말한 앞 금액에서 본 그 일의 뜻 — 임자와 받는 이를 앞 금액의 자리에서 찾는다(「형은 3만 원, 나는 2만 원 냈다」의 3만 원은 형의 돈이다).
    /// 임자가 마지막 금액(`end` 에서 끝난다) 뒤에 섰으면 함께 한 일이고(「3만 원과 5천 원을 친구가 냈다」), 두 금액 사이에 섰으면 앞 금액의 일이 아니다(「커피 4천 원, 엄마가 용돈 5만 원 줬다」).
    func shared(_ d: Deed, from i: Int, past end: Int) -> Verdict? {
        var who = doer(d.act, before: i)
        if who == nil, let last = doer(of: d), last != .me {
            guard text.wordsBefore(d.at).contains(where: { $0.range.lowerBound >= end && named($0.text, d.act) != nil }) else { return last == .other ? nil : judge(d, nil, receiver(before: i)) }
            who = last
        }
        return judge(d, who, receiver(before: i) ?? receiver(of: d, until: d.range.upperBound))
    }

    // ── 한 사람

    /// 일을 한 사람 — 말하지 않았거나 다른 풀이말의 임자이면 nil.
    private func doer(of d: Deed) -> Who? {
        if Rx.has(text.word(d.at).text, p.honored) || Rx.has(text.after(d.at), p.honoredNext) || Rx.has(text[d.range], p.arrives) { return .other }
        let who = doer(d.act, before: d.at, from: d.range.lowerBound, isHumble: Rx.has(text.word(d.at).text, p.humble))
        // 「친구가 급하다고 50만 원 빌려 갔다」 — 가져간 사람은 남이다
        if d.act == .borrow, who != .me, Rx.has(text.after(d.at), p.away) { return .other }
        return who
    }

    /// `start` 는 그 일의 꼴이 시작한 자리다 — 꼴 안의 이음말(「3만 원 주고 신발 샀다」)은 마디를 끊지 않는다.
    private func doer(_ act: Act, before i: Int, from start: Int? = nil, isHumble: Bool = false) -> Who? {
        let isHonored = Rx.has(text.word(i).text, p.honored)
        var passed = Passed(), next = ""
        let before = text.wordsBefore(i)
        for (k, w) in before.enumerated() {
            // 「우리 가족이 냈다」
            let isUs = Rx.has(w.text, p.usAs) && k + 1 < before.count && Rx.has(before[k + 1].text, p.us)
            if isUs || Rx.has(w.text, p.meDoer) { return passed.via == nil ? .me : nil }
            // 「학원에서 5만 원 돌려줬다」 — 돈을 돌려준 곳은 남이다
            if act == .repay, passed.via == nil, Rx.has(w.text, p.place), receiver(before: i) == nil { return .other }
            if passed.via == nil, !isHumble, isWholeRow(w) { return passed.isCaused ? .unclear : .other }
            if let who = named(w.text, act), !isOwner(w.text, of: next) {
                // 「오빠가 대준 학원비 갚았다 · 친구가 추천한 집에서 샀다」 — 꾸미는 말의 임자다
                if passed.via == nil, Rx.has(next, p.relative) { return nil }
                // 「나랑 형이 10만 원씩 냈다」
                if passed.via == nil, k + 1 < before.count, Rx.has(before[k + 1].text, p.withMe) { return .me }
                // 「이모가 50만 원 부쳐 드림」 — 드린 사람은 나다(「지훈이가 할머니께 드렸다」는 지훈이다)
                return owner(who, isYounger: isYounger(w.text), act, passed, isHumble: isHumble, isToMe: isHumble && receiver(before: i) == nil)
            }
            if !pass(w, act, isHonored: isHonored, isNext: k == 0, from: start, &passed) { break }
            next = w.text
        }
        // 「빌려준 5만 원을 갚았다 · 작년에 빌려 간 6만 원 드디어 돌려줬다」 — 내가 빌려준 돈은 남이 갚는다
        return passed.via == .lend && act == .repay || [.repay, .give].contains(act) && Rx.has(text.lead(to: i, from: 0), p.lentOut) ? .other : nil
    }

    /// 거슬러 오다 만난 사람이 그 일의 임자인가 — 사이에 지난 말이 가른다.
    private func owner(_ who: Who, isYounger: Bool, _ act: Act, _ passed: Passed, isHumble: Bool, isToMe: Bool) -> Who? {
        // 「엄마가 준 용돈으로 샀다」의 엄마는 준 사람이다 — 빌려 간 돈만 그 사람이 돌려준다(「지훈이가 빌려간 2만 원 돌려줌」)
        if let via = passed.via { return via == .borrow && [.repay, .give].contains(act) ? .other : nil }
        // 「할머니가 놀러 와서 용돈 줬다」 — 놀러 온 손아래 사람에게는 내가 준다
        if passed.hasCome { return act == .give && !isHumble && !isYounger ? .other : nil }
        if isToMe { return isYounger ? .unclear : nil }
        if passed.isCaused, !passed.isCarried, isYounger, act == .give { return nil }
        return passed.isQuoted || passed.isCarried || passed.isCaused ? .unclear : who
    }

    /// 임자를 찾아 지나는 말을 적는다 — 마디가 끊겨 더 거슬러 보지 않으면 false.
    private func pass(_ w: MoneyText.Word, _ act: Act, isHonored: Bool, isNext: Bool, from start: Int?, _ passed: inout Passed) -> Bool {
        if Rx.has(w.text, p.asks) {
            passed.via = passed.via ?? .idle
        } else if Hangul.final(w.text.last ?? " ") == Self.adnominal, let front = deeds.said(in: w.range).first {
            passed.via = front.act
        } else if Rx.has(w.text, p.states) {
            passed.isQuoted = true
        } else if Rx.has(w.text, p.came) {
            passed.hasCome = true
        } else if Rx.has(w.text, p.carries), isHonored || !Rx.has(w.text, p.honored) {
            passed.isCarried = true
        } else if act == .give && isCause(w.text) || !isNext && w.range.lowerBound < start ?? .max && deeds.said(in: w.range).isEmpty && Self.isLinked(w.text, p) {
            // 「지원해 줬다」의 지원해는 준 일과 한 풀이말이다
            passed.isCaused = true
        } else if closes(w.text), w.range.lowerBound < start ?? .max {
            return false
        }
        return true
    }

    /// 받은 사람 — 말하지 않았으면 nil.
    private func receiver(of d: Deed, until end: Int) -> Who? {
        if let who = receiver(before: d.at) { return who }
        // 「줬어 조카한테」 — 이은 말 뒤의 받는 이는 다음 일의 것이다(「줬고 조카한테 …」)
        let from = text.word(d.at).range.upperBound
        guard from < end, !Rx.has(text.after(d.range.upperBound), p.linked) else { return nil }
        let to = text[from..<end].split { !Hangul.isWord($0) }.lazy.map(String.init).first { Rx.has($0, p.toWhom) }
        return to.map { Rx.has($0, p.me) ? .me : .other }
    }

    private func receiver(before i: Int) -> Who? {
        var isHand = false
        for w in text.wordsBefore(i) {
            // 「조카 손에 만 원 쥐여 줬다」
            if isHand { return Rx.has(w.text, p.ownHand) ? .me : PeopleReader.isPerson(w.text, text.words.people) ? .other : nil }
            isHand = Rx.has(w.text, p.inHand)
            if Rx.has(w.text, p.me) { return .me }
            if Rx.has(w.text, p.toWhom) || isCrowd(w.text) { return .other }
            if deeds.said(in: w.range).isEmpty, closes(w.text) { break }
        }
        return isMoneyOwned(before: i) ? .other : nil
    }

    /// 임자 뒤에 토씨 없이 선 받는 이가 있나(「엄마가 동생 용돈 3만 원 줬다」) — 금액에 딸린 돈 이름의 주인이다.
    private func isMoneyOwned(before i: Int) -> Bool {
        let people = text.words.people
        var next = "", later = "", isOwned = false
        for w in text.wordsBefore(i) {
            if isOwned, Rx.has(w.text, p.meDoer) || PeopleReader.subject(w.text, people) != nil { return true }
            let isSum = Rx.has(next + " ", p.moneyLead) && later.first.map { Rx.has(String($0), p.numberTail) } ?? false
            if isSum, PeopleReader.person(w.text, people) != nil { isOwned = true } else if closes(w.text) { return false }
            (later, next) = (next, w.text)
        }
        return false
    }

    /// 토씨 없이 선 받는 이들인가(「할아버지가 손주들 만 원씩 주셨다」).
    private func isCrowd(_ word: String) -> Bool { word.hasSuffix(text.words.people.plural) && PeopleReader.person(String(word.dropLast()), text.words.people) != nil }

    private func closes(_ word: String) -> Bool { Rx.has(word, p.closes) && !Rx.has(word, p.keepsDoer) }

    /// 「서」 없이 이은 풀이말인가(「친절해 · 바뀌어 · 고장 나」) — 임자가 이 풀이말의 것인지 뒤엣것의 것인지 갈린다. 「…아 · …어」는 받침 뒤에서만 본다(「영어 · 연어」처럼 ㅇ · ㄴ 뒤의 것은 이름씨가 흔하다).
    static func isLinked(_ word: String, _ p: FactWords.Patterns) -> Bool {
        if Rx.has(word, p.linking) { return true }
        guard Rx.has(word, p.linkingEnd), let last = word.dropLast().last, let final = Hangul.final(last) else { return false }
        return final != 0 && final != adnominal && final != 21 && !Rx.has(word, p.notLinking)
    }

    /// 나 아닌 임자 — 「엄마가 · 지훈이가 · 민수는 · 회사가」. 「회사에서」는 준 일의 임자일 때만이다(「은행에서 빌렸다」). 임자가 아니면 nil.
    /// 토씨 없이 부른 이름(「하준이 신발 사 줬다」)과 낱말표에 없는 임자(「손녀딸이 스카프 사 줬다」)는 흐리다.
    private func named(_ word: String, _ act: Act) -> Who? {
        let people = text.words.people
        if Rx.has(word, p.someone) || [.give, .repay, .lend].contains(act) && (Rx.has(word, p.payer) || Rx.has(word, p.stranger)) { return .other }
        if PeopleReader.subject(word, people) != nil {
            let name = PeopleReader.called(word, people)
            // 성까지 부른 이름 뒤의 「이」는 임자 토씨다(「김민준이 3만 원 줬다」)
            return name != word && name.count == 2 && PeopleReader.isGivenName(name, people) ? .unclear : .other
        }
        if PeopleReader.isFolk(word, people) { return .other }
        // 「도윤씨 3만 원 보내 줌」 — 준 사람인지 받은 사람인지 갈린다
        if [.give, .repay, .lend].contains(act), word.hasSuffix(people.mister), PeopleReader.untitled(word, people) != nil { return .unclear }
        return [.buy, .pay, .sell, .rent].contains(act) && Rx.has(word, p.stranger) ? .unclear : nil
    }

    /// 준 까닭을 말한 이음말인가(「언니가 취직해서 용돈 줬다」) — 돈을 치른 까닭이면(「지수가 계산해서 만 원 보냈다」) 준 사람은 나다.
    private func isCause(_ word: String) -> Bool { Rx.has(word, p.causes) && !Rx.has(word, p.keepsDoer) && !Rx.has(word, p.pays) }

    /// 임자가 아니라 뒷말의 주인으로 선 이름인가(「지훈이 생일 · 재민이 어머님」).
    private func isOwner(_ word: String, of next: String) -> Bool {
        let name = PeopleReader.called(word, text.words.people)
        guard name != word else { return false }
        return Rx.has(next, p.ownEvent) || PeopleReader.isGivenName(name, text.words.people) && PeopleReader.isPerson(next, text.words.people)
    }

    /// 이름을 댄 사람만큼의 수를 말한 임자인가(「태호, 준기, 성훈 셋이 모아서」) — 나는 들지 않았다(「민수랑 지현이랑 셋이」에는 들었다).
    private func isWholeRow(_ w: MoneyText.Word) -> Bool {
        guard let n = Rx.groups(w.text, p.counted)?.first, let count = NumberWords.shared.native(n) ?? Int(n), count > 1 else { return false }
        return PeopleReader(text.lead(to: w.range.lowerBound, from: 0), words: text.words).lastRow() == count
    }

    private func isYounger(_ word: String) -> Bool { Rx.has(word, p.kid) || PeopleReader.subject(word, text.words.people).map(text.words.people.younger.contains) ?? false }
}
