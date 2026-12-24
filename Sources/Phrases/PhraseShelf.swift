import Foundation

/// 글 표를 읽는 손 — 언어 하나의 표에서 글 하나를 찾는다. 표에 적힌 글은 한 번만 읽어 쥔다.
enum PhraseShelf {
    /// 찾은 글. 표에 적힌 글을 쥔 것이기도 하다 — 같은 열쇠를 값을 들고도 열쇠만으로도 부를 수 있어, 부르는 꼴에 따라 갈리는 것은 쥐지 않고 그때마다 본다.
    struct Found: Sendable {
        let text: String
        /// 표에 적힌 글이 열쇠와 같은가.
        let isKey: Bool
        /// 「%」 가 든 글인가 — 값이 드는 이름이면 시스템이 채우고, 아니면 글자 그대로다.
        fileprivate var hasPercent = false
        /// 표에 적힌 조사 표시의 수 — 여러 말 꼴의 글은 시스템이 갈래를 고른 뒤에야 서므로 nil 이다.
        fileprivate var markers: Int?
        /// 표에 적힌 그대로의 글.
        fileprivate var raw = ""
    }

    /// 표 이름이 없는 글이 사는 표.
    static let defaultTable = "Localizable"
    /// 표에 없는 열쇠면 돌아오는 글 · 아무 묶음에도 없는 표의 이름 — 글 표에 적을 수 없는 글자다.
    private static let absent = "\u{0}"

    /// 그 언어의 글 — 없으면 nil(다른 언어로 떨어지는 것은 부르는 쪽의 몫).
    static func find(_ resource: LocalizedStringResource, in code: LanguageCode) -> Found? {
        guard let written = written(resource, code) else { return nil }
        // 값이 드는 글에 번역이 없으면 글 표 컴파일러가 열쇠를 채워 둔다. 값이 들지 않는 글에는 채우지 않으므로, 열쇠와 같은 글(「Tree」 = Tree)은 번역이다.
        if written.isKey, takesValues(resource) { return nil }
        guard written.hasPercent, resource.defaultValue != String.LocalizationValue(resource.key) else { return written }
        return Found(text: filled(resource, code, written), isKey: false)
    }

    /// 값이 드는 이름인가 — 컴파일러가 낳은 상수는 기본 글이 열쇠이고, 손으로 적은 상수는 기본 글을 따로 들 수 있다.
    private static func takesValues(_ resource: LocalizedStringResource) -> Bool {
        resource.defaultValue != String.LocalizationValue(resource.key)
            && resource.defaultValue != String.LocalizationValue(String(localized: resource.defaultValue, table: absent))
    }

    // MARK: 쥔 글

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
        var texts: [Key: Found] = [:]
        /// 그 언어의 폴더가 없는 묶음은 nil 로 쥔다.
        var folders: [FolderKey: Bundle?] = [:]
        var locales: [LanguageCode: Locale] = [:]
    }
    private static let kept = Guarded(Kept())

    /// 표에 적힌 글 — 표에 없거나 비워 두었으면 nil. 없는 것은 쥐지 않는다(자료에서 온 열쇠는 끝이 없다).
    private static func written(_ resource: LocalizedStringResource, _ code: LanguageCode) -> Found? {
        let place = Place(resource.bundle)
        let key = Key(code: code, table: resource.table ?? defaultTable, key: resource.key, place: place)
        if let hit = kept.withLock({ $0.texts[key] }) { return hit }
        guard let raw = folder(place, resource.bundle, code)?.localizedString(forKey: key.key, value: absent, table: key.table), raw != absent, !raw.isEmpty else { return nil }
        let settled = code.speaks(.korean) ? KoreanParticle.settled(raw) : (text: raw, markers: [])
        let made = Found(text: settled.text, isKey: raw == key.key, hasPercent: raw.contains("%"), markers: raw.contains("#@") ? nil : settled.markers.count, raw: raw)
        kept.withLock { $0.texts[key] = made }
        return made
    }

    // MARK: 값을 끼운 글

    private static func filled(_ resource: LocalizedStringResource, _ code: LanguageCode, _ written: Found) -> String {
        var resource = resource
        resource.locale = locale(code)
        let text = String(localized: resource)
        guard code.speaks(.korean), written.markers != 0 else { return text }
        let settled = KoreanParticle.settled(text)
        guard !settled.markers.isEmpty, settled.markers.count != written.markers else { return settled.text }
        return KoreanParticle.settled(text, leaving: markersInValues(of: resource, written: written.raw)).text
    }

    /// 조사 표시마다 값으로 든 글의 것인가 — 앞에서부터. 표시의 수가 표에 적힌 것과 다르거나 표에서 셀 수 없을 때만 부른다(값의 자리를 아는 길은 시스템이 그 자리를 표시해 주는 글뿐이고, 그 글까지 지으면 세 배 걸린다).
    private static func markersInValues(of resource: LocalizedStringResource, written: String) -> [Bool] {
        // 여러 말 꼴의 갈래는 통째로 그 수의 자리로 온다 — 표에 적힌 글 값(「%1$@」)의 자리만 값이고, 갈래 안에 끼운 글 값은 가를 수 없어 표의 것으로 본다.
        let numbers = Set(written.matches(of: /%([0-9]+)\$@/).compactMap { Int($0.output.1) })
        var options = AttributedString.LocalizationOptions()
        options.applyReplacementIndexAttribute = true
        let text = AttributedString(localized: resource, options: options), plain = String(text.characters)
        let inValue = text.runs.flatMap { run in
            [Bool](repeating: run.replacementIndex.map(numbers.contains) ?? false, count: text.unicodeScalars[run.range].count)
        }
        return KoreanParticle.settled(plain).markers.map { inValue[plain.unicodeScalars.distance(from: plain.startIndex, to: $0)] }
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
        let made = bundle(description)?.path(forResource: code.rawValue, ofType: "lproj").flatMap(Bundle.init(path:))
        kept.withLock { $0.folders[key] = .some(made) }
        return made
    }
}
