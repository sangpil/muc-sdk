import Foundation

/// 언어마다의 읽개 — 말을 읽는 모듈이 저마다 표 하나를 든다. 언어를 더하는 자리는 그 표의 한 줄이다.
///
/// 언어 표지는 `ModelWords` 와 같은 꼴로 읽는다(`Docs/MODEL-WORDS.md` rule 28): NFC 로 견주고, `_` 는 `-` 이고 ASCII 대문자는 소문자이며 빈 마디는 없는 것이다.
/// 줄의 표지가 물은 표지와 같거나 그 앞 마디면 그 줄이다 — `ko` 의 줄이 `ko-KR` 에 답하고 `kor` 에는 답하지 않는다. 서는 줄이 없으면 읽지 않는 언어다(다른 언어로 떨어지지 않는다).
package struct LanguageReaders<Reader: Sendable>: Sendable {
    /// 읽는 언어의 표지 — 표의 차례 그대로.
    package let languages: [String]
    private let rows: [(tag: [UInt8], reader: Reader)]

    package init(_ rows: [(language: String, reader: Reader)]) {
        languages = rows.map(\.language)
        self.rows = rows.map { (Self.tag($0.language), $0.reader) }
    }

    package subscript(language: String) -> Reader? {
        let asked = Self.tag(language)
        return rows.first { asked.starts(with: $0.tag) }?.reader
    }

    /// 마디마다 `-` 로 닫은 바이트 — 바이트의 앞머리가 곧 마디의 앞머리다.
    private static func tag(_ language: String) -> [UInt8] {
        language.precomposedStringWithCanonicalMapping.utf8.split { $0 == UInt8(ascii: "-") || $0 == UInt8(ascii: "_") }.flatMap { segment in
            segment.map { (UInt8(ascii: "A")...UInt8(ascii: "Z")).contains($0) ? $0 | 0x20 : $0 } + [UInt8(ascii: "-")]
        }
    }
}
