import Foundation
import SpokenBase

// 임자를 찾는 걷기 — 풀이말 앞의 낱말을 가까운 것부터 본다. 건네거나 사 온 일의 임자도 여기서 함께 읽는다.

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
        /// 사람이 하는 일로 꾸민 말(「하는 · 이사 간 · 먹을」)을 지났고 그 임자를 아직 만나지 않았다.
        var isDoing = false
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

    /// 이름씨를 꾸미는 풀이말의 받침(「준 · 빌려간 · 꿨던」의 ㄴ).
    private static let adnominal = 4
    /// 풀이말의 꼴을 보는 둘레 — 낱말 앞(「사 가지고 왔」)과 뒤의 글자 수.
    private static let verbLead = 8, verbTail = 4

    // ── 한 사람

    /// 일을 한 사람 — 말하지 않았거나 다른 풀이말의 임자이면 nil.
    func doer(of d: Deed) -> Who? {
        if isHonored(d) || Rx.has(text[d.range], p.arrives) { return .other }
        let isSeen = Rx.has(text.word(d.at).text, p.witnessed)
        let who = doer(d.act, before: d.at, from: d.range.lowerBound, isHumble: Rx.has(text.word(d.at).text, p.humble), handing: handing(d))
        // 「친구가 급하다고 50만 원 빌려 갔다」 — 가져간 사람은 남이다
        if d.act == .borrow, who != .me, Rx.has(text.after(d.at), p.away) { return .other }
        // 「3만 원 주더라」 — 본 일을 옮긴 말이면 남이 했다 · 「3만 원 냈다 이모가」
        if isSeen, who == .unclear { return .other }
        return who ?? (isSeen ? .other : Rx.groups(text.after(text.word(d.at).range.upperBound), p.afterDoer)?.first.flatMap { named($0, d.act) })
    }

    /// 높여 말한 풀이말인가(「내셨다 · 주고 가셨다」) — 남이 한 일이다.
    func isHonored(_ d: Deed) -> Bool { Rx.has(text.word(d.at).text, p.honored) || Rx.has(text.after(d.at), p.honoredNext) }

    /// `start` 는 그 일의 꼴이 시작한 자리다 — 꼴 안의 이음말(「3만 원 주고 신발 샀다」)은 마디를 끊지 않는다.
    func doer(_ act: Act, before i: Int, from start: Int? = nil, isHumble: Bool = false, handing: Handing = Handing()) -> Who? {
        let isHonored = Rx.has(text.word(i).text, p.honored), told = text[min(start ?? i, i)..<i + 1], whom = receiver(before: i), before = text.wordsBefore(i), inner = isHumble ? nil : inner(before, act)
        if let who = inner?.doer { return who }
        var passed = Passed(), next = "", rows = NameRows()
        // 「친구가 택시비 5천 원까지 해서 3만 원 냈다」 — 값을 더한 말은 마디를 끊지 않는다 · 「민재, 여울이, 지훈이한테」의 여울이는 받는 이다
        for (k, w) in before.enumerated() where !rows.at.contains(k) && inner?.words.contains(k) != true && !Rx.has(text.lead(to: w.range.upperBound, from: 0), p.summing) {
            defer {
                note(w, isNext: k == 0, handing, &passed)
                next = w.text
            }
            gather(&rows, at: k, of: before, until: i)
            let isMe = isMyself(k, of: before), isModified = Rx.has(next, p.relative) && !Rx.has(next, p.plainLook) || passed.isDoing && [.pay, .buy].contains(act) && Rx.has(w.text, p.subjectTail)
            // 「내가 도와줘서 고맙다고 3만 원 줬다」 — 고마워한 사람이 줬다 · 「내가 취직해서 나한테 3만 원 줬다」 — 받은 사람이 나면 까닭의 임자인 나는 준 사람이 아니다
            if isMe, passed.via == nil, !isModified { return passed.isThanked || whom == .me && [.give, .repay, .lend].contains(act) && isReason(before.prefix(k)) ? .other : .me }
            if let who = giver(w, after: before.dropFirst(k + 1), handing, passed, whom) { return who }
            if Rx.has(next, p.thanks), Rx.has(w.text, p.reasoned) {
                passed.isThanked = true
                continue
            }
            // 「학원에서 5만 원 돌려줬다」 — 돈을 돌려준 곳은 남이다(「모임에서 갚았다」의 모임은 일이 있던 자리다)
            if act == .repay, passed.via == nil || passed.via == .pay, whom == nil, Rx.has(w.text, p.placeWord), Rx.has(told, p.returns) { return !isAdnominal(next) || Rx.has(next, p.overpaid) ? .other : passed.via == nil ? nil : .unclear }
            if passed.via == nil, !isHumble, let isNamed = isNamedCount(w) {
                // 「친구 둘이 3만 원씩 냈고」 — 나를 넣어 세었는지 갈린다 · 「다은이, 시현이, 준우 셋이 놀러 와서 떡볶이 시켜 줬다」 — 놀러 온 이들에게 내가 했다
                return !isNamed && act == .pay ? .unclear : passed.hasCome ? nil : passed.isCaused ? .unclear : .other
            }
            if let who = isMe ? .me : isPlace(w.text, act, whom, told, isNext: k == 0) ? nil : named(w.text, act, whom, at: before.prefix(k).allSatisfy(isPayerGap) ? i : nil) ?? homeDoer(k, of: before), !isOwner(w.text, of: next) {
                // 「지훈이가 내가 낸 밥값을 보내 줬다 · 오빠가 대준 학원비 갚았다 · 친구가 추천한 집에서 샀다」 — 꾸미는 말의 임자다. 그 일을 한 사람은 더 앞에 선다
                if passed.via != nil || isModified {
                    guard skip(w.text, act, isMe: isMe, &passed) else { return .other }
                    continue
                }
                return claimed(who, w.text, after: before.dropFirst(k + 1).first, act, passed, isHumble: isHumble, whom)
            }
            guard pass(w, after: before.dropFirst(k + 1).first, act, isHonored: isHonored, isNext: k == 0, from: start, &passed) else {
                // 「누나가 택시 타고 가라고 2만 원 쥐여줬어 · 나래가 유명한 케이크 사 왔더라」 — 마디를 끊는 말 너머의 임자를 본다
                return giverBeyond(before.dropFirst(k), handing, passed, whom) ?? unfound(act, before: i, passed, rows)
            }
        }
        return unfound(act, before: i, passed, rows)
    }

    /// 걷기의 `k` 번째 낱말이 나인가 — 「우리 가족이 냈다」는 나이고, 「나 대신 · 내 줬어」의 나는 내는 일을 한 사람이 아니다.
    private func isMyself(_ k: Int, of before: [SpokenWord]) -> Bool {
        let w = before[k]
        if Rx.has(w.text, p.usAs), let front = before.dropFirst(k + 1).first, Rx.has(front.text, p.us) { return true }
        return Rx.has(w.text, p.meDoer) && !Rx.has(text.after(w.range.lowerBound), p.forMe)
    }

    /// 「내가」와 「나한테」 사이에 끝난 마디가 있나(「내가 취직해서 나한테 · 내가 고생했다고 나한테」).
    private func isReason(_ passed: ArraySlice<SpokenWord>) -> Bool {
        passed.drop { !Rx.has($0.text, p.me) }.contains { Rx.has($0.text, p.saidEnd) || Self.isLinked($0.text, p) }
    }

    /// 「이모네 집이 · 언니 집은」 — 앞말의 집이 한 일이다. 「은 · 는」이면 그 집에 한 일일 수도 있어 갈린다.
    private func homeDoer(_ k: Int, of before: [SpokenWord]) -> Who? {
        let people = text.words.people
        guard Rx.has(before[k].text, p.usAs), let front = before.dropFirst(k + 1).first?.text, PeopleReader.personWord(front.hasSuffix(people.household) ? String(front.dropLast()) : front, people) != nil else { return nil }
        return Rx.has(before[k].text, p.topic) ? .unclear : .other
    }

    /// 걷기가 만난 임자로 답을 낸다(`front` 는 그 앞의 낱말) — 「나랑 형이 10만 원씩 냈다」는 나를 넣은 일이다.
    private func claimed(_ who: Who, _ word: String, after front: SpokenWord?, _ act: Act, _ passed: Passed, isHumble: Bool, _ whom: Who?) -> Who? {
        if passed.via == nil, let front, Rx.has(front.text, p.withMe) { return .me }
        // 「이모가 50만 원 부쳐 드림」 — 드린 사람은 나다(「지훈이가 할머니께 드렸다」는 지훈이다)
        return owner(who, isYounger: isYounger(word), act, passed, isHumble: isHumble, whom)
    }

    /// 임자를 만나지 못한 걷기의 답 — 「빌려준 5만 원을 갚았다 · 작년에 빌려 간 6만 원 드디어 돌려줬다」처럼 내가 빌려준 돈은 남이 갚는다.
    private func unfound(_ act: Act, before i: Int, _ passed: Passed, _ rows: NameRows) -> Who? {
        if rows.isEither { return .unclear }
        let isPaidBack = (passed.via == .lend || passed.isLent) && act == .repay
        return isPaidBack || [.repay, .give].contains(act) && Rx.has(text.lead(to: i, from: 0), p.lentOut) ? .other : nil
    }

    /// 꾸미는 말의 임자를 지난다 — 빌려 간 돈은 그 사람이 돌려주므로(「지훈이가 빌려간 2만 원 돌려줌」) 지나지 않고 false.
    private func skip(_ word: String, _ act: Act, isMe: Bool, _ passed: inout Passed) -> Bool {
        if passed.via == .borrow, [.repay, .give].contains(act), !Rx.has(word, p.placeWord), !isMe { return false }
        passed.isLent = passed.isLent || passed.via == .lend && isMe
        passed.via = nil
        passed.isDoing = false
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
    func isAdnominal(_ word: String) -> Bool { word.last.flatMap(Hangul.final) == Self.adnominal && !Rx.has(word, p.moneyWord) }

    /// 거슬러 오다 만난 사람이 그 일의 임자인가 — 사이에 지난 말이 가른다.
    private func owner(_ who: Who, isYounger: Bool, _ act: Act, _ passed: Passed, isHumble: Bool, _ whom: Who?) -> Who? {
        // 「할머니가 놀러 와서 용돈 줬다」 — 놀러 온 손아래 사람에게는 내가 준다(「동생이 놀러 와서 아빠에게 줬다」는 동생이 줬다)
        if passed.hasCome { return act == .repay || act == .give && !isHumble && (!isYounger || whom != nil) ? .other : nil }
        if isHumble, whom == nil { return isYounger ? .unclear : nil }
        if passed.isHeard, act == .give, whom == nil { return nil }
        if passed.isAround, isYounger, whom == nil { return .unclear }
        if passed.isCaused, !passed.isCarried, isYounger, [.give, .pay, .buy].contains(act) { return nil }
        return passed.isQuoted || passed.isCarried || passed.isCaused || passed.isThanked ? .unclear : who
    }

    /// 임자를 찾아 지나는 말을 적는다 — 마디가 끊겨 더 거슬러 보지 않으면 false.
    private func pass(_ w: SpokenWord, after front: SpokenWord?, _ act: Act, isHonored: Bool, isNext: Bool, from start: Int?, _ passed: inout Passed) -> Bool {
        // 「아들이 첫 월급 탔다고 20만 원 줬다」 — 번 사람이 준 사람이다
        if let front, Rx.has(w.text, p.earned), Rx.has(front.text, p.incomeNoun) { return true }
        // 「기념일이라고 책 사라며 3만 원 줬다」 — 쓸 곳을 시킨 사람이 준 사람이다
        if act == .give, Rx.has(w.text, p.bids) { passed.isBid = true }
        if Rx.has(w.text, p.asks) {
            passed.via = passed.via ?? .idle
        } else if Hangul.final(w.text.last ?? " ") == Self.adnominal, let front = deeds.said(in: w.range).first ?? gone(w) {
            passed.via = front.act
        } else if Rx.has(w.text, p.states) {
            // 「회사에서 명절이라고 10만 원 줬다」 — 날을 대고 준 곳이 낸 돈이다
            let isPayers = Rx.has(w.text, p.occasion) && text.wordsBefore(w.range.lowerBound).first.map { Rx.has($0.text, p.payer) } ?? false
            // 「동생이 결혼한다고 냉장고 사라고」 — 큰일을 치르는 사람에게 내가 시킨 말일 수도 있다
            passed.isQuoted = passed.isQuoted || !isPayers && (!passed.isBid || Rx.has(text.lead(to: w.range.upperBound, from: 0), p.eventTold))
        } else if hasCome(w) {
            passed.hasCome = true
        } else if Rx.has(w.text, p.carries), isHonored || !Rx.has(w.text, p.honored) {
            passed.isCarried = true
        } else if [.give, .repay].contains(act) && isCause(w.text) || !isNext && w.range.lowerBound < start ?? .max && deeds.said(in: w.range).isEmpty && Self.isLinked(w.text, p) {
            // 「지원해 줬다」의 지원해는 준 일과 한 풀이말이다
            passed.isCaused = true
        } else if Rx.has(w.text, p.whiling) || Rx.has(w.text, p.needing), act != .take || !Rx.has(w.text, p.needing) {
            // 「이모가 웃으면서 5만 원 줬다 · 전화하더니 보냈다」 — 이렇게 이은 두 일은 한 사람이 한다(「결혼하면서 · 급하다면서」는 받을 까닭이기도 해 갈린다)
            passed.isCaused = passed.isCaused || Rx.has(w.text, p.needing)
        } else if closes(w.text) || passed.isSent && Rx.has(w.text, p.amongThem), w.range.lowerBound < start ?? .max {
            // 「애들이 지들끼리 먹으라고 3만 원 줬어」 — 「끼리」 앞의 임자는 먹을 사람들이다
            return false
        }
        return true
    }

    /// 띄어 쓴 「빌려 간」의 간인가 — 앞말과 한 풀이말이니 앞말의 일이다.
    private func gone(_ w: SpokenWord) -> Deed? {
        guard Rx.has(w.text, p.gone), let front = text.wordsBefore(w.range.lowerBound).first else { return nil }
        return deeds.said(in: front.range).first
    }

    func closes(_ word: String) -> Bool { Rx.has(word, p.closes) && ![p.keepsDoer, p.plainLook].contains { Rx.has(word, $0) } }

    /// 임자와 풀이말 사이에 서도 그 임자의 일인 말인가 — 금액 · 어찌말이거나 산 물건의 이름이다(「지수가 케이크 3만 원에 샀다」).
    private func isPayerGap(_ w: SpokenWord) -> Bool {
        [p.payerGap, p.goodsWord].contains { Rx.has(w.text, $0) } || !closes(w.text) && !Self.isLinked(w.text, p) && ![p.saidEnd, p.adorns, p.relative, p.doingMod].contains { Rx.has(w.text, $0) } && Goods(w.text, words: text.words) != nil
    }

    /// 「서」 없이 이은 풀이말인가(「친절해 · 바뀌어 · 고장 나」) — 임자가 이 풀이말의 것인지 뒤엣것의 것인지 갈린다. 「…아 · …어」는 받침 뒤에서만 본다(「영어 · 연어」처럼 ㅇ · ㄴ 뒤의 것은 이름씨가 흔하다).
    static func isLinked(_ word: String, _ p: FactWords.Patterns) -> Bool {
        if Rx.has(word, p.linking) { return true }
        guard Rx.has(word, p.linkingEnd), let last = word.dropLast().last, let final = Hangul.final(last) else { return false }
        return final != 0 && final != adnominal && final != 21 && !Rx.has(word, p.notLinking)
    }

    /// 나 아닌 임자 — 「엄마가 · 지훈이가 · 민수는 · 회사가」. 「회사에서」는 준 일의 임자일 때만이다(「은행에서 빌렸다」). 임자가 아니면 nil.
    /// 토씨 없이 부른 이름(「하준이 신발 사 줬다」)과 낱말표에 없는 임자(「손녀딸이 스카프 사 줬다」)는 흐리다.
    /// `i` 는 임자와 풀이말 사이에 금액 · 부림말 · 어찌말만 섰을 때 그 풀이말의 자리다.
    func named(_ word: String, _ act: Act, _ whom: Who? = nil, at i: Int? = nil) -> Who? {
        let people = text.words.people
        if Rx.has(word, p.someone) || [.give, .repay, .lend, .pay].contains(act) && Rx.has(word, p.payer) || [.give, .repay, .lend].contains(act) && Rx.has(word, p.stranger) { return .other }
        // 「시댁은 30만 원 냈다 · 이모네는 3만 원 보냈다」 — 그 집이 한 일인지 그 집에 한 일인지 갈린다
        if [.give, .repay, .lend, .pay].contains(act), Rx.has(word, p.kinHome) { return .unclear }
        if PeopleReader.subjectWord(word, people) != nil {
            if [.give, .repay, .lend].contains(act), Rx.has(word, p.homeTopic) { return .unclear }
            let name = PeopleReader.called(word, people)
            // 성까지 부른 이름 뒤의 「이」는 임자 토씨다(「김민준이 3만 원 줬다」)
            return name != word && name.count == 2 && PeopleReader.isGivenName(name, people) ? .unclear : .other
        }
        if PeopleReader.isFolk(word, people) { return .other }
        // 「지수가 3만 원 냈다 · 정지선이 3만 원 냈다」 — 낱말과 꼴이 같은 이름도 돈을 치른 임자로 서면 사람이다(「진주는 3만 원에 샀다」의 진주는 산 것이기도 하다)
        // 낱말로 더 쓰는 이름(「배수지가 3만 원 줬다」)은 치른 일에서만 사람이고 준 일에서는 갈린다
        let isWordy = [.give, .repay, .lend].contains(act) && people.notName.contains(String(word.dropLast()))
        if let i, !isWordy, [p.pays, p.spends].contains(where: { Rx.has(text.word(i).text, $0) }) {
            if PeopleReader.isNamedPayer(word, text.words, isDues: Rx.has(text.lead(to: i, from: 0), p.dues)) { return .other }
            if let isName = PeopleReader.isCalledDoer(word, text.words) { return isName ? .other : .unclear }
        }
        // 「이모만 3만 원 줬다」 — 준 사람인지 받은 사람인지 갈린다
        if let who = Rx.groups(word, p.onlyHim), PeopleReader.personWord(who[0], people) != nil { return [.pay, .buy].contains(act) && !who[1].isEmpty ? .other : .unclear }
        // 「지수가 민수에게 3만 원 줬다」 — 받는 이를 말했으면 낱말이기도 한 이름도 준 사람이다
        if whom != nil, [.give, .repay, .lend].contains(act), PeopleReader.isNamedToo(word, people) { return .other }
        if [.give, .repay, .lend].contains(act) {
            // 「도윤씨 3만 원 보내 줌」 — 준 사람인지 받은 사람인지 갈린다
            if word.hasSuffix(people.mister), PeopleReader.untitled(word, people) != nil { return .unclear }
            if people.subjectMarks.contains(where: { word.hasSuffix($0) && PeopleReader.isFullName(String(word.dropLast($0.count)), people) }) || Rx.has(word, p.subjectTail) && PeopleReader.isNamedToo(word, people) { return .unclear }
        }
        return [.buy, .pay, .sell, .rent].contains(act) && Rx.has(word, p.stranger) ? .unclear : nil
    }

    /// 그 사람의 사정이나 준 까닭을 말한 이음말인가(「언니가 취직해서 · 엄마가 바빠서」) — 챙겨 줄 일이거나 돈을 치렀거나 덕을 본 까닭이면(「생일이라 · 아파서 · 계산해서 · 도와줘서 만 원 보냈다」) 준 사람은 나다.
    private func isCause(_ word: String) -> Bool { isSince(word) && ![p.needCause, p.pays, p.favored].contains { Rx.has(word, $0) } }

    /// 임자가 아니라 뒷말의 주인으로 선 이름인가(「지훈이 생일 · 재민이 어머님」).
    private func isOwner(_ word: String, of next: String) -> Bool {
        let name = PeopleReader.called(word, text.words.people)
        // 「삼촌이 생일 선물로 3만 원 줬다」 — 호칭 뒤의 「이」는 임자 토씨다
        guard name != word, !PeopleReader.isKin(name, text.words.people) else { return false }
        return Rx.has(next, p.ownEvent) || PeopleReader.isGivenName(name, text.words.people) && PeopleReader.isPerson(next, text.words.people)
    }

    /// 남들만 센 수로 끝난 임자(「다은이, 시현이, 준우 셋이 · 친구 둘이」)가 그 수만큼 이름을 댔나 — 그런 임자가 아니면 nil.
    private func isNamedCount(_ w: SpokenWord) -> Bool? {
        guard Rx.has(w.text, p.headEnd), case .theirs(_, let isNamed)? = Headcount(endOf: text.lead(to: w.range.upperBound, from: 0), words: text.words) else { return nil }
        return isNamed
    }

    private func isYounger(_ word: String) -> Bool { Rx.has(word, p.kid) || PeopleReader.subjectWord(word, text.words.people).map { who in text.words.people.younger.contains(where: who.hasSuffix) } ?? false }

    // ── 건네거나 사 온 일

    /// 풀이말 둘레에서 건네거나 사 온 꼴을 본다.
    private func handing(_ d: Deed) -> Handing {
        // 「누나가 생일이라고 2만 원 드렸어」 — 드린 돈은 누나가 윗사람에게 낸 것이라 내게 건넨 것이 아니다
        guard [.give, .repay, .buy].contains(d.act), d.act != .give || !Rx.has(text.word(d.at).text, p.humble) else { return Handing() }
        let word = text.wordRange(d.at), sentence = text.sentence(d.at)
        var from = max(sentence.lowerBound, word.lowerBound - Self.verbLead)
        while from > sentence.lowerBound, Hangul.isWord(text.c[from - 1]) { from -= 1 }
        let near = text[from..<min(sentence.upperBound, word.upperBound + Self.verbTail)]
        func says(_ pattern: String) -> Bool {
            Rx.all(near, pattern).contains { r in
                (from + near.distance(from: near.startIndex, to: r.lowerBound)..<from + near.distance(from: near.startIndex, to: r.upperBound)).contains(d.at)
            }
        }
        return d.act == .buy ? Handing(isBrought: says(p.boughtVerb)) : Handing(isHandOver: says(p.handVerb), isGiven: says(p.givenVerb))
    }

    /// 지나는 낱말에서 건네며 한 말과 마디를 잇거나 끊는 말을 적는다 — 풀이말 바로 앞의 낱말(「용돈 줬어 · 입금해 줬어」)은 풀이말의 것이다.
    private func note(_ w: SpokenWord, isNext: Bool, _ handing: Handing, _ passed: inout Passed) {
        if Rx.has(w.text, p.quoting) {
            passed.isSent = passed.isSent || passed.isPlain && handing.isGiven
        } else if !isNext, !Rx.has(w.text, p.plainWord) {
            passed.isPlain = false
        }
        // 「누나가 늦었지만 케이크 사 왔더라」 — 사 온 일은 「…지만」 너머의 임자도 그 사람이다
        passed.isJoined = passed.isJoined || Rx.has(w.text, p.joins) || Rx.has(w.text, p.clauseEnd) && !(handing.isBrought && Rx.has(w.text, p.butEnd))
        passed.isCut = passed.isCut || isBarred(w)
        passed.isHeard = passed.isHeard || isHeard(w)
        passed.isDoing = passed.isDoing || Rx.has(w.text, p.doingMod)
        passed.isAround = passed.isAround || Rx.has(text.lead(to: w.range.upperBound, from: 0), p.aroundEvent)
        if isModifier(w.text, of: passed.next) { passed.modifier = w.text }
        // 「챙겨 먹으라고」의 챙겨는 건네며 한 말 안의 이음말이다
        let isSpoken = Rx.has(passed.next, p.quoting), isOwned = Rx.has(passed.next, p.newsEnd) && isNewsOwner(w.text)
        passed.next = w.text
        // 「웃으면서」는 임자가 하던 일이고 「고마워서」는 건넨 까닭이라 마디를 가르지 않는다
        let isNeeded = Rx.has(w.text, p.needing)
        guard !Rx.has(w.text, p.quoting), !Rx.has(w.text, p.feltFor), isNeeded || !Rx.has(w.text, p.whiling) else { return }
        // 「동생이 취직해 · 아들이 아파」 — 「서」 없이 이은 말도 까닭이다(「입금해 줬어」의 입금해는 풀이말이다)
        passed.isSince = passed.isSince || isNeeded || isSince(w.text) || Rx.has(w.text, p.jobEnd) || Rx.has(text.lead(to: w.range.upperBound, from: 0), p.eventTold) || !isNext && !isSpoken && Self.isLinked(w.text, p) && deeds.said(in: w.range).isEmpty
        passed.isSighted = passed.isSighted || Rx.has(w.text, p.sawEnd)
        // 「친구가 내 생일인데 · 엄마가 나 아파서」 — 까닭이 된 일의 주인을 따로 댔으면 앞의 임자가 챙겨 준 사람이다
        if isOwned { (passed.isNews, passed.isSince, passed.isLoose) = (false, false, false) }
        passed.isNews = passed.isNews || Rx.has(w.text, p.newsEnd) || Rx.has(w.text, p.amongThem)
        // 「아들이 시험 끝나고 타고 오라고」 — 손아래 사람이 한 일에 「…고」로 이은 말도 까닭과 같다
        let isThen = Rx.has(w.text, p.eventThen) || !isSpoken && Rx.has(w.text, p.thenEnd)
        passed.isLoose = passed.isLoose || isThen || Rx.has(w.text, p.looseEnd)
    }

    /// 바로 뒤에 말한 일(「생일인데 · 아프니까」)의 주인인가 — 나이거나 토씨 없이 선 사람이다(「조카 생일인데」).
    func isNewsOwner(_ word: String) -> Bool { Rx.has(word, p.ownsNews) || PeopleReader.personWord(word, text.words.people) != nil }

    /// 「…아서 · …어서」의 서로 끝나나 — 받침 뒤의 「서」(「원서 · 계약서」)는 이름씨고, 「모아서 · 챙겨서」는 임자가 하던 일이다.
    private func isSince(_ word: String) -> Bool { Rx.has(word, p.sinceEnd) && !Rx.has(word, p.keepsDoer) && word.dropLast().last.flatMap(Hangul.final) == 0 }

    /// 낱말 뒤에 쉼표가 섰거나(숫자 안의 것은 아니다) 남의 말을 듣고 한 까닭이 그 낱말에서 끝났나.
    private func isBarred(_ w: SpokenWord) -> Bool {
        w.comma && w.text.last?.isNumber != true || Rx.has(text.lead(to: w.range.upperBound, from: 0), p.toldReason)
    }

    /// 건네거나 사 온 일의 임자로 선 낱말(「누나가 · 집주인이 · 나래가」)이 내는 답, 아니면 nil — 건넨 일은 건네며 한 말 앞이거나, 마디를 잇지 않았고 남에게 건넨 것이 아닐 때다.
    private func giver(_ w: SpokenWord, _ handing: Handing, _ passed: Passed, _ whom: Who?) -> Who? {
        guard !passed.isCut, !isBarred(w) else { return nil }
        if handing.isBrought { return !passed.isJoined && passed.modifier == nil && Rx.groups(w.text, p.broughtTail).map { isName($0[0]) } ?? false ? .other : nil }
        let isHanded = passed.isSent || handing.isHandOver && !passed.isJoined && whom != .other
        // 「편지랑 같이 · 용돈 많이」의 「이」는 임자 토씨가 아니다
        guard isHanded, !passed.hasCome, let base = Rx.groups(w.text, p.subjectTail)?.first, named(w.text, .give) != nil || isName(base) else { return nil }
        // 「누나가 필요한 돈」은 누나에게 필요한 돈인지 누나가 준 필요한 돈인지 갈린다
        if let modifier = passed.modifier { return Rx.has(modifier, p.neededMod) && !isYounger(w.text) ? .unclear : nil }
        if passed.isAround, isYounger(w.text) { return .unclear }
        // 「아들이 아파서 택시 타고 오라고 · 누나가 늦었길래 · 친구가 생일인데 책 사라고」 — 손아래 사람이 겪었거나 내가 본 일이나 챙겨 줄 일이 까닭이면 내가 줬다
        if passed.isSighted || passed.isNews || passed.isClaused && isYounger(w.text) { return nil }
        // 「누나가 취직해서 밥 사 먹으라고」 — 준 까닭인지 받은 까닭인지 갈린다
        return passed.isSince ? .unclear : .other
    }

    /// 그 낱말이 건네거나 사 온 임자이면 그 답 — `front` 는 그 앞에 선 낱말들이다. 나를 넣은 일(「나랑 엄마가 케이크 사 왔어」)과 같은 마디 앞에 나를 댄 일은 건네받은 것이 아니다.
    private func giver(_ w: SpokenWord, after front: ArraySlice<SpokenWord>, _ handing: Handing, _ passed: Passed, _ whom: Who?) -> Who? {
        guard let who = giver(w, handing, passed, whom), !(front.first.map { Rx.has($0.text, p.withMe) } ?? false) else { return nil }
        return handing.isBrought || !isMineBehind(front, of: w, handing) ? who : nil
    }

    /// 「누나가 어제 부탁한 2만 원 · 누나가 사 온 케이크값」의 누나는 꾸미는 말의 임자다 — 「깨끗한 · 따뜻한」은 사람의 일이 아니고 「필요한 돈이라고」는 건네며 한 말이다.
    private func isModifier(_ word: String, of noun: String) -> Bool {
        Rx.has(word, p.relative) && !Rx.has(word, p.plainLook) && !Rx.has(noun, p.quoting) || Rx.has(word, p.askedMod) || Rx.has(word, p.cameMod)
    }

    /// 「할머니가 조카가 시험을 잘 봐서 …」의 조카는 까닭 마디의 임자다 — 바로 앞에 붙은 임자가 건넨 사람이다.
    private func outer(_ front: SpokenWord?, _ handing: Handing, _ passed: Passed, _ whom: Who?) -> Who? {
        guard let front, passed.isSent, passed.isClaused else { return nil }
        var passed = passed
        (passed.isSince, passed.isSighted, passed.isLoose, passed.isNews) = (false, false, false, false)
        (passed.next, passed.modifier) = ("", nil)
        return giver(front, handing, passed, whom)
    }

    /// 임자 낱말 앞의 같은 마디에 나를 댔나(「내가 동생이 부탁한 돈 보내줬어」) — 그러면 그 이름은 그 일의 임자가 아니다. 사 온 일에서 꾸미는 말 안의 나(「내가 좋아하는 누나가 … 사 왔더라」)는 치지 않는다.
    private func isMineBehind(_ front: ArraySlice<SpokenWord>, of giver: SpokenWord, _ handing: Handing) -> Bool {
        var next = giver.text
        for w in front {
            if Rx.has(w.text, p.clauseEnd) || Rx.has(w.text, p.afterThat) { return false }
            if Rx.has(w.text, p.myself), !(handing.isBrought && Rx.has(next, p.relative)) { return true }
            next = w.text
        }
        return false
    }

    /// 마디를 끊는 말 너머에 돈을 건네거나 물건을 사 온 사람이 섰으면 그 답 — 온 사람의 말이나 임자로 선 나를 먼저 만나면 nil.
    private func giverBeyond(_ front: ArraySlice<SpokenWord>, _ handing: Handing, _ passed: Passed, _ whom: Who?) -> Who? {
        guard handing.isHandOver || handing.isGiven || handing.isBrought else { return nil }
        var passed = passed
        for (k, w) in front.enumerated() {
            if hasCome(w) || Rx.has(w.text, p.meDoer) { return nil }
            // 손아래 사람이 까닭 마디의 임자면 그 바로 앞의 임자만 건넨 사람이다
            if passed.isClaused, isYounger(w.text) { return outer(front.dropFirst(k + 1).first, handing, passed, whom) }
            if let who = giver(w, handing, passed, whom) { return isMineBehind(front.dropFirst(k + 1), of: w, handing) ? nil : who }
            note(w, isNext: false, handing, &passed)
        }
        return nil
    }

    /// 토씨를 뗀 말이 사람인가 — 호칭 · 이름(낱말이기도 한 것까지)이다.
    func isName(_ word: String) -> Bool {
        let people = text.words.people, name = PeopleReader.called(word, people)
        return PeopleReader.isKin(word, people) || people.namesToo.contains(word) || people.namesToo.contains(name)
            || PeopleReader.isGivenName(name, people) || PeopleReader.isFullName(name, people)
    }
}
