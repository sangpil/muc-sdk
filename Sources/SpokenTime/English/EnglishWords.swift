import Foundation
import SpokenBase

// 영어 낱말 한 벌 — 모듈 자원 `Resources/words.en.json`(낱말 · 꼴의 정본)을 한 번 읽어 든다. 코드에는 낱말을 두지 않는다(게이트 `qa-sdk-build` ⑩).
//   꼴 안의 `{이름}` 은 `fragments` 의 꼴로 바꿔 끼운다. 읽기가 실패하면(자원이 빠진 조립 · 모르는 끼움 이름 · 빠진 칸) 그 자리에서 멈춘다 — 낱말 없이 읽은 답은 조용히 틀린다.

struct EnglishWords: Decodable, Sendable {
    /// 꼴 하나 — `shape` 가 맞은 토막을 `kind` 가 읽는다. 묶음 자리의 뜻은 갈래마다 `EnglishForms` 에 있다.
    struct Rule: Decodable, Sendable {
        enum Kind: String, Decodable, Sendable {
            case poison, comparison, recurring, recurringOther, event, vague
            case offsetDay, dayRange, monthDayRange, range
            case isoDate, monthDayYear, dayMonthYear, numericDate
            case monthRelYear, monthPart, monthYear, relPart
            case seasonAgo, seasonBeforeLast, seasonRelYear, seasonRel, seasonYear, seasonBare
            case yearPart, decade, decadeShort
            case ageBand, ageWas, ageAt, ageBare, school, childhood
            case agoUnits, fromNow, inUnits, weekday, weekend, calendarUnit, monthRel, monthBare, year, skip
        }
        enum Relation: String, Decodable, Sendable { case unitsAfter, unitsBefore, yearAfter, yearBefore, soonAfter, soonBefore, after, before, day, week, month, year }
        var kind: Kind
        var shape: String
        var value: Int?
        var relation: Relation?
        /// 묻기의 규칙 낱말(`school` 갈래).
        var rule: String?
        /// 끝 없는 때(`vague`)가 품은 방향.
        var direction: SpokenReading.Direction?
    }
    struct Event: Decodable, Sendable { let key: String; let shape: String }

    var normalize: [String: String]
    var fragments: [String: String]
    var numbers: [String: Int]
    var months: [String: Int]
    var weekdays: [String: Int]
    var seasons: [String: Int]
    var units: [String: Int]
    var bands: [String: Int]
    var parts: [String: Int]
    var events: [Event]
    var quotes: String
    var clauseEnd: String
    var clauseStart: String
    var past: String
    var future: String
    var correction: String
    /// 지난 일 낱말이 곁에 있어도 때가 어느 쪽인지 말하지 않는 낱말(초대 · 약속 · 현재형 일정).
    var prospective: String
    /// 앞일 낱말이지만 때는 지난 일인 말(「잊지 않을 거야」) — 시제를 볼 때 가린다.
    var commemorative: String
    /// 해 없는 때의 시제를 보는 마디의 가름.
    var dateBreak: String
    /// 마디 첫머리의 때 앞에 설 수 있는 말(「On June 5, we …」).
    var leadIn: String
    /// 임자말 없이 시작하는 문장 — 나이를 말한 사람의 것으로 본다.
    var subjectless: String
    var thisBefore: String
    /// 견줌에 딸려 가려지면 안 되는 날(그 문장은 묻는다).
    var comparedDate: String
    /// 앞말 없는 요일이 든 마디의 가름 · 그 요일을 고르지 않게 하는 낱말.
    var weekdayBreak: String
    var weekdayGuard: String
    var correctionGap: String
    var since: String
    var sinceWord: String
    var bounded: String
    var descriptiveBefore: String
    var asOf: String
    var possessiveAfter: String
    var determinerBefore: String
    var nounAfter: String
    var relative: String
    var softWord: String
    var softBefore: String
    var softAfter: String
    var firstPerson: String
    var otherPerson: String
    var othersEvent: String
    var firstChild: String
    var notAge: String
    var notDecade: String
    var rules: [Rule]
    var nights: String
    /// 둘 가운데 하나인 박 수 — 고르지 않는다.
    var nightsRange: String
    var forLength: String
    var untilNow: String
    var spanSignal: String
    var leftovers: [String]

    static var resourceURL: URL? { Bundle.module.url(forResource: "words.en", withExtension: "json") }

    static let shared: EnglishWords = {
        do {
            guard let url = resourceURL else { throw CocoaError(.fileNoSuchFile) }
            return try EnglishWords.read(Data(contentsOf: url))
        } catch {
            fatalError("words.en.json: \(error)")
        }
    }()

    /// 글 → 끼움까지 푼 낱말 한 벌.
    static func read(_ data: Data) throws -> EnglishWords {
        var w = try JSONDecoder().decode(EnglishWords.self, from: data)
        let fill = { (pattern: String) throws -> String in try WordPatterns.fill(pattern, from: w.fragments) }
        for i in w.rules.indices { w.rules[i].shape = try fill(w.rules[i].shape) }
        w.events = try w.events.map { Event(key: $0.key, shape: try fill("{" + $0.shape + "}")) }
        w.leftovers = try w.leftovers.map(fill)
        w.weekdayGuard = try fill(w.weekdayGuard)
        w.comparedDate = try fill(w.comparedDate)
        w.prospective = try fill(w.prospective)
        w.nights = try fill(w.nights)
        w.nightsRange = try fill(w.nightsRange)
        w.forLength = try fill(w.forLength)
        w.untilNow = try fill(w.untilNow)
        w.spanSignal = try fill(w.spanSignal)
        return w
    }

    /// 수 낱말 · 숫자의 값 — 「a · an」은 1 · 「twenty-one」은 더한다.
    func number(_ text: String) -> Int? {
        if let n = Int(text) { return n }
        var sum = 0
        for word in text.split(whereSeparator: { $0 == " " || $0 == "-" }) {
            guard let n = numbers[String(word)] else { return nil }
            sum += n
        }
        return sum > 0 ? sum : nil
    }
    func month(_ text: String) -> Int? { months[text.trimmingCharacters(in: CharacterSet(charactersIn: "."))] }
    func unit(_ text: String) -> DistanceUnit? { units[text].flatMap(DistanceUnit.init(rawValue:)) }
}
