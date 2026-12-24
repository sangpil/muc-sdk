import SpokenBase

/// 한 언어의 사람 읽개 — `SpokenPeople` 의 공개 함수 셋이 하는 일을 그 언어의 낱말로 한다.
protocol LanguagePeopleReader: Sendable {
    func names(_ sentence: String) -> [String]
    func names(_ sentence: String, model: [String]) -> [String]
    func kin(_ word: String) -> String?
}

/// 언어 → 사람 읽개의 등록부 — 언어를 더하는 자리는 `all` 의 한 줄이다.
enum PeopleReaders {
    /// 언어를 받지 않는 함수가 읽는 언어.
    static let korean = "ko"
    static let all = LanguageReaders<any LanguagePeopleReader>([
        (korean, KoreanPeopleReader()),
    ])
}

/// 한국어의 사람 읽개 — 낱말 · 꼴은 `Resources/words.json`.
struct KoreanPeopleReader: LanguagePeopleReader {
    func names(_ sentence: String) -> [String] { PeopleReader(sentence).read().names }

    func names(_ sentence: String, model: [String]) -> [String] {
        let reader = PeopleReader(sentence), read = reader.read()
        return (model.compactMap { reader.own(PeopleReader.clean($0), among: read) } + read.names).reduce(into: []) { if !$0.contains($1) { $0.append($1) } }
    }

    func kin(_ word: String) -> String? {
        let w = FactWords.shared.people, base = PeopleReader.split(PeopleReader.trimmed(word.precomposedStringWithCanonicalMapping), w).base
        return PeopleReader.isKin(base, w) && !base.contains(where: \.isWhitespace) ? base : nil
    }
}
