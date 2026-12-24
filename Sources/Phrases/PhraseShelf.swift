import Foundation

/// 글 표를 읽는 손 — 언어 하나의 표에서 글 하나를 찾는다. 값이 들지 않는 글은 한 번만 풀어 쥔다.
enum PhraseShelf {
    /// 푼 글 — `isKey` 는 표에 적힌 글이 열쇠와 같은가.
    struct Found: Sendable { let text: String, isKey: Bool }

    /// 글 하나의 꼴 — 값이 들지 않는 글(다 푼 것) · 값이 드는 글 · 그 언어에 없음.
    private enum Entry { case plain(Found), template, missing }

    /// 표 이름이 없는 글이 사는 표.
    static let defaultTable = "Localizable"

    /// 그 언어의 글 — 없으면 nil(다른 언어로 떨어지는 것은 부르는 쪽의 몫).
    static func find(_ resource: LocalizedStringResource, in code: LanguageCode) -> Found? {
        switch entry(resource, code) {
        case .plain(let found): found
        case .template: Found(text: fill(resource, code), isKey: false)
        case .missing: nil
        }
    }

    // MARK: 찾기

    private struct Key: Hashable {
        let code: LanguageCode, table: String, key: String, place: Place

        // 화면이 글마다 지난다 — 묶음의 자리(주소)는 해시에 넣지 않고 맨 끝에 견준다(주소를 해시하는 값이 나머지를 다 더한 것보다 크다).
        func hash(into hasher: inout Hasher) {
            hasher.combine(key)
            hasher.combine(table)
            hasher.combine(code)
        }
        static func == (a: Key, b: Key) -> Bool { a.key == b.key && a.table == b.table && a.code == b.code && a.place == b.place }
    }
    private struct FolderKey: Hashable { let code: LanguageCode, place: Place }
    private struct Kept {
        var entries: [Key: Entry] = [:]
        var folders: [FolderKey: Bundle] = [:]
        var locales: [LanguageCode: Locale] = [:]
    }
    private static let kept = Guarded(Kept())

    private static func entry(_ resource: LocalizedStringResource, _ code: LanguageCode) -> Entry {
        let place = Place(resource.bundle)
        let key = Key(code: code, table: resource.table ?? defaultTable, key: resource.key, place: place)
        if let hit = kept.withLock({ $0.entries[key] }) { return hit }
        let entry = read(key, resource)
        kept.withLock { $0.entries[key] = entry }
        return entry
    }

    /// 표에 없는 열쇠면 이 글이 돌아온다 — 글 표에 적을 수 없는 글자다.
    private static let absent = "\u{0}"

    private static func read(_ key: Key, _ resource: LocalizedStringResource) -> Entry {
        guard let raw = folder(key.place, resource.bundle, key.code)?.localizedString(forKey: key.key, value: absent, table: key.table) else { return .missing }
        // 번역하지 않은 글은 세 꼴로 온다 — 표에 없음 · 빈 글(비워 둔 칸) · 열쇠(값이 드는 글에 컴파일러가 채운 것).
        // 값이 들지 않는 글에는 열쇠를 채우지 않으므로, 열쇠와 같은 글(「Tree」 = Tree)은 번역이다.
        if raw == absent || raw.isEmpty { return .missing }
        let takesValues = resource.defaultValue != String.LocalizationValue(key.key)
        if takesValues, raw == key.key { return .missing }
        // 값이 들지 않는 글의 「%」 는 글자다 — 시스템도 끼우지 않고 그대로 보인다.
        return takesValues && raw.contains("%") ? .template : .plain(Found(text: settled(raw, key.code), isKey: raw == key.key))
    }

    // MARK: 풀기

    private static func fill(_ resource: LocalizedStringResource, _ code: LanguageCode) -> String {
        var resource = resource
        resource.locale = locale(code)
        return settled(String(localized: resource), code)
    }

    private static func settled(_ text: String, _ code: LanguageCode) -> String {
        code == .korean ? KoreanParticle.settled(text) : text
    }

    private static func locale(_ code: LanguageCode) -> Locale {
        if let hit = kept.withLock({ $0.locales[code] }) { return hit }
        let made = Locale(identifier: code.rawValue)
        kept.withLock { $0.locales[code] = made }
        return made
    }

    // MARK: 묶음

    /// 묶음의 자리 — 글 표 컴파일러가 낳은 이름은 패키지에서 `.atURL`, 앱 타깃에서 `.forClass`, 손으로 적은 이름은 `.main` 으로 온다.
    enum Place: Hashable {
        case main
        case url(URL)
        case owner(ObjectIdentifier)

        init(_ bundle: LocalizedStringResource.BundleDescription) {
            switch bundle {
            case .main: self = .main
            case .atURL(let url): self = .url(url)
            case .forClass(let owner): self = .owner(ObjectIdentifier(owner))
            @unknown default: self = .main
            }
        }
    }

    static func bundle(_ description: LocalizedStringResource.BundleDescription) -> Bundle? {
        switch description {
        case .main: .main
        case .atURL(let url): Bundle(url: url)
        case .forClass(let owner): Bundle(for: owner)
        @unknown default: .main
        }
    }

    private static func folder(_ place: Place, _ description: LocalizedStringResource.BundleDescription, _ code: LanguageCode) -> Bundle? {
        let key = FolderKey(code: code, place: place)
        if let hit = kept.withLock({ $0.folders[key] }) { return hit }
        guard let path = bundle(description)?.path(forResource: code.rawValue, ofType: "lproj"), let made = Bundle(path: path) else { return nil }
        kept.withLock { $0.folders[key] = made }
        return made
    }
}
