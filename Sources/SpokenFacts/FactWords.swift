import Foundation
import SpokenBase

// 규칙 낱말 한 벌 — 모듈 자원 `Resources/words.json`(이 모듈의 낱말 · 꼴의 **정본**)을 한 번 읽어 든다.
//   꼴 안의 `{이름}` 은 같은 `patterns` 의 다른 꼴이나 수 낱말 표(`NumberWords.slots`)의 고름으로 바꿔 끼운다.
//   읽기가 실패하면 그 자리에서 멈춘다 — 낱말 없이 읽은 답은 조용히 틀린다.
//   표는 참조로 든다 — 값이면 꼴 하나를 짚을 때마다 글자 백여 개의 표가 통째로 복사된다.

final class FactWords: Decodable, Sendable {
    /// 이름 붙은 꼴 — 칸 이름이 곧 JSON 의 키다(빠진 키는 읽기 실패 · 남는 키는 시험이 잡는다).
    final class Patterns: Decodable, Sendable {
        let end, particle, unitEnd, rough, nativeOne, native, number, numberEnd, numberTail, numberedNoun: String
        let vagueLead, rangeLead, placeLeadNumber, amid, rangeTail, wanting, wonWord, wonNoun, notMoney, otherUnit, unitAlone, spelledGap, isWord: String
        let countLead, tallyWord, tallyLead, costNoun, costLead, moneyLead, giftCost, tagged, jointly, listed, sideBySide, listMark, verbal, besides, thingGap: String
        let tag, paid, settled, resolved, won, used, resold, bought, sold, half, halfAt, halfPaid, piece: String
        let pieceApart, pieceWord, pieceApartWord, sameUnit, anyUnit, pieceLead, amongWord, oneOf, butWord, notPiece, countedNoun, bundle, bundleOff, vagueCount, clauseStop: String
        /// 금액 뒤의 말이 이르는 뜻.
        let asked, stated, costIs, yet, chippedIn, told, heard, called, from, swapped, portion, around, spanned, ofThing, talked, billed, among, cut: String
        let extra, landed, bound, short, shortUnsure, sized, doubt, leftover, balance, freed, remains, worth, spent, paying, balked, each: String
        /// 금액 앞의 말이 이르는 뜻.
        let tagLead, paidLead, toldLead, cameBack, shareLead, ownShare, meLead, meAlone, meAfter, burden, totalLead, addedTo, budgetLead, spentAll, included, debtLead, receivable, paidOff, splitLead: String
        let drawLead, placeLead, pointed, thatPlace, notThere, placeSaid, fuelCost, pulled, heardLead, priceLead, priceIs, accepted, remainder, othersRest, quoteLead, onSale, quoteTail, eachLead, ownSum, sumAgain, bareNoun, thingTopic, pooled, tiedWord, lastWhom, meNamed, workedDays, missedDays, wageLead, offWork, wagePaid, pastEnd, partNoun, otherShop, paidPart, apartFee: String
        let attached, versus, differs, shifted, gifted, outcome, onlyPaid, eachOnly, eachTimes, heads, head, struck, wondered, atLeast, countNext: String
        /// 깎은 몫.
        let change, changeLead, owed, unused, more, couponTail, cutLead, redeemed, saleLead, dropped, withheld, waived, uncut, missed, granted: String
        let percentRange, elsewhere, rebate, plea, cutNoun, cutBy, cutThenPaid, cutName: String
        /// 저마다의 값을 곱할 수 — 받은 사람 · 물건 · 번.
        let handed, handedAfter, headsAfter, piecesLead, piecesThenOne, bothWays, setLead, turns, bothHomes, giftNoun, onceLead, rounds, roundsNext, bareCount, perHead, headCount, andMore, countedLead, roundsLead: String
        let dayRate, dayWord, dayCount, monthRate, monthCount, periodUnit, periodCount: String
        let ownNoun, split, group, percent, arrow, either, maybe, corrected, unsure, countUnsure, forgot, neutralWord, because, endsInGo, topic: String
        let countedEvery, times, wonAhead: String
        /// 돈이 움직인 일의 꼴이 끼워 쓰는 토막.
        let paidOut, gained, got, moneyNoun, incomeNoun, toYou, sum, sumThen, did, ahead, org, moved: String
        /// 일을 한 사람 · 받은 사람.
        let me, heldByMe, meWords, meDoer, meAsDoer, myView, innerMod, alone, us, usAll, usDoer, usAs, counted, toWhom, toPlace, fromWhom, someone, kinHome, homeTopic, kid, payer, funder, placeWord, moneyWord, stranger, charged, seller, inHand, ownHand, withMe: String
        /// 풀이말과 임자 사이에 서는 말 · 풀이말에 붙는 말.
        let gave, allOf, upTo: String
        let asks, carries, linking, linkingEnd, notLinking, summing, closes, atPlace, keepsDoer, whiling, lifeEvent, goneEvent, jobEvent, needCause, favored, aroundEvent, eventTold, theirDay, newsEnd, jobEnd, ownsNews, reasonDay, afterDoer, onlyHim, overpaid, needing, came, cameFor, relative, doingMod, doingStem, doneMod, nowMod, whenNoun, quotedFor, apartFrom, auxiliary, gone, states, occasion, bids, thanks, reasoned, earned, spends, linked: String
        let paidFor, returns, owing, selling, away, lentOut, arrives, enters, honored, witnessed, honoredNext, humble, forMe, rateLead, sizeNumber, sinoNumber, packLead, perLead, quantity, quantityRange, usedAfter, usedLong, sameStock, goodsWord, goodsKind, goodsTail, notGoods, dayWords, saidEnd, doerTail, nextCount, boughtCount, paidCount, moreBought, gotMore, notReally, moreTold, ateNext, paidRight, manyHands, leadCount, otherPack, partOfHeads, refunds, refundedFlat, bareBefore, returnAsked, modifying, boughtAt, asideTopic, otherTopic, sourced, mustDo, mayDo, forgotTo, lapse, forgotten, lateFee, questioned, mustAsk, apiece, clauseDone, considering, wondering, askedWhy, askedWhen, askedEnd, clauseHead, onlyTook, partly, unsettled, hearsay, unreal, onTheWay, undone, completed, gotBack, askedLoan, ownObject, otherCost, partPaid, settles, soleObject, ownDeed, myMoney, andThen, passedOn, payerGap: String
        /// 남과 나란히 말한 내 것 · 여럿이 나눈 돈.
        let myCount, meNot, anyMoved, handedOver, theirPurchase, paidForMe, paidBack, backAfter, allMine, paidByMeForAll, halved, evenly, splitGap, moreThanTwo, theirPair, thosePair, thoseCrowd, otherCrowd, crowd, crowdWith, headTold, headEnd, meCounted, shared, apartShares: String
        /// 값을 내도 되는 조건 — 셈의 재료 · 내 돈이 아닌 말 · 남이 건넨 말.
        let partialSum, particleEnd, notMyMoney, myself, otherMoney, clauseBreak, causeBreak, handedNext, statedGap, clauseLeft, sharedWith, unitSuffix, meAgain, firstPerson, amongThem, watched, givenVerb, handVerb, boughtVerb, quoting, plainWord, clauseEnd, joins, subjectTail, broughtTail, toldReason, butEnd, sinceEnd, sawEnd, looseEnd, thenEnd, eventThen, feltFor, plainLook, cameMod, askedMod, neededMod, afterThat, amongSeen, myPaid, mineElsewhere, estimate, unevenly, packUnit, packAgain, unknownCount, vaguePrice, summed, summedGap: String
        let hangulName, notWord, notGiven, comeVerb, doingNext, describes, social, eachOfThem, mingle, talkOf, loneLead, kinTail, role: String
        let roleIs, titleIs, ownEvent, home, couple, youngest, siblings, shop, shopKind, pays, dues, paysNext, adorns, whenWord, together, numberLast, objectTail: String
    }
    struct Every: Decodable, Sendable { let cadence: SpokenMoney.Cadence; let pattern: String }
    struct Acting: Decodable, Sendable { let act: Act; let pattern: String }
    /// 잰 것의 단위 — `size` 는 가장 작은 단위로 센 크기다. `wage` 는 값을 매길 때만 그 단위를 이르는 말이다.
    struct Measure: Decodable, Sendable {
        let family: String, size: Double, names: [String], wage: [String]?
    }
    final class People: Decodable, Sendable {
        /// 사람 낱말 — 말을 읽는 모듈이 함께 쓰는 표(`PeopleWords`)에 이 모듈만의 것(자원의 `people.kin` — 배우자 · 아이를 이르는 말 · 다른 낱말의 끝에 서는 말)을 더한 것.
        let kin: Set<String>
        /// 직함 — 다른 뜻도 흔해, 사람들과 벌여 말했을 때만 사람이다(「팀장 과장 대리 다 휴가」).
        let ranks: Set<String>
        /// 이름 뒤에서만 사람을 부르는 직함(「영숙 권사님」) — 홀로 서면 다른 뜻이 흔하다(「이사」).
        let posts: Set<String>
        /// 손아래 사람 낱말 — 놀러 온 이가 손아래면 용돈은 내가 준다.
        let younger: Set<String>
        /// 사람 낱말 앞에 붙어 한 낱말이 되는 말(「큰이모 · 막내딸 · 친언니」).
        let kinHeads: [String]
        /// 풀이말의 임자로 서면 다른 뜻이 흔한 사람 낱말(「동기」) — 상대 토씨나 맨몸일 때만 사람이다.
        let bareKinOnly: Set<String>
        /// 사람을 이르지만 홀로 서면 뜻이 갈리는 낱말(「첫째 · 학생 · 집주인」) — 상대 토씨가 붙거나(「첫째랑」) 돈을 준 임자로 서면(「집주인이 돌려줬다」) 사람이다.
        let folk: Set<String>
        /// 다른 사람 낱말과 이어 서면 저 하나가 사람인 말(「사촌 언니 · 아빠 친구」).
        let aside: Set<String>
        /// 바로 뒤의 이름을 부르는 사람 낱말(「조카 민지」) — 「아빠 민지랑」은 두 사람이다.
        let introducers: Set<String>
        /// 앞 이름을 부르는 호칭(「수빈 언니」).
        let titles: Set<String>
        /// 이름에 붙여 쓰는 호칭(「민수씨 · 수빈언니 · 지훈이형」).
        let attached: [String]
        /// 높여 부르는 말의 끝 글자(「팀장님 · 담임쌤」).
        let honorific: String
        /// 이름인 것이 뚜렷할 때만 떼는 호칭(「현우형」 — 「김지형」은 성과 이름이다).
        let elder: String
        /// 이름을 부르는 토씨 — 받침 뒤 · 받침 없는 글자 뒤.
        let vocative: String
        let mister, plural, calling, household, doing: String
        /// 벌여 놓은 이름 사이에 서는 이음말(「아영 그리고 지우」).
        let links: Set<String>
        /// 벌여 놓는 말 사이의 부호.
        let list: String
        /// 말을 감싸는 부호 — 낱말을 가르지 않는다.
        let quotes: String
        /// 사물도 자주 잇는 상대 토씨(「와 · 과」).
        let joining: Set<String>
        /// 상대 토씨 — 긴 것이 먼저다.
        let with: [String]
        /// 말에서 쓰는 상대 토씨의 끝 글자(「지훈이랑 · 세라랑」).
        let beside: String
        /// 토씨 뒤에 덧붙는 토씨(「지훈이랑은」).
        let after: [String]
        /// 임자 토씨 — 긴 것이 먼저다.
        let subjectMarks: [String]
        /// 사람 낱말 뒤의 토씨(「할머니가」).
        let `case`: [String]
        /// 받침 없는 말 뒤의 토씨(「지훈이가」 — 이름의 「이」 뒤).
        let caseOpen: [String]
        /// 수이기도 이름이기도 한 낱말.
        let oneOrName: String
        /// 이름이 아닌 낱말 — `places` 의 땅 이름까지 든다(읽을 때 풀어 넣는다).
        let notName: Set<String>
        /// 두 글자 땅 이름 — 첫 글자마다 뒤에 서는 글자.
        let places: [String: String]
        let notPerson, modifiers, actions: Set<String>
        /// 이름의 끝 글자로 흔한 음절.
        let nameEnds, wordEnds: String
        /// 낱말이기도 한 이름(「지혜 · 지수」) — 뚜렷한 사람들과 벌여 말했거나 성까지 불렀을 때만 이름이다. 성까지 부른 꼴이 낱말인 것(「이슬비」)은 돈을 치렀거나, 사람과 하는 일이 바로 뒤에 서거나, 쉼표로 벌이고 그 수를 말했을 때만이다.
        let namesToo: Set<String>
        /// 그 가운데 물건이나 곳으로 더 흔한 것(「유리 · 진주」) — 토씨가 붙어도 사람이라는 근거가 곁에 있을 때만 이름이다.
        let thingsToo: Set<String>
        /// 성까지 불러야 이름인 낱말(「이현미 · 김바다」) — 홀로 선 「현미 · 바다」는 벌여 말해도 이름이 아니다.
        let surnamedOnly: Set<String>
        /// 흔한 두 글자 이름 — 첫 글자마다 뒤에 서는 글자. 낱말이나 곳 이름으로 더 흔한 것은 들지 않는다.
        let givenNames: [String: String]
        /// 성씨 — 세 글자 이름은 한 글자 성으로, 네 글자 이름은 두 글자 성으로 연다.
        let surnames: String
        let longSurnames: Set<String>
    }

    let won, over, this, dayMark: String
    /// 소리 나는 대로 적은 돈(「마넌」) — 글자 수가 같은 본말로 바꿔 읽는다.
    let slang: [String: String]
    /// 날을 세는 말의 수(「이틀」 = 2).
    let days: [String: Int]
    /// 어찌말(「냉큼 · 아까 · 몽땅」) — 수 앞에 서도 물건의 이름이 아니다.
    let adverbs: Set<String>
    let patterns: Patterns
    /// 돈이 움직인 일의 꼴 — 겹쳐 맞으면 앞선 갈래가 이긴다.
    let acts: [Acting]
    let cadence: [Every]
    let measures: [Measure]
    let people: People

    /// 이 모듈의 자원 자리(번들 `muc-sdk_SpokenFacts` 안).
    static var resourceURL: URL? { Bundle.module.url(forResource: "words", withExtension: "json") }

    static let shared: FactWords = {
        guard let url = resourceURL else { fatalError("SpokenFacts: resource words.json is missing from the module bundle") }
        do { return try decode(Data(contentsOf: url)) } catch {
            fatalError("SpokenFacts: resource words.json does not read: \(error)")
        }
    }()

    enum Failure: Error, Equatable { case shape(String) }

    static func decode(_ data: Data) throws -> FactWords {
        guard var object = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let raw = object["patterns"] as? [String: String] else { throw Failure.shape("patterns") }
        if var people = object["people"] as? [String: Any], let others = people["notName"] as? [String], let places = people["places"] as? [String: String], let own = people["kin"] as? [String] {
            people["notName"] = others + places.flatMap { first, rest in rest.map { first + String($0) } }
            people["kin"] = PeopleWords.shared.kin + own
            object["people"] = people
        }
        var given = NumberWords.shared.slots
        // `{measure}` 는 잰 단위 모두, `{stock}` 은 시간이 아닌 것, `{volume}` 은 들이다 — 긴 말이 먼저고, 영문자는 크고 작음을 가리지 않는다
        let measures = object["measures"] as? [[String: Any]] ?? []
        func names(_ takes: (String?) -> Bool) -> String {
            "(?i:" + measures.filter { takes($0["family"] as? String) }.flatMap { $0["names"] as? [String] ?? [] }.sorted { $0.count > $1.count }.joined(separator: "|") + ")"
        }
        given.merge(["measure": names { _ in true }, "stock": names { $0 != "time" }, "volume": names { $0 == "volume" }]) { _, own in own }
        let expanded = try WordPatterns.expand(raw, with: given)
        object["patterns"] = expanded
        for list in ["acts", "cadence"] {
            guard let rows = object[list] as? [[String: String]] else { throw Failure.shape(list) }
            object[list] = try rows.map { row in
                guard let p = row["pattern"] else { throw Failure.shape(list) }
                return row.merging(["pattern": try WordPatterns.fill(p, from: given.merging(expanded) { _, own in own })]) { _, new in new }
            }
        }
        return try JSONDecoder().decode(FactWords.self, from: JSONSerialization.data(withJSONObject: object))
    }
}
