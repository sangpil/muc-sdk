/// 한국어 조사 고르기 — 앞 글을 읽는 소리에 받침이 있는가를 본다(「기록을」 ⟂ 「일기를」 · 「부산으로」 ⟂ 「서울로」).
///
/// 글 표에는 표시로 적는다 — 「%1$(name)@{을|를} 옮겼어요」. 표시는 값을 끼운 뒤의 앞 글로 고르고, `markers` 의 것만 푼다(그 밖의 중괄호는 글자다).
public enum KoreanParticle {
    /// 글 표에 적을 수 있는 표시 전부 — 앞이 받침 뒤 · 뒤가 받침 없는 글 뒤. 사람이 적은 글에 든 중괄호를 건드리지 않으려고 닫아 둔다.
    public static let markers: [String] = pairs.map(\.marker)

    /// 앞 글에 맞는 조사 — 받침이 있으면 `with` · 없으면 `without`. 「으로」 꼴은 ㄹ 받침 뒤에서도 `without` 이다.
    ///
    /// 닫는 낫표 · 화살괄호 · 괄호 · 따옴표와 빈칸은 건너뛴다(「「강당」」 · 「《강당》」 = 「강당」). 숫자는 읽는 소리다(3 = 삼 · 1,000 = 천 · 2.50 = 이점오영). 시각은 읽는 단위다(1:00 = 시 · 11:48 = 분).
    /// 한글 · 숫자로 끝나지 않으면 받침이 없는 것으로 본다.
    public static func pick(after word: String, with: String, without: String) -> String {
        switch Sound(endOf: word) {
        case .open: without
        case .rieul: with.hasPrefix("으로") ? without : with
        case .closed: with
        }
    }

    // MARK: 표시

    struct Pair: Sendable {
        let with: String, without: String, marker: String
        init(with: String, without: String) { self.with = with; self.without = without; marker = "{\(with)|\(without)}" }
    }

    static let pairs: [Pair] = [
        Pair(with: "을", without: "를"), Pair(with: "이", without: "가"), Pair(with: "은", without: "는"), Pair(with: "과", without: "와"),
        Pair(with: "으로", without: "로"), Pair(with: "이에요", without: "예요"), Pair(with: "이나", without: "나"),
    ]

    /// `text` 의 맨 앞에 선 표시 — 닫힌 목록에 없으면 nil.
    static func pair(leading text: Substring) -> Pair? { pairs.first { text.hasPrefix($0.marker) } }

    /// 값을 끼운 글의 표시를 앞에서부터 푼다 — 표시마다 제 앞까지 푼 글을 본다. `markers` 는 만난 표시가 `text` 에서 선 자리다.
    /// - Parameter left: 글자로 둘 표시 — 만난 차례마다 참이면 둔다(값으로 든 글의 것).
    static func settled(_ text: String, leaving left: [Bool] = []) -> (text: String, markers: [String.Index]) {
        guard text.utf8.contains(UInt8(ascii: "{")) else { return (text, []) }
        var out = "", rest = text[...], markers: [String.Index] = []
        while let open = rest.firstIndex(of: "{") {
            out += rest[..<open]
            rest = rest[open...]
            if let pair = pair(leading: rest) {
                out += left.indices.contains(markers.count) && left[markers.count] ? pair.marker : pick(after: out, with: pair.with, without: pair.without)
                markers.append(open)
                rest = rest.dropFirst(pair.marker.count)
            } else {
                out.append("{")
                rest = rest.dropFirst()
            }
        }
        return (out + rest, markers)
    }

    // MARK: 읽는 소리

    /// 글의 끝소리 — 받침 없음 · ㄹ 받침 · 그 밖의 받침.
    private enum Sound {
        case open, rieul, closed

        init(endOf word: String) {
            var rest = word.unicodeScalars[...]
            while let last = rest.last, Self.isPassedOver(last) { rest.removeLast() }
            guard let last = rest.popLast() else { self = .open; return }
            if (0xAC00...0xD7A3).contains(last.value) {
                let final = (last.value - 0xAC00) % 28
                self = final == 0 ? .open : final == 8 ? .rieul : .closed
            } else if (0x11A8...0x11C2).contains(last.value) {   // 낱자로 풀어쓴 한글의 받침 — 파일 이름이 이 꼴로 온다
                self = last.value == 0x11AF ? .rieul : .closed
            } else if let digit = Self.digit(last) {
                self = Self.minutes(rest, digit) ?? Self.number(rest, digit)
            } else {
                self = .open
            }
        }

        /// 시각의 분 — 「11:48」은 「분」, 정각 「1:00」은 「시」로 읽는다. 시각이 아니면 nil.
        private static func minutes(_ rest: Substring.UnicodeScalarView, _ digit: Int) -> Sound? {
            let lead = Array(rest.suffix(3))
            guard lead.count == 3, self.digit(lead[0]) != nil, lead[1] == ":", let tens = self.digit(lead[2]) else { return nil }
            return tens == 0 && digit == 0 ? .open : .closed
        }

        /// 수의 끝소리 — 끝 자리가 0 이 아니거나 소수면 그 낱자, 0 으로 끝나는 정수면 자리 이름(십 · 백 · 천 · 만 · 억 · 조 · 경).
        private static func number(_ rest: Substring.UnicodeScalarView, _ digit: Int) -> Sound {
            let lead = rest.reversed().prefix { $0 == "," || $0 == "." || self.digit($0) != nil }
            if digit != 0 || lead.contains(".") {
                return switch digit {
                case 0, 3, 6: .closed          // 영 · 삼 · 육
                case 1, 7, 8: .rieul           // 일 · 칠 · 팔
                default: .open                 // 이 · 사 · 오 · 구
                }
            }
            let digits = lead.filter { $0 != "," }
            let zeros = digits.prefix { $0 == "0" }.count
            guard zeros < digits.count else { return .closed }   // 영
            return (11..<15).contains(zeros) ? .open : .closed   // 조만 받침이 없다 — 끝 0 이 열둘에서 열다섯(이 자리의 0 하나를 뺀 수)
        }

        private static func digit(_ scalar: Unicode.Scalar) -> Int? {
            ("0"..."9").contains(scalar) ? Int(scalar.value - 0x30) : nil
        }

        /// 소리로 읽지 않는 끝 글자 — 빈칸 · 닫는 괄호 · 낫표 · 화살괄호 · 따옴표.
        private static func isPassedOver(_ scalar: Unicode.Scalar) -> Bool {
            switch scalar {
            case ")", "]", "}", "」", "』", "〉", "》", "】", "〕", "）", "］", "｝", "\u{201D}", "\u{2019}", "\"", "'", "\t", "\u{200B}": true
            default: scalar.properties.generalCategory == .spaceSeparator
            }
        }
    }
}
