/// 글 하나의 꼴 — 글 표에 적힌 글(`.xcstrings` 의 값)을 값 끼움 · 조사 표시 · 틀린 꼴로 가른다.
///
/// 바른 값 끼움은 번호와 이름을 함께 적은 둘뿐이다 — 글은 「%1$(name)@」, 수는 「%2$(count)lld」. 번호가 없으면 값이 적힌 차례대로 채워져, 어순이 다른 언어에서 값이 뒤바뀌거나(글 ⟂ 글) 앱이 멈춘다(글 ⟂ 수).
/// 순수 함수다 — 글 표를 재는 도구와 앱이 같은 답을 얻는다.
public struct PhraseForm: Hashable, Sendable {
    /// 값 끼움 — 적힌 차례 그대로. 차례는 어순이라 언어마다 다를 수 있고, 한 언어가 쓰지 않는 값이 있어도 나머지는 번호대로 선다.
    /// 언어마다 같은 값이 드는지는 집합으로 견주되, 여러 말 꼴로 갈리는 수를 합쳐서 견준다 — 그 수는 여기가 아니라 `substitutions` 에 있다.
    public let slots: [Slot]
    /// 여러 말 꼴로 갈리는 수를 부르는 이름 — 「%#@people@」의 `people`. 적힌 차례 그대로 · 값의 번호와 꼴은 글 표의 그 열쇠(`substitutions` 의 `argNum` · `formatSpecifier`)에 있다.
    public let substitutions: [String]
    /// 조사 표시 — 「{을|를}」. 적힌 차례 그대로 · 한국어 글에만 선다.
    public let particles: [String]
    /// 틀린 꼴 — 비었으면 바른 글이다.
    public let faults: [Fault]

    /// - Parameters:
    ///   - text: 글 표에 적힌 글.
    ///   - inSubstitution: 여러 말 꼴의 갈래(`substitutions` 안의 글)인가 — 그 안에서만 제 수를 「%arg」로 부른다.
    ///   - keyTakesValues: 같은 열쇠의 다른 언어나 갈래에 값이 드는가 — 그러면 시스템이 이 글도 값을 끼우는 꼴로 읽어, 값을 하나도 쓰지 않는 글도 「%」 를 「%%」 로 적는다.
    public init(_ text: String, inSubstitution: Bool = false, keyTakesValues: Bool = false) {
        var reader = PhraseFormReader(text, inSubstitution: inSubstitution, takesValues: inSubstitution || keyTakesValues)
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
            /// 정수 — 천 단위 쉼표가 붙는다(「2,026」). 해처럼 쉼표 없이 보일 수는 글로 지어 `@` 로 끼운다.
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
            /// 번호가 없다 — 「%(name)@」 · 「%@」 · 「%lld」. 번호는 1부터다(「%0$(name)@」 · 「%0$#@people@」도 없는 것이다).
            /// 「%」 바로 뒤의 영문자도 여기 든다(「3%p」) — 글 표 컴파일러가 값으로 읽는다. 「%p」 는 값이 드는 글에 「%1$(change)@%%p」 로 적는다.
            public static let unnumbered = Reason(rawValue: "unnumbered")
            /// 이름이 없다 — 「%1$@」.
            public static let unnamed = Reason(rawValue: "unnamed")
            /// 번호가 이름 뒤에 있다 — 「%(name)1$@」. 값이 끼지 않고 글자 그대로 나온다.
            public static let misplacedNumber = Reason(rawValue: "misplacedNumber")
            /// 모르는 값 꼴 — 「%1$(ratio)f」. 소수 · 때 · 돈은 글로 지어 `@` 로 끼운다.
            public static let unknownKind = Reason(rawValue: "unknownKind")
            /// 번호와 이름이 하나씩 짝이 아니다 — 「%1$(a)@ %1$(b)@」 · 「%1$(a)@ %2$(a)@」 — 거나 한 값의 꼴이 둘이다 — 「%1$(a)@ %1$(a)lld」.
            public static let conflictingSlots = Reason(rawValue: "conflictingSlots")
            /// 값이 드는 글의 홀로 선 「%」 — 「%%」 로 적는다.
            public static let barePercent = Reason(rawValue: "barePercent")
            /// 여러 말 꼴의 갈래 밖에 적힌 「%arg」.
            public static let strayArgument = Reason(rawValue: "strayArgument")
            /// 닫힌 목록(`KoreanParticle.markers`)에 없는 조사 표시 — 「{를|을}」 · 한쪽 괄호가 빠진 「{을|를」.
            public static let unknownParticle = Reason(rawValue: "unknownParticle")
            /// 값 끼움이 되다 만 토막 — 「%1(name)@」 · 「%1$(name)」 · 「% 1$(name)@」. 값이 끼지 않고 글자 그대로 나온다.
            public static let brokenSlot = Reason(rawValue: "brokenSlot")
            /// 값이 들지 않는 글의 「%%」 — 두 글자가 그대로 보인다. 「%」 하나로 적는다.
            public static let doubledPercent = Reason(rawValue: "doubledPercent")
            /// 이 SDK 가 아는 낱말 — 차례 그대로.
            public static let known: [Reason] = [
                .unnumbered, .unnamed, .misplacedNumber, .unknownKind, .conflictingSlots, .barePercent, .strayArgument, .unknownParticle, .brokenSlot, .doubledPercent,
            ]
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
    /// 값이 드는 글인가 — 바르든 틀리든 값 끼움이 하나라도 섰다. 값이 들면 「%」 를 「%%」 로 적고, 들지 않으면 글자 그대로 「%」 로 적는다.
    private var takesValues: Bool
    private var singles: [PhraseForm.Fault] = []
    private var doubles: [PhraseForm.Fault] = []

    init(_ text: String, inSubstitution: Bool, takesValues: Bool) {
        rest = text[...]
        self.inSubstitution = inSubstitution
        self.takesValues = takesValues
    }

    mutating func read() {
        while let next = rest.firstIndex(where: { "%{$|".contains($0) }) {
            rest = rest[next...]
            switch rest.first {
            case "%": readValue()
            case "$": readLoose(/\$\([^()%]*\)(?:@|l{0,2}d)?/, .brokenSlot)     // 「%」 가 빠진 값 끼움
            case "|": readLoose(/\|[^{}|\s]*\}/, .unknownParticle)             // 여는 괄호가 빠진 조사 표시
            default: readBrace()
            }
        }
        faults += takesValues ? singles : doubles
    }

    // MARK: 값 끼움

    private mutating func readValue() {
        if rest.hasPrefix("%%") {
            doubles.append(.init(text: "%%", reason: .doubledPercent))
            rest = rest.dropFirst(2)
            return
        }
        if rest.hasPrefix("%arg") {
            if !inSubstitution { faults.append(.init(text: "%arg", reason: .strayArgument)) }
            takesValues = true
            rest = rest.dropFirst(4)
            return
        }
        if let match = rest.prefixMatch(of: /%(?:(?<number>[0-9]+)\$)?#@(?<name>[^@%]+)@/) {
            if let number = match.output.number, number.allSatisfy({ $0 == "0" }) {
                faults.append(.init(text: String(match.output.0), reason: .unnumbered))
            } else {
                substitutions.append(String(match.output.name))
            }
            takesValues = true
            rest = rest[match.range.upperBound...]
            return
        }
        let slot = /%(?:(?<number>[0-9]+)\$)?(?:\((?<name>[^()%]*)\))?(?:(?<late>[0-9]+)\$)?(?<flags>[-+#0' ]*[0-9]*(?:\.[0-9]*)?)(?<kind>(?:hh|h|ll|l|q|L|z|t|j)?[@a-zA-Z])/
        guard let match = rest.prefixMatch(of: slot) else { return readPercent() }
        let out = match.output, written = String(out.0)
        // 「100% full」 — 빈칸 뒤의 글자는 번호도 이름도 없으면 값 꼴이 아니라 글이다
        if out.number == nil, out.name == nil, out.late == nil, out.flags.contains(" ") { return readPercent() }
        takesValues = true
        rest = rest[match.range.upperBound...]
        let kind = PhraseForm.Slot.Kind(rawValue: String(out.flags + out.kind))
        if out.late != nil { return faults.append(.init(text: written, reason: .misplacedNumber)) }
        guard let number = out.number.flatMap({ Int($0) }), number > 0 else { return faults.append(.init(text: written, reason: .unnumbered)) }
        guard let name = out.name.map(String.init), !name.isEmpty else { return faults.append(.init(text: written, reason: .unnamed)) }
        guard PhraseForm.Slot.Kind.known.contains(kind) else { return faults.append(.init(text: written, reason: .unknownKind)) }
        let found = PhraseForm.Slot(number: number, name: name, kind: kind)
        if slots.contains(where: { ($0.number == number || $0.name == name) && $0 != found }) { return faults.append(.init(text: written, reason: .conflictingSlots)) }
        slots.append(found)
    }

    /// 값 끼움으로 읽히지 않는 「%」 — 되다 만 값 끼움이거나, 글자 「%」 다(「100% (전체)」 · 「50% $5」).
    private mutating func readPercent() {
        let afterDigit = rest.startIndex > rest.base.startIndex && rest.base[rest.base.index(before: rest.startIndex)].isNumber
        let broken = rest.prefixMatch(of: /%[-+#' ]*[0-9]*\$ *(?:\([^()%]*\)(?: *(?:@|l{0,2}d))?|\([^()%\s]*)/)
            ?? rest.prefixMatch(of: /%[-+#']*[0-9]+\$/)
            ?? rest.prefixMatch(of: /%[0-9 ]*\([^()%]*\) *(?:@|l{0,2}d\b)/)
            ?? (afterDigit ? nil : rest.prefixMatch(of: /%[0-9]*\([^()%]*\)/))
        if let broken {
            faults.append(.init(text: String(broken.output), reason: .brokenSlot))
            takesValues = true
            rest = rest[broken.range.upperBound...]
        } else {
            singles.append(.init(text: "%", reason: .barePercent))
            rest = rest.dropFirst()
        }
    }

    // MARK: 조사 표시

    private mutating func readBrace() {
        if let pair = KoreanParticle.pair(leading: rest) {
            particles.append(pair.marker)
            rest = rest.dropFirst(pair.marker.count)
        } else if rest.prefixMatch(of: /\{[^{}|]*\|[^{}]*\}/) != nil {
            readLoose(/\{[^{}|]*\|[^{}]*\}/, .unknownParticle)
        } else {
            readLoose(/\{[^{}|\s]*\|[^{}|\s]*/, .unknownParticle)                 // 닫는 괄호가 빠진 조사 표시
        }
    }

    /// 틀린 토막이면 알리고 건너뛴다 — 아니면 글자 하나를 지난다.
    private mutating func readLoose(_ pattern: Regex<Substring>, _ reason: PhraseForm.Fault.Reason) {
        guard let match = rest.prefixMatch(of: pattern) else {
            rest = rest.dropFirst()
            return
        }
        faults.append(.init(text: String(match.output), reason: reason))
        if reason == .brokenSlot { takesValues = true }
        rest = rest[match.range.upperBound...]
    }
}
