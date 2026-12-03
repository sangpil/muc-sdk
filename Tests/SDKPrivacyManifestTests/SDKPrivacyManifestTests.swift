import Foundation
import SDKPrivacyManifest
import Testing

// 개인정보 매니페스트(`Sources/SDKPrivacyManifest/PrivacyInfo.xcprivacy`) — 네 가지를 맞댄다.
//   ① 번들 — 자원 번들에 매니페스트가 들고 소스의 것과 바이트가 같다(앱에 실리는 것이 곧 이 파일).
//   ② 꼴 — 추적 0 · 수집 0 · 범주마다 Apple 이 승인한 사유 코드만.
//   ③ 소스 ⟂ 매니페스트 — 앱에 실릴 수 있는 계약 모듈의 소스가 쓰는 필수 사유 API 의 범주 합집합 = 매니페스트가 적은 범주(양쪽 — 새 쓰임을 안 적어도,
//      쓰임이 걷힌 범주를 남겨도 빨강). 런타임 모듈(macOS 전용 · 앱은 물지 않는다)과 시험 타깃(`TestScratch` 의 설정 도메인)은 앱에 실리지 않아 셈 밖이다.
//   ④ 모듈 ⟂ 의존 — 필수 사유 API 를 쓰는 모듈은 매니페스트 모듈을 **직접** 문다(그 모듈만 링크한 앱에도 번들이 실린다) · 쓰지 않는 모듈은 묻지 않는다(의존 ⟺ 쓰임).
//      합집합 하나를 싣는 것은 뜻이다 — Apple 의 단위는 패키지(SDK)라 일부 모듈만 문 앱도 같은 한 장을 받는다(쓰지 않는 사유를 더 적어도 해가 없고 빠진 사유만 막힌다).
// 소스는 이 파일에서 세 칸 위가 패키지 뿌리다(`Tests/SDKPrivacyManifestTests/` → 뿌리 — `SDKDocumentTests` 와 같은 자리 규칙).
@Suite("개인정보 매니페스트 — 번들 ⟂ 꼴 ⟂ 소스의 필수 사유 API ⟂ 의존")
struct SDKPrivacyManifestTests {
    static let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    static let sourceFile = root.appendingPathComponent("Sources/SDKPrivacyManifest/PrivacyInfo.xcprivacy")

    /// 앱에 실릴 수 있는 모듈 — 계약 갈래 전부(`Docs/SDK.md` §1) 중 개인정보 모듈 자신을 뺀 것.
    static let shipped = ["ProjectFormat", "ScreenMarks", "DesignTokens", "LaunchTrace", "PreviewProtocol", "SpokenTime"]

    /// Apple 이 범주마다 승인한 사유 코드(「Describing use of required reason API」).
    static let approved: [String: Set<String>] = [
        "NSPrivacyAccessedAPICategoryFileTimestamp": ["DDA9.1", "C617.1", "3B52.1", "0A2A.1"],
        "NSPrivacyAccessedAPICategorySystemBootTime": ["35F9.1", "8FFB.1", "3D61.1"],
        "NSPrivacyAccessedAPICategoryDiskSpace": ["85F4.1", "E174.1", "7D9E.1", "B728.1"],
        "NSPrivacyAccessedAPICategoryActiveKeyboards": ["3EC4.1", "54BD.1"],
        "NSPrivacyAccessedAPICategoryUserDefaults": ["CA92.1", "1C8F.1", "C56D.1", "AC6B.1"],
    ]

    /// 범주마다 그 범주의 API 를 부르는 소스의 글자(주석 밖). 부팅 시각의 `CLOCK_UPTIME_RAW` 는 `mach_absolute_time` 과 같은 시계라 함께 센다.
    static let markers: [String: String] = [
        "NSPrivacyAccessedAPICategoryFileTimestamp":
            #"\.(modificationDate|creationDate)\b|contentModificationDate|contentAccessDate|attributeModificationDate|creationDateKey|NSFileModificationDate|NSFileCreationDate|fileModificationDate|fileCreationDate|\b[fl]?stat\(|\bfstatat\(|\bf?getattrlist(at|bulk)?\(|NSURL(Creation|ContentModification|ContentAccess|AttributeModification)DateKey"#,
        "NSPrivacyAccessedAPICategorySystemBootTime": #"systemUptime|mach_absolute_time|clock_gettime_nsec_np|CLOCK_UPTIME_RAW"#,
        "NSPrivacyAccessedAPICategoryDiskSpace": #"volumeAvailableCapacity|volumeTotalCapacity|NSURLVolume(Available|Total)Capacity\w*Key|systemFreeSize|systemSize|NSFileSystemFreeSize|NSFileSystemSize|\bf?statv?fs\(|\bf?statvfs\(|\bf?getattrlist(at|bulk)?\(|ATTR_VOL_(SPACE|SIZE)\w*"#,
        "NSPrivacyAccessedAPICategoryActiveKeyboards": #"activeInputModes"#,
        "NSPrivacyAccessedAPICategoryUserDefaults": #"\bUserDefaults\b|NSUserDefaults|@AppStorage"#,
    ]

    /// 매니페스트가 적은 범주 → 사유.
    static func declared(_ data: Data) throws -> (plist: [String: Any], accessed: [String: Set<String>]) {
        let plist = try #require(try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any], "매니페스트가 사전이 아니다")
        let list = try #require(plist["NSPrivacyAccessedAPITypes"] as? [[String: Any]], "NSPrivacyAccessedAPITypes 가 없다")
        var accessed: [String: Set<String>] = [:]
        for entry in list {
            let category = try #require(entry["NSPrivacyAccessedAPIType"] as? String, "범주 이름이 없다")
            let reasons = try #require(entry["NSPrivacyAccessedAPITypeReasons"] as? [String], "\(category) 의 사유가 없다")
            #expect(accessed[category] == nil, "\(category) 가 두 번 적혔다")
            accessed[category, default: []].formUnion(reasons)
        }
        return (plist, accessed)
    }

    /// 주석을 걷은 소스 글 — 줄 주석 · 블록 주석(겹쳐도 된다)을 한 번 훑어 걷는다. 글자 리터럴(한 줄 · 여러 줄 · `#` 로 감싼 것) 안의 `//` · `/*` 는
    /// 주석이 아니라 리터럴의 글자이므로 그대로 둔다(리터럴 안의 낱말은 쓰임이다 — 파일 속성 열쇠를 글자로 만드는 손도 그 API 다). 끼움(`\( … )`) 안은 다시 코드라
    /// 그 안의 글자 · 주석도 같은 손으로 읽는다.
    static func code(_ text: String) -> String {
        let s = Array(text.unicodeScalars)
        var i = 0
        func has(_ token: String, at k: Int) -> Bool {
            var n = 0
            for t in token.unicodeScalars {
                if k + n >= s.count || s[k + n] != t { return false }
                n += 1
            }
            return true
        }
        /// 여러 줄 글자를 여는 `"""` — 같은 줄에는 빈칸 · 탭만 올 수 있다(`#"""foo"#` 는 한 줄 글자다).
        func opensMultiline(at k: Int) -> Bool {
            guard has("\"\"\"", at: k) else { return false }
            var n = k + 3
            while n < s.count, s[n] == " " || s[n] == "\t" { n += 1 }
            return n < s.count && (s[n] == "\n" || s[n] == "\r")
        }
        /// `i` 부터 코드를 훑는다 — 끼움 안이면 그것을 닫는 `)` 에서 멈춘다(부른 쪽이 마저 먹는다). 글자 · 주석이 Swift 가 읽는 대로 겹친다.
        func scan(interpolation: Bool) -> String.UnicodeScalarView {
            var out = String.UnicodeScalarView()
            var depth = 0
            while i < s.count {
                let c = s[i]
                if interpolation {
                    if c == "(" { depth += 1 } else if c == ")" { if depth == 0 { return out }; depth -= 1 }
                }
                guard c == "/" || c == "\"" || c == "#" else { out.append(c); i += 1; continue }
                if c != "/" {   // 글자 리터럴 — `#`* 뒤의 `"` 또는 `"""`
                    var hashes = 0, j = i
                    while j < s.count, s[j] == "#" { hashes += 1; j += 1 }
                    if j < s.count, s[j] == "\"" {
                        let multi = opensMultiline(at: j)
                        let marks = String(repeating: "#", count: hashes)
                        let quote = (multi ? "\"\"\"" : "\"") + marks
                        let closer = quote.unicodeScalars.count
                        let opener = j + (multi ? 3 : 1)
                        out.append(contentsOf: s[i..<opener])
                        var k = opener
                        literal: while k < s.count {
                            if s[k] == "\\", has(marks, at: k + 1), k + 1 + hashes < s.count {   // 빗금 — `#` 로 감싼 글자에서는 빗금 뒤에 `#` 이 같은 수만큼 와야 이스케이프다
                                if s[k + 1 + hashes] == "(" {   // 끼움 `\(` … `)` 안은 다시 코드다
                                    out.append(contentsOf: s[k..<(k + 2 + hashes)])
                                    i = k + 2 + hashes
                                    out.append(contentsOf: scan(interpolation: true))
                                    if i < s.count { out.append(s[i]); i += 1 }
                                    k = i
                                } else {
                                    out.append(contentsOf: s[k..<(k + 2 + hashes)]); k += 2 + hashes
                                }
                                continue
                            }
                            if s[k] == "\"", has(quote, at: k) {
                                out.append(contentsOf: s[k..<(k + closer)]); k += closer; break literal
                            }
                            if !multi, s[k] == "\n" { break literal }   // 한 줄 글자는 줄에서 끝난다(닫히지 않은 따옴표가 뒤를 삼키지 않게)
                            out.append(s[k]); k += 1
                        }
                        i = k; continue
                    }
                    if hashes > 0 { out.append(contentsOf: s[i..<j]); i = j; continue }
                }
                if has("//", at: i) {   // 줄 주석 — 줄끝까지(줄바꿈은 남긴다)
                    while i < s.count, s[i] != "\n" { i += 1 }
                    continue
                }
                if has("/*", at: i) {   // 블록 주석 — 겹쳐도 짝이 맞을 때까지
                    var depth = 1; i += 2
                    while i < s.count, depth > 0 {
                        if has("/*", at: i) { depth += 1; i += 2 } else if has("*/", at: i) { depth -= 1; i += 2 } else { i += 1 }
                    }
                    out.append(" "); continue
                }
                out.append(c); i += 1
            }
            return out
        }
        return String(scan(interpolation: false))
    }

    /// 모듈 하나의 소스가 쓰는 범주 → 그 범주를 부르는 파일.
    static func categories(of module: String) throws -> [String: [String]] {
        var used: [String: [String]] = [:]
        let folder = root.appendingPathComponent("Sources/\(module)")
        let walker = try #require(FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil), "\(module) 의 소스 폴더를 못 읽었다")
        for case let file as URL in walker where file.pathExtension == "swift" {
            let text = code(try String(contentsOf: file, encoding: .utf8))
            for (category, pattern) in markers {
                let regex = try NSRegularExpression(pattern: pattern)
                if regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil {
                    used[category, default: []].append("\(module)/\(file.lastPathComponent)")
                }
            }
        }
        return used
    }

    /// `Package.swift` 에서 타깃 하나의 선언(`.target(name: "<이름>" … )` — 괄호가 닫힐 때까지). 주석은 걷고 읽는다.
    static func declaration(of target: String) throws -> String {
        let manifest = code(try String(contentsOf: root.appendingPathComponent("Package.swift"), encoding: .utf8))
        let head = try #require(manifest.range(of: ".target(name: \"\(target)\""), "Package.swift 에 타깃 \(target) 이 없다")
        var depth = 0
        var end = head.lowerBound
        var index = manifest.index(head.lowerBound, offsetBy: ".target".count)
        while index < manifest.endIndex {
            let character = manifest[index]
            if character == "(" { depth += 1 } else if character == ")" { depth -= 1; if depth == 0 { end = manifest.index(after: index); break } }
            index = manifest.index(after: index)
        }
        return String(manifest[head.lowerBound..<end])
    }

    @Test("자원 번들에 매니페스트가 들고 소스의 것과 바이트가 같다")
    func theBundleCarriesTheManifest() throws {
        let url = try #require(SDKPrivacyManifest.bundle.url(forResource: SDKPrivacyManifest.name, withExtension: "xcprivacy"),
                               "자원 번들에 PrivacyInfo.xcprivacy 가 없다 — Package.swift 의 resources")
        #expect(try Data(contentsOf: url) == Data(contentsOf: Self.sourceFile), "번들의 매니페스트가 소스와 다르다(복사 그대로여야 한다)")
    }

    @Test("꼴 — 추적 0 · 수집 0 · 승인된 사유 코드만")
    func theShape() throws {
        let (plist, accessed) = try Self.declared(Data(contentsOf: Self.sourceFile))
        #expect(plist["NSPrivacyTracking"] as? Bool == false, "추적은 0 이다")
        #expect((plist["NSPrivacyTrackingDomains"] as? [Any])?.isEmpty == true, "추적 도메인은 0 이다")
        #expect((plist["NSPrivacyCollectedDataTypes"] as? [Any])?.isEmpty == true, "SDK 는 수집하는 자료 형이 0 이다")
        for (category, reasons) in accessed {
            let allowed = try #require(Self.approved[category], "\(category) 는 Apple 의 필수 사유 범주가 아니다")
            #expect(!reasons.isEmpty, "\(category) 의 사유가 비었다")
            #expect(reasons.isSubset(of: allowed), "\(category) 의 사유 \(reasons.subtracting(allowed).sorted()) 는 승인된 코드가 아니다")
        }
    }

    @Test("소스의 필수 사유 API 범주 = 매니페스트가 적은 범주(양쪽)")
    func sourceAndManifestAgree() throws {
        let (_, accessed) = try Self.declared(Data(contentsOf: Self.sourceFile))
        var used: [String: [String]] = [:]
        for module in Self.shipped { for (category, files) in try Self.categories(of: module) { used[category, default: []] += files } }
        let undeclared = Set(used.keys).subtracting(accessed.keys)
        let stale = Set(accessed.keys).subtracting(used.keys)
        #expect(undeclared.isEmpty, "소스가 쓰는데 매니페스트에 없는 범주: \(undeclared.sorted().map { "\($0) ← \(used[$0] ?? [])" }) — PrivacyInfo.xcprivacy 에 사유를 더한다")
        #expect(stale.isEmpty, "매니페스트에 있는데 소스가 안 쓰는 범주: \(stale.sorted()) — 걷은 쓰임의 범주는 같이 걷는다")
    }

    @Test("필수 사유 API 를 쓰는 모듈 = 매니페스트 모듈을 직접 무는 모듈(의존 ⟺ 쓰임)")
    func usersCarryTheManifest() throws {
        for module in Self.shipped {
            let uses = try !Self.categories(of: module).isEmpty
            let carries = try Self.declaration(of: module).range(of: #"\bprivacyManifest\b"#, options: .regularExpression) != nil
            #expect(uses == carries, "\(module) — 필수 사유 API 를 \(uses ? "쓰는데" : "쓰지 않는데") Package.swift 의 의존에 privacyManifest 가 \(carries ? "있다" : "없다")(그 모듈만 링크한 앱의 번들에 매니페스트가 \(uses ? "안 실린다" : "괜히 실린다"))")
        }
    }

    @Test("주석 걷개 — 주석 속 낱말은 쓰임이 아니고 코드 · 리터럴 속 낱말은 쓰임이다")
    func theCommentStripper() throws {
        let boot = try NSRegularExpression(pattern: Self.markers["NSPrivacyAccessedAPICategorySystemBootTime"]!)
        func finds(_ regex: NSRegularExpression, in text: String) -> Bool { regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil }
        let defaults = try NSRegularExpression(pattern: Self.markers["NSPrivacyAccessedAPICategoryUserDefaults"]!)
        let stamp = try NSRegularExpression(pattern: Self.markers["NSPrivacyAccessedAPICategoryFileTimestamp"]!)

        // 줄 · 블록 주석 속 낱말은 센다 아니다 · 글자 리터럴 속 주소는 남는다
        let plain = Self.code("""
        // systemUptime in a line comment
        /* a block mentions stat( and UserDefaults */
        let url = "https://example.com/x"   // trailing note about mach_absolute_time
        let real = ProcessInfo.processInfo.systemUptime
        """)
        #expect(!plain.contains("stat(") && !plain.contains("UserDefaults") && !plain.contains("mach_absolute_time"))
        #expect(plain.contains("https://example.com/x") && finds(boot, in: plain))

        // 줄 주석 속 `/*` 는 뒤의 코드를 삼키지 않는다(닫는 `*/` 가 한참 뒤에 있어도)
        let swallowed = Self.code("// glob Sources/*/Resources\nlet real = ProcessInfo.processInfo.systemUptime\n/// note */\n")
        #expect(finds(boot, in: swallowed), "줄 주석 속 /* 가 뒤의 코드를 지웠다")

        // 겹친 블록 주석 — 안쪽 `*/` 뒤도 아직 주석이다
        let nested = Self.code("/* outer /* inner */ UserDefaults still comment */ let x = 1")
        #expect(!finds(defaults, in: nested) && nested.contains("let x = 1"), "겹친 블록 주석을 못 풀었다")

        // 글자 리터럴 속 `//` · `/*` 는 주석이 아니다 — 그 뒤의 쓰임이 남는다(앞에 `:` 가 없어도)
        let slashes = Self.code(#"let s = "a//b"; let t = UserDefaults.standard"#)
        #expect(finds(defaults, in: slashes), "리터럴 속 // 가 줄을 지웠다")
        let opener = Self.code(#"let s = "/*"; let u = stat(path, &info)"#)
        #expect(finds(stamp, in: opener), "리터럴 속 /* 가 뒤를 삼켰다")

        // `#` 로 감싼 글자 · 여러 줄 글자
        let raw = Self.code(##"let r = #"a//b "quoted" /* c"#; let t = UserDefaults.standard"##)
        #expect(finds(defaults, in: raw), "#\"…\"# 글자를 못 풀었다")
        let multi = Self.code("let m = \"\"\"\nline // not a comment\n/* nor this\n\"\"\"\nlet t = UserDefaults.standard\n")
        #expect(finds(defaults, in: multi), "여러 줄 글자를 못 풀었다")

        // 끼움 안은 다시 코드다 — 그 안의 따옴표 낀 `/*` 가 파일 끝까지 먹는 주석을 열면 안 된다
        #expect(finds(defaults, in: Self.code(#"let a = "x \(y ?? "/*") z"; let t = UserDefaults.standard"#)), "끼움 안의 글자가 상태를 뒤집었다")
        #expect(finds(defaults, in: Self.code(##"let a = "x \(y ?? "\"") z"; let t = UserDefaults.standard"##)), "끼움 안의 이스케이프한 따옴표가 상태를 뒤집었다")

        // `#"""foo"#` 는 한 줄 글자다(따옴표 셋 뒤에 줄바꿈이 없다) — 아래 줄을 삼키면 안 된다
        #expect(finds(defaults, in: Self.code("let a = #\"\"\"foo\"#\nlet t = UserDefaults.standard\n")), "따옴표 셋으로 열린 한 줄 raw 글자를 여러 줄로 읽었다")
    }
}
