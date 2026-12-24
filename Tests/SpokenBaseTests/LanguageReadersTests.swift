import Foundation
import ProjectFormat
import SpokenBase
import Testing

// 언어 → 읽개 표 — 언어 표지를 `ModelWords` 와 같은 꼴로 읽는다.

@Suite struct LanguageReadersTests {
    let readers = LanguageReaders<String>([("ko", "한국어"), ("fr", "프랑스어")])

    /// 물은 표지마다 서는 줄 — 지역 · 글자 갈래가 붙어도 그 언어이고, 글자의 앞머리만 같은 것은 다른 언어다.
    @Test(arguments: [
        ("ko", "한국어"), ("ko-KR", "한국어"), ("KO_kr", "한국어"), ("Ko-Kore-KR", "한국어"), ("-ko", "한국어"), ("ko--KR", "한국어"), ("fr_CA", "프랑스어"),
        ("k", nil), ("kor", nil), ("f", nil), ("", nil), ("-", nil), ("x-ko", nil), ("한국어", nil), ("de", nil),
        ("\u{212A}O", "한국어"),   // 켈빈 기호 — NFC 로는 K 다
        ("ＫＯ", nil),   // 전각 글자 — ASCII 대문자만 소문자로 읽는다
    ] as [(String, String?)])
    func row(asked: String, reader: String?) throws {
        #expect(readers[asked] == reader)
        // 같은 표지를 말 이름 표에 물어도 같은 언어다
        let table = try ModelWords(data: Data(#"{"version": 1, "models": {"a": {"words": {"ko": ["한국어"], "fr": ["프랑스어"]}}}}"#.utf8))
        #expect(table.words(language: asked, among: ["a"]).map(\.text) == [reader].compactMap(\.self))
    }

    @Test func languages() { #expect(readers.languages == ["ko", "fr"]) }
}
