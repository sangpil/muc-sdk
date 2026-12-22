import Foundation

/// 정규화의 값 — 수를 십진으로 든다(JSON 글의 수 글자를 읽은 그대로 · 부동소수로 흐리지 않는다).
enum CanonicalValue: Encodable {
    case null
    case bool(Bool)
    case number(Decimal)
    case string(String)
    case array([CanonicalValue])
    case object([String: CanonicalValue])

    /// JSON 글 → 값. 빈 값(nil · `null` · 읽지 못하는 글)은 nil.
    static func parse(_ json: String?) -> CanonicalValue? {
        guard let json, let data = json.data(using: .utf8),
              let any = try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed]) else { return nil }
        let v = CanonicalValue(any)
        if case .null = v { return nil }
        return v
    }

    init(_ any: Any) {
        switch any {
        case is NSNull: self = .null
        case let s as String: self = .string(s)
        case let n as NSNumber:
            if CFGetTypeID(n) == CFBooleanGetTypeID() { self = .bool(n.boolValue); return }
            self = .number(Decimal(string: n.stringValue, locale: Locale(identifier: "en_US_POSIX")) ?? n.decimalValue)
        case let a as [Any]: self = .array(a.map(CanonicalValue.init))
        case let o as [String: Any]: self = .object(o.mapValues(CanonicalValue.init))
        default: self = .null
        }
    }

    var objectFields: [String: CanonicalValue]? { if case .object(let o) = self { o } else { nil } }

    /// 키 정렬 · 빗금 그대로의 한 줄 · 빈 값은 nil.
    var text: String? {
        if case .null = self { return nil }
        let e = JSONEncoder()
        e.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return (try? e.encode(self)).map { String(decoding: $0, as: UTF8.self) }
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        switch self {
        case .null: try c.encodeNil()
        case .bool(let b): try c.encode(b)
        case .number(let n): try c.encode(n)
        case .string(let s): try c.encode(s)
        case .array(let a): try c.encode(a)
        case .object(let o): try c.encode(o)
        }
    }
}
