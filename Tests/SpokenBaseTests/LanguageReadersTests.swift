import SpokenBase
import Testing

// 언어 → 읽개 표 — 언어 표지는 `ModelWords` 의 규칙으로 읽는다.

@Suite struct LanguageReadersTests {
    let readers = LanguageReaders<String>([("ko", "한국어"), ("fr", "프랑스어")])

    /// 물은 표지마다 서는 줄 — 지역 · 글자 갈래가 붙어도 그 언어이고, 글자의 앞머리만 같은 것은 다른 언어다.
    @Test(arguments: [
        ("ko", "한국어"), ("ko-KR", "한국어"), ("KO_kr", "한국어"), ("Ko-Kore-KR", "한국어"), ("-ko", "한국어"), ("ko--KR", "한국어"), ("fr_CA", "프랑스어"),
        ("k", nil), ("kor", nil), ("f", nil), ("", nil), ("-", nil), ("x-ko", nil), ("한국어", nil), ("de", nil),
        ("\u{212A}O", "한국어"),   // 켈빈 기호 — NFC 로는 K 다
        ("ＫＯ", nil),   // 전각 글자 — ASCII 대문자만 소문자로 읽는다
        ("ko-" + String(repeating: "a", count: 1_021), "한국어"), ("ko-" + String(repeating: "a", count: 1_022), nil),   // 너무 긴 표지는 어느 언어도 아니다
    ] as [(String, String?)])
    func row(asked: String, reader: String?) {
        #expect(readers[asked] == reader)
    }

    @Test func languages() { #expect(readers.languages == ["ko", "fr"]) }
}
