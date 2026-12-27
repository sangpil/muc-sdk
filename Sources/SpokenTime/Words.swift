import Foundation
import SpokenBase

// 규칙 낱말 한 벌 — 모듈 자원 `Resources/words.json`(이 모듈의 낱말 · 꼴의 **정본**)을 한 번 읽어 든다.
//   소스에는 낱말을 두지 않는다 — 꼴(정규식)도 낱말 목록도 이 파일에서 온다(게이트 `qa/qa-sdk-build.mjs` ⑩ 이 소스의 글자 리터럴에 ASCII 밖 글자 0 을 잰다).
//   꼴 안의 `{이름}`(영문 글자만)은 같은 `patterns` 의 다른 꼴로 바꿔 끼운다 — 정규식의 수량자 `{1,2}` 는 수라 겹치지 않는다.
//   읽기가 실패하면(자원이 빠진 조립 · 모르는 끼움 이름 · 빠진 칸) 그 자리에서 멈춘다 — 낱말 없이 읽은 답은 조용히 틀리므로.

struct Words: Decodable, Sendable {
    /// 이름 붙은 꼴 — 칸 이름이 곧 JSON 의 키다(빠진 키는 읽기 실패 · 남는 키는 시험 `wordsUseEveryPattern` 이 잡는다).
    ///   참조다 — 값이면 꼴을 짚을 때마다 표 전체가 스택에 복사돼 뒤 스레드의 작은 스택을 넘긴다.
    final class Patterns: Codable, Sendable {
        let attachedTail, fuzzyAttached, fuzzyWhen, monthMid, monthLate, recurring, vagueCount: String
        let seasonWord, season, relativeSeason, repeatDay, yearEnd: String
        let fullDate, yearMonth, year, monthDay, month, shiftedMonth, dayAfterWord, partAfterWord: String
        let countWord, countUnit, compoundTen, compoundOne, roundTens, compoundNumber, farCompound, vagueNumber, vagueUnit, splitTens, splitSino, splitGlued, joinNative, joinSino, topicHead, metAfter, numberStart, monthCountWord, numberWord, notThisUnit, notThisWeek, notOneWeek, notFewDays, weekNoun, withinTail, durationLead, thisWithin: String
        let distCount, distTerm, distLink, distChain, distParts, fromNow, withinNow, agoMonth, periodLead, rateLink, spacedUnit: String
        let weekDay, thisWeekday, lastWeekday, dayHead: String
        let fromUntil, nights, spanWords, length, lengthLead, lengthDateLead, lengthNumber, lengthNative, lengthVague: String
        let native, nativeAge, nativeAgeEo, recent, vague, vagueFuture, vaguePast, futureWord, pastWord, frequency, frequencyModifies, pastAfter, recurringWhen, childhood, schoolDays, stage, others, othersPerson, possessive, familyShared, personOwned, selfSaid: String
        let sentenceEnd, clauseLink, dependentNoun, recurringModifies, recurringModifiesWeak, numberLead, dateLead, topicStem, verbStemEnd: String
        let range, endMonthDay, countTail, endDay, endMonth, endDateTail, endDateFiller, endDateKeeps, endYearSame, endYearNext, endYearCounted, endSince, endAgo, endNthDay, startLead, startTail, startRange, startOtherWord, startSoft: String
        let pastLink, pastLinkTail, unsureTail, futureTail, futureAfterRieul, presentTail, adnominalPast: String
        let decade, decadeAsTime, twoDigitYear, plainWeek, anyYear, longNumberBlock, anyMonth, yearWords, monthOrPart: String
        let monthEarlySpaced, monthMidSpaced, monthLateSpaced, yearEarlySpaced: String
        let gradePre, gradePost, gradeSpaced, universityGrade, seasonAfter: String
        let ageExact, firstBirthday, sixtieth, age, bandMark, bandTime, bandPart, counted, ageBand: String
        let bornYear, bornDay, school, examDay, gapYear: String
        let ageUnit, ageStill, ageStillAfter, ageSaid, ageApart, ageEach, ageEachAge, ageEachKin, ageWhen, yearBefore, yearPart, gradeMonth, bornInMonth, daysTogether, agoUnit, wordTail, openHead, unitOther, unitEdge, dayEdge, afterOther, countEdge, approxCount, countedTerm, nFinal, countedSpan, eventNoun, actionNoun, anchorEnd, anchorGap, anchoredOffset, anchoredBefore, lightVerb, farCount, anchoredNoun, anchoredFar, thenNext: String
        let countedSoft, countedAfter, countedBefore, countedNoun, countedFew, countedThisWeek, countedGap, countedMark, countedTight, countedMarker, countedAgain, chainVerb, chainNext, chainPredicate, chainAdnominal, chainMarker, weekTouching, weekKeeps: String
        let stepOn, countedYears, countedYearsWay, yearsAhead, schoolName, schoolStep, fromWord, ifLink, beforeVerb, sinceLead, timedWord, timedPair, undoing, undone, adverbWord, visitWord, goneSince, anyBefore, knownBefore: String
        let ofNoun, regretEnd, regretNext, regretWord, regretTold, wordCame, unknownNext, unthought, supposed, wished, asPlanned, scheduled, toldEnd, toldShort, toldOf, toldNow, toldLast, callsNext, plainMark, feltNow, toldState, toldNoun, toldPlan, planNoun, thingAs, haveThing: String
        let deedNoun, comingWord, comingObject, doneWord, goingWord, dueWord, duePair, twinWord, numberOnly, verbTail, nounIs, whereTail, occasion, occasionAt, presentModifier, notThing, objectWord, presentEnd, nounLast: String
        let stepAfter, stepBefore, stepNamed, statedMark, statedBase, statedCompare, comparedBase, statedToday, statedTime, statedVague, keepsAhead, eventFrom, wholeTime, ownTense, reachSeason, namedStep, stepWordEnd, stepNow, stepBare, stepUntil, stepEnd, stepLength, ownWhen, againWay, closedNoun, stepAgainst, distanceLead, correctedNext, stepNarrow, stepDay, partTail, stepWeekday, reunion, firstMeeting, clauseEnd, openVerb, pastPlace, withinDay, nounTime, madeIn, agoThing, agoUnread, thatDay, smallTime, seasonEvent, timeCompound, habitTime, yearlyDay, vagueStep, vagueDays, lifeSign, restates, thatIs, changed, stepInstead: String
        let comparedWith, comparedTail, comparedVague, ownYearMonth: String
        let rangeEnd, rangeEndCorrected, calendarDay, lateDay, tilde, calendarTilde, choiceYear, yearHead, choiceCount, dayCount: String
        let ageRange, quotedWhole, quoted, otherCeremony, hangingVerb, timeWord, namedTime, agoTail, yearsCount: String
        let correctionFiller, correctionWord, correction, correctionBound, correctionNoun, correctionAfter, afterTime, inheritMonth, inheritDay: String
        let dayPart, choiceBetween, choiceAhead, rangeTilde, rangeBetween, rangeAfter, comparing, timeEnd, ageTime: String
        let joinedOnly, joinMark, tooTime, withParticle, vagueHead, eventTime, correctionClause: String
        let timeRest, mainTime, likeTime, topicTime, clauseNext, openLink, planLink, afterDeed, nextNamed, doesNext, haltedWord, thanEnd, objectEnd, topicEnd, whenNext, againWord, closeTime, restateWord, innerMonth, gluedThing, thingNoun, notWord, deedDone, backModifier, thenWord, ownSeason, besideLink, heardPast, likeDay, thatThing, bookedWord, asSaid, rangeMark, innerTime: String
    }
    struct Grade: Decodable, Sendable { let pattern: String; let offset: Int; let last: Int }
    /// 앞 사건 하나 — 맥락의 키와 그 사건을 대는 두 가지 꼴. 사건은 이 등록부에만 더한다.
    struct PriorEvent: Decodable, Sendable {
        let key: String
        /// 있으면 배우자 · 낳은 아이를 대는 말이 앞에 서도 내 사건이다(출산).
        let shared: Bool?
        /// 있으면 대학이다 — 들어간 해 · 졸업한 해 · 학년의 해를 이 사건의 기록에서 센다.
        let university: Bool?
        /// 사건 낱말로 때를 대는 꼴(「결혼할 때」 · 「전역 후」).
        let at: [At]
        /// 센 때의 앞 말 끝에 선 꼴(「결혼하고 세 달 뒤」).
        let after: [After]
    }
    struct At: Decodable, Sendable {
        let pattern: String
        /// 있으면 기간 사건 — 「그때」는 시작부터 끝까지이고 기록에 끝이 없으면 이 키의 사건이 끝이다.
        let endKey: String?
        /// 있으면 시작부터 이 햇수의 구간
        let years: Int?
    }
    /// `end` 면 그 사건이 끝난 날에서 센다(대학을 졸업한 날).
    struct After: Decodable, Sendable { let pattern: String; let end: Bool? }
    struct Modifier: Decodable, Sendable { let pattern: String; let kind: SpanReader.Mod }
    struct Stage: Decodable, Sendable { let heads: [String]; let band: String?; let from: Int; let to: Int }
    struct StageRest: Decodable, Sendable { let from: Int; let to: Int }
    struct School: Decodable, Sendable {
        let entry: [String: Int]
        let graduation: [String: Int]
        let graduationWord: String
        let universityLevel: String
    }
    struct Valued: Decodable, Sendable { let word: String; let value: Int }
    /// 앞에 말한 때에서 한 걸음 간 말(「이튿날 · 이듬해 · 전날」) — 거꾸로 가면 음수 · `ofNow` 면 지금에서 센 말로도 쓴다(「다음 달」).
    struct NamedStep: Decodable, Sendable {
        let pattern: String
        let days, weeks, months: Int?
        let ofNow: Bool?
        var back: Bool { (months ?? weeks ?? days ?? 0) < 0 }
        var distance: Distance {
            let (n, unit): (Int, DistanceUnit) = months.map { $0 % 12 == 0 ? ($0 / 12, .year) : ($0, .month) } ?? weeks.map { ($0, .week) } ?? (days ?? 0, .day)
            var out = Distance()
            out.add(abs(n), abs(n), unit)
            return out
        }
    }
    struct Shift: Decodable, Sendable { let past: [String]; let future: [String]; let twoBack: String }
    struct Season: Decodable, Sendable { let word: String; let first: Int; let months: Int }
    struct FixedDay: Decodable, Sendable { let word: String; let month: Int; let day: Int }

    let patterns: Patterns
    let grades: [Grade]
    let events: [PriorEvent]
    let modifiers: [Modifier]
    let stages: [Stage]
    let stageRest: StageRest
    let school: School
    let weekday, weekOffset, seasonShift: [String: Int]
    let nativeDays, yearOffset, monthOffset, dayOffset: [Valued]
    let steps: [NamedStep]
    let monthShift: Shift
    let seasons: [Season]
    let parts: [String: [Int]]
    let fixedDays: [FixedDay]
    let thisTime, from, until, before, dayUnit, dayNoun, monthUnit, weekend, when, yearSuffix, andThen: String
    let monthUnits, weekUnits: [String]
    /// 「…부터 지금까지」의 끝 낱말 — 끝이 기준 시각의 날이다.
    let nowWords: [String]
    /// 「안에」 앞의 「이 달 · 이 주 · 이 해」가 뜻하는 낱말 — 열쇠는 단위 글자.
    let thisWords: [String: String]
    /// 꼴마다 반드시 드는 낱말 — 하나도 없는 글에는 그 꼴을 맞추지 않는다(답은 같다).
    let gates: [String: [String]]
    /// 수 낱말 표는 `SpokenBase` 의 한 벌이다.
    var nativeCount: [String: Int] { NumberWords.shared.nativeCount }
    var nativeOnes: [String: Int] { NumberWords.shared.nativeOnes }
    var nativeTens: [String: Int] { NumberWords.shared.nativeTens }
    var sinoCount: [String: Int] { NumberWords.shared.sinoCount }
    var approxCounts: [String: [Int]] { NumberWords.shared.approxCounts }
    /// 등록부를 차례대로 편 「때」 꼴 · 「뒤」 꼴 — 앞선 꼴이 이긴다.
    var atForms: [(event: PriorEvent, form: At)] { events.flatMap { e in e.at.map { (e, $0) } } }
    var afterForms: [(event: PriorEvent, form: After)] { events.flatMap { e in e.after.map { (e, $0) } } }
    /// 대학을 이르는 사건의 키.
    var universityKey: String? { events.first { $0.university == true }?.key }

    func may(_ name: String, _ s: String) -> Bool { gates[name].map { words in words.contains { Rx.holds(s, $0) } } ?? true }

    /// 수 낱말 → 수 — 숫자 · 한 낱말(「열」 · 「이」 · 「하나」) · 겹수(「열두」 · 「스물한」 · 「십이」 · 「삼십오」). 그 밖은 nil.
    func number(_ s: String) -> Int? {
        if let n = Int(s) ?? NumberWords.shared.native(s) ?? sinoCount[s] { return n }
        guard let ten = sinoCount.first(where: { $0.value == 10 })?.key, let r = s.range(of: ten) else { return nil }
        let head = String(s[..<r.lowerBound]), tail = String(s[r.upperBound...])
        guard let tens = head.isEmpty ? 1 : sinoCount[head], let units = tail.isEmpty ? 0 : sinoCount[tail] else { return nil }
        return tens * 10 + units
    }

    /// 이 모듈의 자원 자리(번들 `muc-sdk_SpokenTime` 안).
    static var resourceURL: URL? { Bundle.module.url(forResource: "words", withExtension: "json") }

    /// 이 모듈의 자원에서 한 번 읽은 한 벌.
    static let shared: Words = {
        guard let url = resourceURL else {
            fatalError("SpokenTime: resource words.json is missing from the module bundle")
        }
        do { return try Words.decode(Data(contentsOf: url)) } catch {
            fatalError("SpokenTime: resource words.json does not read: \(error)")
        }
    }()

    /// 바이트 → 한 벌 — 꼴의 끼움(`{이름}`)을 먼저 풀고 읽는다(목록 칸의 `pattern` 도 같은 끼움을 쓴다).
    static func decode(_ data: Data) throws -> Words {
        guard var object = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let raw = object["patterns"] as? [String: String] else { throw WordsError.shape("patterns") }
        let expanded = try WordPatterns.expand(raw, with: PeopleWords.shared.slots)
        object["patterns"] = expanded
        let filled = { (value: Any?, key: String) throws -> [[String: Any]] in
            guard let rows = value as? [[String: Any]] else { throw WordsError.shape(key) }
            return try rows.map { row in
                var row = row
                guard let p = row["pattern"] as? String else { throw WordsError.shape(key) }
                row["pattern"] = try WordPatterns.fill(p, from: expanded)
                return row
            }
        }
        for key in ["grades", "modifiers"] { object[key] = try filled(object[key], key) }
        guard let events = object["events"] as? [[String: Any]] else { throw WordsError.shape("events") }
        object["events"] = try events.map { event in
            var event = event
            for side in ["at", "after"] { event[side] = try filled(event[side], "events") }
            return event
        }
        return try JSONDecoder().decode(Words.self, from: JSONSerialization.data(withJSONObject: object))
    }

    /// 꼴 이름 목록 — JSON 의 `patterns` 키(시험이 칸 이름과 맞댄다).
    static func patternNames(_ data: Data) throws -> Set<String> {
        guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let raw = object["patterns"] as? [String: String] else { throw WordsError.shape("patterns") }
        return Set(raw.keys)
    }
}

enum WordsError: Error, Equatable {
    case shape(String)
}
