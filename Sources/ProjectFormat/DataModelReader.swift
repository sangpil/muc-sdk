// MARK: - 경로를 아는 읽개

/// 읽는 동안 모은 모르는 키의 자리 — 읽개들이 함께 쓴다.
final class Notes {
    private(set) var lines: [String] = []
    func add(_ line: String) { lines.append(line) }
}

/// JSON 객체 하나와 그 경로 — 틀린 자리를 `schema.entities[3].fields[7].type` 꼴로 댄다.
struct Reader {
    let fields: [String: JSONValue]
    let path: String
    let notes: Notes

    init(_ fields: [String: JSONValue], path: String, notes: Notes) {
        self.fields = fields
        self.path = path
        self.notes = notes
    }

    func at(_ key: String) -> String { path.isEmpty ? key : (key.isEmpty ? path : "\(path).\(key)") }

    func error(_ key: String, _ reason: String) -> IsoDataError { .invalid(path: at(key), reason: reason) }

    /// 아는 키 밖의 칸을 돌려준다(읽기 규율 ③ — 보존) · 자리마다 한 줄을 남긴다.
    func keep(_ keys: Set<String>) -> [String: JSONValue] {
        var out: [String: JSONValue] = [:]
        for k in fields.keys.sorted() where !keys.contains(k) {
            out[k] = fields[k]
            notes.add("\(at(k)) — 이 판의 칸이 아니다 · 보존해 되쓴다")
        }
        return out
    }

    func value(_ key: String) throws -> JSONValue {
        guard let v = fields[key] else { throw error(key, "빠졌다") }
        return v
    }

    func string(_ key: String) throws -> String {
        guard case .string(let s) = try value(key) else { throw error(key, "글자여야 한다") }
        return s
    }

    func optionalString(_ key: String) throws -> String? {
        guard let v = fields[key], !v.isNull else { return nil }
        guard case .string(let s) = v else { throw error(key, "글자여야 한다") }
        return s
    }

    func optionalBool(_ key: String) throws -> Bool? {
        guard let v = fields[key], !v.isNull else { return nil }
        guard case .bool(let b) = v else { throw error(key, "참거짓이어야 한다") }
        return b
    }

    func optionalInt(_ key: String) throws -> Int? {
        guard let v = fields[key], !v.isNull else { return nil }
        // `Int(exactly:)` — 소수 · Int 로 담기지 않는 큰 수(1e20)는 트랩이 아니라 거부.
        guard let n = v.integerValue, let i = Int(exactly: n) else { throw error(key, "정수여야 한다") }
        return i
    }

    func optionalStrings(_ key: String) throws -> [String]? {
        guard let v = fields[key], !v.isNull else { return nil }
        guard case .array(let a) = v else { throw error(key, "글자 배열이어야 한다") }
        return try a.enumerated().map { i, item in
            guard case .string(let s) = item else { throw error("\(key)[\(i)]", "글자여야 한다") }
            return s
        }
    }

    func object(_ key: String) throws -> Reader {
        guard case .object(let o) = try value(key) else { throw error(key, "객체여야 한다") }
        return Reader(o, path: at(key), notes: notes)
    }

    func optionalObject(_ key: String) throws -> Reader? {
        guard let v = fields[key], !v.isNull else { return nil }
        guard case .object(let o) = v else { throw error(key, "객체여야 한다") }
        return Reader(o, path: at(key), notes: notes)
    }

    func child(_ key: String) throws -> Reader { try object(key) }

    func optionalArray(_ key: String) throws -> [Reader]? {
        guard let v = fields[key], !v.isNull else { return nil }
        guard case .array(let a) = v else { throw error(key, "배열이어야 한다") }
        return try a.enumerated().map { i, item in
            guard case .object(let o) = item else { throw error("\(key)[\(i)]", "객체여야 한다") }
            return Reader(o, path: at("\(key)[\(i)]"), notes: notes)
        }
    }
}
