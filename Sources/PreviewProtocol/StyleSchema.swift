import ProjectFormat

/// 화면 하나(또는 화면 위에 얹는 층 하나)의 Style **서술** — 프로젝트가 내는 데이터. JSON 꼴:
/// `{"screen":"…","elements":[{"id","label","snapPrefix","effects"?}],"fields":[{"name","kind","element","label"?}],"texts"?:[{"name","element","label"?,"maxLength"}],`
/// `"slots"?:[{"name","element","snap"?,"label"?,"kinds"}],"defaults":{…}}`
/// (칸의 `label` 은 선택 · 절의 `effects` · `texts` · `slots` 는 선택 — 없으면 빈 목록 · 빈 목록이면 줄에 쓰지 않는다 · 문구의 `maxLength` 가 없으면 `StyleText.defaultMaxLength` ·
/// 자리의 `kinds` 가 없으면 `StyleSlot.defaultKinds`).
/// `defaults` 는 화면의 기본값(파일에 없는 칸 · 문구를 채운다 — 칸이 늘어도 옛 안 파일이 읽힌다).
public struct StyleSchema: Equatable, Sendable {
    public let screen: String
    public let elements: [StyleElement]
    public let fields: [StyleField]
    /// 문구 칸 — 빈 목록이 기본(문구를 내지 않는 서술).
    public let texts: [StyleText]
    /// 자리 칸 — 빈 목록이 기본(자리를 내지 않는 서술).
    public let slots: [StyleSlot]
    public let defaults: StyleValues
    public init(screen: String, elements: [StyleElement], fields: [StyleField], defaults: StyleValues) {
        self.init(screen: screen, elements: elements, fields: fields, texts: [], slots: [], defaults: defaults)
    }
    public init(screen: String, elements: [StyleElement], fields: [StyleField], texts: [StyleText], defaults: StyleValues) {
        self.init(screen: screen, elements: elements, fields: fields, texts: texts, slots: [], defaults: defaults)
    }
    public init(screen: String, elements: [StyleElement], fields: [StyleField], texts: [StyleText], slots: [StyleSlot], defaults: StyleValues) {
        self.screen = screen; self.elements = elements; self.fields = fields; self.texts = texts; self.slots = slots; self.defaults = defaults
    }

    /// 값 한 덩이를 서술로 잰다 — 없는 칸은 기본값으로 채우고 · 칸마다 꼴을 재 다시 쓰고(스칼라의 남는 열쇠는 떨어진다) · 서술에 없는 칸은 뺀다.
    /// 문구는 글자여야 하고(아니면 거부) 저장 꼴로 다시 쓴다(`StyleText.normalized` — 비면 기본 글 · 기본 글도 같은 꼴로 잰다).
    /// 문구 이름이 칸 이름 · 다른 문구 이름과 겹치면 거부한다. 자리는 글자여야 하고 빈 글 ⟂ 참조의 꼴이어야 한다(아니면 `StyleSlotError` · 받지 않는 종류의 참조는 빈 글로) ·
    /// 없으면 기본 값(`defaults` 의 같은 칸 · 그것도 없으면 빈 글) · 이름이 칸 · 문구 · 다른 자리와 겹치면 거부한다.
    /// 프로젝트의 Style 타입이 읽고 다시 쓴 것과 같은 값이다.
    public func normalize(_ style: StyleValues) throws -> StyleValues {
        var out: StyleValues = [:]
        for f in fields {
            guard let v = style[f.name] ?? defaults[f.name] else { throw StyleSchemaError.missing(screen, f.name) }
            guard let n = f.kind.normalized(v) else { throw StyleSchemaError.badValue(screen, f.name, f.kind, v) }
            out[f.name] = n
        }
        for t in texts {
            guard out[t.name] == nil else { throw StyleTextError.nameTaken(screen, t.name) }
            out[t.name] = .string(try resolved(t, style[t.name]))
        }
        for slot in slots {
            guard out[slot.name] == nil else { throw StyleSlotError.nameTaken(screen, slot.name) }
            out[slot.name] = .string(try resolved(slot, style[slot.name] ?? defaults[slot.name] ?? ""))
        }
        return out
    }

    /// 자리 하나의 값 — 사전의 그 칸(nil = 비었다 → 기본 값 · 기본 값도 없으면 빈 글)의 글자. 사전으로 다루는 화면 코드가 자리를 읽는 손이다.
    /// 읽기는 관대하다 — 값이 글자가 아니거나 꼴이 아니면 빈 글(원래 이미지)로 읽는다(거부는 `normalize` 의 몫 · 받지 않는 종류는 둘 다 빈 글). 서술에 없는 자리는 nil.
    /// 참조로 풀려면 `StyleSlot.Reference.parse`.
    public func slot(_ name: String, in style: StyleValues?) -> String? {
        guard let s = slots.first(where: { $0.name == name }) else { return nil }
        guard case .string(let v)? = style?[name] ?? defaults[name] else { return "" }
        return s.normalized(v) ?? ""
    }

    private func resolved(_ s: StyleSlot, _ value: JSONValue) throws -> String {
        guard case .string(let v) = value else { throw StyleSlotError.notText(screen, s.name, value) }
        guard let n = s.normalized(v) else { throw StyleSlotError.badReference(screen, s.name, v) }
        return n
    }

    /// 문구 하나의 글 — 값(사전의 그 칸 · nil = 비었다)을 저장 꼴로 · 비면 기본 글. 사전으로 다루는 화면 코드가 문구를 읽는 손이다
    /// (프로젝트의 Style 타입으로 푸는 쪽은 그 타입의 `String` 칸을 읽는다 — 엔진이 쓴 값은 이미 저장 꼴이다).
    /// 읽기는 관대하다 — 값이 글자가 아니면 기본 글로 읽는다(거부는 `normalize` 의 몫). 서술에 없는 문구 · 기본 글도 글자가 아니면 nil.
    public func text(_ name: String, in style: StyleValues?) -> String? {
        guard let t = texts.first(where: { $0.name == name }) else { return nil }
        if case .string(let s)? = style?[name], let n = t.normalized(s) { return n }
        guard case .string(let d)? = defaults[name] else { return nil }
        return t.normalized(d) ?? ""
    }

    private func resolved(_ t: StyleText, _ value: JSONValue?) throws -> String {
        if let value {
            guard case .string(let s) = value else { throw StyleTextError.notText(screen, t.name, value) }
            if let n = t.normalized(s) { return n }
        }
        guard let d = defaults[t.name] else { throw StyleSchemaError.missing(screen, t.name) }
        guard case .string(let s) = d else { throw StyleTextError.notText(screen, t.name, d) }
        return t.normalized(s) ?? ""
    }
}

extension StyleSchema: Codable {
    private struct WireField: Codable { var name: String; var kind: FieldKind; var element: String; var label: String? }
    private struct WireText: Codable { var name: String; var element: String; var label: String?; var maxLength: Int? }
    private struct WireSlot: Codable { var name: String; var element: String; var snap: String?; var label: String?; var kinds: [String]? }
    private enum Keys: String, CodingKey { case screen, elements, fields, texts, slots, defaults }
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: Keys.self)
        screen = try c.decode(String.self, forKey: .screen)
        elements = try c.decode([StyleElement].self, forKey: .elements)
        let byID = Dictionary(elements.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        fields = try c.decode([WireField].self, forKey: .fields).map { w in
            guard let e = byID[w.element] else {
                throw DecodingError.dataCorruptedError(forKey: .fields, in: c, debugDescription: "칸 \(w.name) 의 절 \(w.element) 이 elements 에 없다")
            }
            return StyleField(name: w.name, kind: w.kind, element: e, label: w.label)
        }
        var taken = Set(fields.map(\.name))
        texts = try (c.decodeIfPresent([WireText].self, forKey: .texts) ?? []).map { w in
            guard let e = byID[w.element] else {
                throw DecodingError.dataCorruptedError(forKey: .texts, in: c, debugDescription: "문구 \(w.name) 의 절 \(w.element) 이 elements 에 없다")
            }
            guard taken.insert(w.name).inserted else {
                throw DecodingError.dataCorruptedError(forKey: .texts, in: c, debugDescription: "문구 \(w.name) 의 이름이 칸 · 다른 문구와 겹친다")
            }
            if let m = w.maxLength, m < 1 {
                throw DecodingError.dataCorruptedError(forKey: .texts, in: c, debugDescription: "문구 \(w.name) 의 최대 길이 \(m) 이 1 보다 작다")
            }
            return StyleText(name: w.name, element: e, label: w.label, maxLength: w.maxLength ?? StyleText.defaultMaxLength)
        }
        slots = try (c.decodeIfPresent([WireSlot].self, forKey: .slots) ?? []).map { w in
            guard let e = byID[w.element] else {
                throw DecodingError.dataCorruptedError(forKey: .slots, in: c, debugDescription: "자리 \(w.name) 의 절 \(w.element) 이 elements 에 없다")
            }
            guard taken.insert(w.name).inserted else {
                throw DecodingError.dataCorruptedError(forKey: .slots, in: c, debugDescription: "자리 \(w.name) 의 이름이 칸 · 문구 · 다른 자리와 겹친다")
            }
            if let k = w.kinds, k.isEmpty {
                throw DecodingError.dataCorruptedError(forKey: .slots, in: c, debugDescription: "자리 \(w.name) 이 받는 종류가 없다")
            }
            if let bad = w.kinds?.first(where: { !StyleSlot.Reference.isKindWord($0) }) {
                throw DecodingError.dataCorruptedError(forKey: .slots, in: c, debugDescription: "자리 \(w.name) 의 종류 낱말 \(bad) 이 꼴이 아니다(ASCII 영문자 · 숫자 · - · _)")
            }
            return StyleSlot(name: w.name, element: e, snap: w.snap, label: w.label, kinds: w.kinds ?? StyleSlot.defaultKinds)
        }
        defaults = try c.decode(StyleValues.self, forKey: .defaults)
    }
    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: Keys.self)
        try c.encode(screen, forKey: .screen)
        try c.encode(elements, forKey: .elements)
        try c.encode(fields.map { WireField(name: $0.name, kind: $0.kind, element: $0.element.id, label: $0.label) }, forKey: .fields)
        if !texts.isEmpty {
            try c.encode(texts.map { WireText(name: $0.name, element: $0.element.id, label: $0.label, maxLength: $0.maxLength) }, forKey: .texts)
        }
        if !slots.isEmpty {
            try c.encode(slots.map { WireSlot(name: $0.name, element: $0.element.id, snap: $0.snap, label: $0.label, kinds: $0.kinds) }, forKey: .slots)
        }
        try c.encode(defaults, forKey: .defaults)
    }
}

public enum StyleSchemaError: Error, CustomStringConvertible {
    case missing(String, String)
    case badValue(String, String, FieldKind, JSONValue)
    public var description: String {
        switch self {
        case .missing(let s, let f): return "\(s) — 칸 \(f) 의 값도 기본값도 없다"
        case .badValue(let s, let f, let k, let v): return "\(s) — 칸 \(f) 의 값이 \(k) 꼴이 아니다: \(v.text(pretty: false))"
        }
    }
}

/// 문구가 서지 않는다(`StyleSchema.normalize`) — 값도 기본 글도 없으면 칸과 같은 `StyleSchemaError.missing` 이다.
public enum StyleTextError: Error, CustomStringConvertible {
    /// 문구의 값(또는 기본 글)이 글자가 아니다 — 화면 · 문구 이름 · 값.
    case notText(String, String, JSONValue)
    /// 문구 이름이 칸 이름 · 다른 문구 이름과 겹친다(한 사전의 한 칸이라 둘이 설 수 없다) — 화면 · 문구 이름.
    case nameTaken(String, String)
    public var description: String {
        switch self {
        case .notText(let s, let t, let v): return "\(s) — 문구 \(t) 의 값이 글자가 아니다: \(v.text(pretty: false))"
        case .nameTaken(let s, let t): return "\(s) — 문구 \(t) 의 이름이 칸 · 다른 문구와 겹친다"
        }
    }
}

/// 자리가 서지 않는다(`StyleSchema.normalize`) — 자리의 오류는 칸 · 문구의 오류 열거(닫힌 열거)에 갈래를 더하지 않고 이 타입으로 낸다.
public enum StyleSlotError: Error, CustomStringConvertible {
    /// 자리의 값(또는 기본 값)이 글자가 아니다 — 화면 · 자리 이름 · 값.
    case notText(String, String, JSONValue)
    /// 빈 글도 `<종류>:<이름>` 꼴도 아니다(이름의 경로 글자 · 숨김 · 공백 · 제어 · 서식 문자 포함) — 화면 · 자리 이름 · 값.
    case badReference(String, String, String)
    /// 자리 이름이 칸 · 문구 · 다른 자리와 겹친다 — 화면 · 자리 이름.
    case nameTaken(String, String)
    public var description: String {
        switch self {
        case .notText(let s, let n, let v): return "\(s) — 자리 \(n) 의 값이 글자가 아니다: \(v.text(pretty: false))"
        case .badReference(let s, let n, let v): return "\(s) — 자리 \(n) 의 값이 빈 글도 <종류>:<이름> 꼴도 아니다: \(v)"
        case .nameTaken(let s, let n): return "\(s) — 자리 \(n) 의 이름이 칸 · 문구 · 다른 자리와 겹친다"
        }
    }
}
