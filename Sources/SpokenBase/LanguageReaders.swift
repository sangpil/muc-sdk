import ProjectFormat

/// 언어마다의 읽개 — 말을 읽는 모듈이 저마다 표 하나를 든다. 언어를 더하는 자리는 그 표의 한 줄이다.
///
/// 언어 표지는 `ModelWords` 의 규칙으로 읽는다(`Docs/MODEL-WORDS.md` rule 28). 줄의 표지가 물은 표지와 같거나 그 앞 마디면 그 줄이다 —
/// `ko` 의 줄이 `ko-KR` 에 답하고 `kor` 에는 답하지 않는다. 서는 줄이 없으면 읽지 않는 언어다(다른 언어로 떨어지지 않는다).
package struct LanguageReaders<Reader: Sendable>: Sendable {
    /// 읽는 언어의 표지 — 표의 차례 그대로.
    package let languages: [String]
    private let rows: [(tag: [UInt8], reader: Reader)]

    package init(_ rows: [(language: String, reader: Reader)]) {
        languages = rows.map(\.language)
        self.rows = rows.map { (ModelWords.tag($0.language), $0.reader) }
    }

    package subscript(language: String) -> Reader? {
        let asked = ModelWords.tag(language)
        return rows.first { asked.starts(with: $0.tag) }?.reader
    }
}
