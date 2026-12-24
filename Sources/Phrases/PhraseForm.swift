/// 글 하나의 꼴 — 글 표에 적힌 글(`.xcstrings` 의 값)을 값 끼움 · 조사 표시 · 틀린 꼴로 가른다.
///
/// 바른 값 끼움은 번호와 이름을 함께 적은 둘뿐이다 — 글은 「%1$(name)@」, 수는 「%2$(count)lld」. 번호가 없으면 값이 적힌 차례대로 채워져, 어순이 다른 언어에서 값이 뒤바뀌거나(글 ⟂ 글) 앱이 멈춘다(글 ⟂ 수).
/// 순수 함수다 — 글 표를 재는 도구와 앱이 같은 답을 얻는다.
public struct PhraseForm: Hashable, Sendable {
    /// 값 끼움 — 적힌 차례 그대로. 언어마다 같은 값이 드는지는 집합으로 견준다(차례는 어순이라 다를 수 있다).
    public let slots: [Slot]
    /// 여러 말 꼴로 갈리는 수를 부르는 이름 — 「%#@people@」의 `people`(글 표의 `substitutions` 열쇠). 적힌 차례 그대로.
    public let substitutions: [String]
    /// 조사 표시 — 「{을|를}」. 적힌 차례 그대로 · 한국어 글에만 선다.
    public let particles: [String]
    /// 틀린 꼴 — 비었으면 바른 글이다.
    public let faults: [Fault]

    /// - Parameters:
    ///   - text: 글 표에 적힌 글.
    ///   - inSubstitution: 여러 말 꼴의 갈래(`substitutions` 안의 글)인가 — 그 안에서만 제 수를 「%arg」로 부른다.
    public init(_ text: String, inSubstitution: Bool = false) {
        var reader = PhraseFormReader(text, inSubstitution: inSubstitution)
        reader.read()
        slots = reader.slots
        substitutions = reader.substitutions
        particles = reader.particles
        faults = reader.faults
    }

    /// 값 끼움 하나 — 「%1$(name)@」.
    public struct Slot: Hashable, Sendable {
        /// 몇째 값인가 — 1부터.
        public let number: Int
        /// 값의 이름 — 글 표 컴파일러가 낳는 함수의 인자 이름이 된다.
        public let name: String
        /// 값의 꼴.
        public let kind: Kind
        public init(number: Int, name: String, kind: Kind) { self.number = number; self.name = name; self.kind = kind }

        /// 값의 꼴 — 열린 꼴(아는 낱말 + 모르는 낱말도 그대로 든다 · 부르는 쪽은 `default` 를 둔다).
        public struct Kind: RawRepresentable, Codable, Hashable, Sendable {
            public let rawValue: String
            public init(rawValue: String) { self.rawValue = rawValue }
            /// 글.
            public static let text = Kind(rawValue: "@")
            /// 정수 — 그 언어의 천 단위 쉼표가 붙는다.
            public static let integer = Kind(rawValue: "lld")
            /// 이 SDK 가 아는 낱말 — 차례 그대로.
            public static let known: [Kind] = [.text, .integer]
            public init(from decoder: Decoder) throws { rawValue = try decoder.singleValueContainer().decode(String.self) }
            public func encode(to encoder: Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(rawValue) }
        }
    }

    /// 틀린 꼴 하나.
    public struct Fault: Hashable, Sendable {
        /// 틀린 토막 — 적힌 글자 그대로.
        public let text: String
        public let reason: Reason

        /// 틀린 까닭 — 열린 꼴(아는 낱말 + 모르는 낱말도 그대로 든다 · 부르는 쪽은 `default` 를 둔다).
        public struct Reason: RawRepresentable, Codable, Hashable, Sendable {
            public let rawValue: String
            public init(rawValue: String) { self.rawValue = rawValue }
            /// 번호가 없다 — 「%(name)@」 · 「%@」 · 「%lld」.
            public static let unnumbered = Reason(rawValue: "unnumbered")
            /// 이름이 없다 — 「%1$@」.
            public static let unnamed = Reason(rawValue: "unnamed")
            /// 번호가 이름 뒤에 있다 — 「%(name)1$@」. 값이 끼지 않고 글자 그대로 나온다.
            public static let misplacedNumber = Reason(rawValue: "misplacedNumber")
            /// 모르는 값 꼴 — 「%1$(ratio)f」. 소수 · 때 · 돈은 글로 지어 `@` 로 끼운다.
            public static let unknownKind = Reason(rawValue: "unknownKind")
            /// 같은 번호가 이름이나 꼴이 다른 값을 가리킨다 — 「%1$(a)@ %1$(b)lld」.
            public static let conflictingSlots = Reason(rawValue: "conflictingSlots")
            /// 값이 드는 글의 홀로 선 「%」 — 「%%」 로 적는다.
            public static let barePercent = Reason(rawValue: "barePercent")
            /// 여러 말 꼴의 갈래 밖에 적힌 「%arg」.
            public static let strayArgument = Reason(rawValue: "strayArgument")
            /// 닫힌 목록(`KoreanParticle.markers`)에 없는 조사 표시 — 「{를|을}」.
            public static let unknownParticle = Reason(rawValue: "unknownParticle")
            /// 이 SDK 가 아는 낱말 — 차례 그대로.
            public static let known: [Reason] = [.unnumbered, .unnamed, .misplacedNumber, .unknownKind, .conflictingSlots, .barePercent, .strayArgument, .unknownParticle]
            public init(from decoder: Decoder) throws { rawValue = try decoder.singleValueContainer().decode(String.self) }
            public func encode(to encoder: Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(rawValue) }
        }
    }
}

/// 글 하나를 앞에서부터 읽는 손 — `%` 토막과 `{…|…}` 만 가르고 나머지는 글자로 지난다.
struct PhraseFormReader {
    private(set) var slots: [PhraseForm.Slot] = []
    private(set) var substitutions: [String] = []
    private(set) var particles: [String] = []
    private(set) var faults: [PhraseForm.Fault] = []

    private var rest: Substring
    private let inSubstitution: Bool
    private var barePercents: [PhraseForm.Fault] = []

    init(_ text: String, inSubstitution: Bool) {
        rest = text[...]
        self.inSubstitution = inSubstitution
    }

    mutating func read() {
        while let next = rest.firstIndex(where: { $0 == "%" || $0 == "{" }) {
            rest = rest[next...]
            if rest.first == "%" { readValue() } else { readBrace() }
        }
        // 값이 들지 않는 글의 「%」 는 글자다 — 값이 드는 글에서만 「%%」 로 적는다
        if !slots.isEmpty || !substitutions.isEmpty || inSubstitution { faults += barePercents }
    }

    // MARK: 값 끼움

    private mutating func readValue() {
        if rest.hasPrefix("%%") { rest = rest.dropFirst(2); return }
        if rest.hasPrefix("%arg") {
            if !inSubstitution { faults.append(.init(text: "%arg", reason: .strayArgument)) }
            rest = rest.dropFirst(4)
            return
        }
        if let match = rest.prefixMatch(of: /%(?:[0-9]+\$)?#@(?<name>[^@%]+)@/) {
            substitutions.append(String(match.output.name))
            rest = rest[match.range.upperBound...]
            return
        }
        let slot = /%(?:(?<number>[0-9]+)\$)?(?:\((?<name>[^()%]*)\))?(?:(?<late>[0-9]+)\$)?(?<flags>[-+#0' ]*[0-9]*(?:\.[0-9]*)?)(?<kind>(?:hh|h|ll|l|q|L|z|t|j)?[@a-zA-Z])/
        guard let match = rest.prefixMatch(of: slot) else {
            barePercents.append(.init(text: "%", reason: .barePercent))
            rest = rest.dropFirst()
            return
        }
        let out = match.output, written = String(out.0)
        let marked = out.number != nil || out.name != nil || out.late != nil
        // 「100% full」 — 빈칸 뒤의 글자는 번호도 이름도 없으면 값 꼴이 아니라 글이다
        if !marked, out.flags.contains(" ") {
            barePercents.append(.init(text: "%", reason: .barePercent))
            rest = rest.dropFirst()
            return
        }
        rest = rest[match.range.upperBound...]
        let kind = PhraseForm.Slot.Kind(rawValue: String(out.flags + out.kind))
        if out.late != nil { return faults.append(.init(text: written, reason: .misplacedNumber)) }
        guard let number = out.number.flatMap({ Int($0) }), number > 0 else { return faults.append(.init(text: written, reason: .unnumbered)) }
        guard let name = out.name, !name.isEmpty else { return faults.append(.init(text: written, reason: .unnamed)) }
        guard PhraseForm.Slot.Kind.known.contains(kind) else { return faults.append(.init(text: written, reason: .unknownKind)) }
        let found = PhraseForm.Slot(number: number, name: String(name), kind: kind)
        if slots.contains(where: { $0.number == number && $0 != found }) { return faults.append(.init(text: written, reason: .conflictingSlots)) }
        slots.append(found)
    }

    // MARK: 조사 표시

    private mutating func readBrace() {
        if let pair = KoreanParticle.pair(leading: rest) {
            particles.append(pair.marker)
            rest = rest.dropFirst(pair.marker.count)
            return
        }
        if let match = rest.prefixMatch(of: /\{[^{}|]*\|[^{}]*\}/) {
            faults.append(.init(text: String(match.output), reason: .unknownParticle))
            rest = rest[match.range.upperBound...]
            return
        }
        rest = rest.dropFirst()
    }
}
