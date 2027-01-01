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

    /// 낱말의 값 — 수 · 달 · 요일 · 계절 · 단위 · 나잇대 · 토막.
    struct Values: Decodable, Sendable {
        var numbers: [String: Int], months: [String: Int], weekdays: [String: Int], seasons: [String: Int]
        var units: [String: Int], bands: [String: Int], parts: [String: Int]
    }
    /// 글을 가르는 꼴 — 따옴표 · 마디 · 고친 말 · 「since」.
    struct Frame: Decodable, Sendable {
        /// 여는 따옴표 · 따옴표가 멈추는 자리(묶음이 서면 닫는 따옴표).
        var quoteStart: String, quoteStop: String
        /// 마디의 가장자리(쉼표 · 마침표 · 「but」).
        var clauseEdge: String
        var correction: String, correctionGap: String
        var since: String, sinceWord: String, thisBefore: String
        /// 견줌에 딸려 가려지면 안 되는 날(그 문장은 묻는다).
        var comparedDate: String
    }
    /// 문장의 시제와 임자말.
    struct Tense: Decodable, Sendable {
        var past: String, future: String
        /// 지난 일 낱말이 곁에 있어도 앞일일 수 있는 낱말(초대 · 약속 · 현재형 일정).
        var prospective: String
        /// 요일로 잡아 둔 일(「is Saturday · moved to Friday」) — 벌어진 일로 부른 글에서 그 요일을 지난 것으로 좁히지 않는다.
        var arrangedDay: String
        /// 임자말 없이 시작하는 문장 — 나이를 말한 사람의 것으로 본다.
        var subjectless: String
        /// 「last May · last 3 May」 — 문장이 지난 것을 말했으면 부른 쪽의 「앞일」 힌트를 쓰지 않는다.
        var lastSaid: String
    }
    /// 토막의 앞뒤 낱말 — 상한 · 꾸밈 · 흐림 · 연대가 아니게 하는 말.
    struct Around: Decodable, Sendable {
        var bounded: String, descriptiveBefore: String, asOf: String, possessiveAfter: String
        var determinerBefore: String, nounAfter: String, relative: String
        var softWord: String, softBefore: String, softAfter: String
        var notDecade: String
    }
    /// 누구의 일인가 · 나이.
    struct People: Decodable, Sendable {
        var firstPerson: String, otherPerson: String, othersEvent: String, firstChild: String, notAge: String
        /// 마디 첫머리의 「at 25」 뒤에 설 수 있는 것(나를 이르는 말 · 글 끝) · 「at 25」 를 값으로 만드는 낱말.
        var selfSubject: String, notAgeValue: String
    }
    /// 길이와 끝.
    struct Lengths: Decodable, Sendable {
        /// 하지 않은 일 — 그 문장의 길이로는 끝을 세지 않는다.
        var negation: String
        var nights: String
        /// 둘 가운데 하나인 박 수 — 고르지 않는다.
        var nightsRange: String
        var forLength: String, untilNow: String, spanSignal: String
        /// 길이 · 박 수가 둘 가운데 하나다 — 끝을 세지 않는다.
        var lengthDoubt: String
    }

    var normalize: [String: String]
    var fragments: [String: String]
    var events: [Event]
    var rules: [Rule]
    var leftovers: [String]
    var values: Values
    var frame: Frame
    var tense: Tense
    var around: Around
    var people: People
    var lengths: Lengths

    private enum Key: String, CodingKey { case normalize, fragments, events, rules, leftovers }

    /// 자원의 칸은 한 겹이다 — 묶음마다 제 칸을 같은 자리에서 읽는다.
    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: Key.self)
        normalize = try c.decode([String: String].self, forKey: .normalize)
        fragments = try c.decode([String: String].self, forKey: .fragments)
        events = try c.decode([Event].self, forKey: .events)
        rules = try c.decode([Rule].self, forKey: .rules)
        leftovers = try c.decode([String].self, forKey: .leftovers)
        values = try Values(from: decoder)
        frame = try Frame(from: decoder)
        tense = try Tense(from: decoder)
        around = try Around(from: decoder)
        people = try People(from: decoder)
        lengths = try Lengths(from: decoder)
    }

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
        w.frame.comparedDate = try fill(w.frame.comparedDate)
        w.tense.prospective = try fill(w.tense.prospective)
        w.tense.arrangedDay = try fill(w.tense.arrangedDay)
        w.tense.lastSaid = try fill(w.tense.lastSaid)
        w.lengths.lengthDoubt = try fill(w.lengths.lengthDoubt)
        w.lengths.nights = try fill(w.lengths.nights)
        w.lengths.nightsRange = try fill(w.lengths.nightsRange)
        w.lengths.forLength = try fill(w.lengths.forLength)
        w.lengths.untilNow = try fill(w.lengths.untilNow)
        w.lengths.spanSignal = try fill(w.lengths.spanSignal)
        return w
    }

    /// 수 낱말 · 숫자의 값 — 「a · an」은 1 · 「twenty-one」은 더한다.
    func number(_ text: String) -> Int? {
        if let n = Int(text) { return n }
        var sum = 0
        for word in text.split(whereSeparator: { $0 == " " || $0 == "-" }) {
            guard let n = values.numbers[String(word)] else { return nil }
            sum += n
        }
        return sum > 0 ? sum : nil
    }
    func month(_ text: String) -> Int? { values.months[text.trimmingCharacters(in: CharacterSet(charactersIn: "."))] }
    func unit(_ text: String) -> DistanceUnit? { values.units[text].flatMap(DistanceUnit.init(rawValue:)) }
}
