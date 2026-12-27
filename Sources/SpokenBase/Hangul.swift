/// 한글 음절의 받침과 읽을 글의 꼴.
package enum Hangul {
    /// 읽을 글 — 자모로 풀린 글(NFD)은 음절 꼴로 · 전각 숫자(U+FF10 ~ U+FF19)나 전각 쉼표(U+FF0C)가 든 글의 전각 글자(U+FF01 ~ U+FF5D)는 반각으로 — 낱말과 꼴은 음절 꼴이고 수와 그 사이의 부호(쉼표 · 점 · 빗금)는 반각이다.
    package static func composed(_ s: String) -> String {
        let whole = s.precomposedStringWithCanonicalMapping
        guard whole.unicodeScalars.contains(where: { (0xFF10...0xFF19).contains($0.value) || $0.value == 0xFF0C }) else { return whole }
        return String(String.UnicodeScalarView(whole.unicodeScalars.map { (0xFF01...0xFF5D).contains($0.value) ? UnicodeScalar($0.value - 0xFEE0) ?? $0 : $0 }))
    }

    /// 받침의 차례(없으면 0) — 한글 음절이 아니면 nil.
    package static func final(_ c: Character) -> Int? {
        guard let v = c.unicodeScalars.first?.value, (0xAC00...0xD7A3).contains(v) else { return nil }
        return Int(v - 0xAC00) % 28
    }
    package static func hasFinal(_ c: Character) -> Bool { final(c) ?? 0 != 0 }
    /// 낱말을 이루는 글자인가 — 홀로 선 자모(「ㅋㅋ」) · 그림 글자 · 부호는 아니다.
    package static func isWord(_ c: Character) -> Bool {
        guard c.isLetter || c.isNumber, let v = c.unicodeScalars.first?.value else { return false }
        return !(0x3131...0x318E).contains(v)
    }
}
