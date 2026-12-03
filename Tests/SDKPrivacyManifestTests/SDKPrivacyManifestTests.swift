import Foundation
import SDKPrivacyManifest
import Testing

// 개인정보 매니페스트(`Sources/SDKPrivacyManifest/PrivacyInfo.xcprivacy`) — 세 가지를 맞댄다.
//   ① 번들 — 자원 번들에 매니페스트가 들고 소스의 것과 바이트가 같다(앱에 실리는 것이 곧 이 파일).
//   ② 꼴 — 추적 0 · 수집 0 · 범주마다 Apple 이 승인한 사유 코드만.
//   ③ 소스 ⟂ 매니페스트 — 앱에 실릴 수 있는 계약 모듈의 소스가 쓰는 필수 사유 API 의 범주 = 매니페스트가 적은 범주(양쪽 — 새 쓰임을 안 적어도,
//      쓰임이 걷힌 범주를 남겨도 빨강). 런타임 모듈(macOS 전용 · 앱은 물지 않는다)과 시험 타깃(`TestScratch` 의 설정 도메인)은 앱에 실리지 않아 셈 밖이다.
// 소스는 이 파일에서 세 칸 위가 패키지 뿌리다(`Tests/SDKPrivacyManifestTests/` → 뿌리 — `SDKDocumentTests` 와 같은 자리 규칙).
@Suite("개인정보 매니페스트 — 번들 ⟂ 꼴 ⟂ 소스의 필수 사유 API")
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
            #"\.(modificationDate|creationDate)\b|contentModificationDate|contentAccessDate|attributeModificationDate|creationDateKey|NSFileModificationDate|NSFileCreationDate|fileModificationDate|fileCreationDate|\b[fl]?stat\(|\bfstatat\(|\bf?getattrlist(at|bulk)?\("#,
        "NSPrivacyAccessedAPICategorySystemBootTime": #"systemUptime|mach_absolute_time|clock_gettime_nsec_np|CLOCK_UPTIME_RAW"#,
        "NSPrivacyAccessedAPICategoryDiskSpace": #"volumeAvailableCapacity|volumeTotalCapacity|systemFreeSize|systemSize|NSFileSystemFreeSize|NSFileSystemSize|\bf?statv?fs\(|\bf?statvfs\("#,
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

    /// 주석(줄 · 블록)을 걷은 소스 글. 글자 리터럴 안의 `//`(주소)는 앞이 `:` 이면 주석으로 보지 않는다.
    static func code(_ text: String) -> String {
        let block = try! NSRegularExpression(pattern: #"/\*[\s\S]*?\*/"#)
        let line = try! NSRegularExpression(pattern: #"(?<!:)//.*$"#, options: [.anchorsMatchLines])
        var out = text
        for expression in [block, line] {
            out = expression.stringByReplacingMatches(in: out, range: NSRange(out.startIndex..., in: out), withTemplate: "")
        }
        return out
    }

    /// 앱에 실릴 수 있는 모듈의 소스가 쓰는 범주 → 그 범주를 부르는 파일.
    static func usedCategories() throws -> [String: [String]] {
        var used: [String: [String]] = [:]
        for module in shipped {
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
        }
        return used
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
        let used = try Self.usedCategories()
        let undeclared = Set(used.keys).subtracting(accessed.keys)
        let stale = Set(accessed.keys).subtracting(used.keys)
        #expect(undeclared.isEmpty, "소스가 쓰는데 매니페스트에 없는 범주: \(undeclared.sorted().map { "\($0) ← \(used[$0] ?? [])" }) — PrivacyInfo.xcprivacy 에 사유를 더한다")
        #expect(stale.isEmpty, "매니페스트에 있는데 소스가 안 쓰는 범주: \(stale.sorted()) — 걷은 쓰임의 범주는 같이 걷는다")
    }

    @Test("주석 걷개 — 주석 속 낱말은 쓰임이 아니고 코드 속 낱말은 쓰임이다")
    func theCommentStripper() throws {
        let sample = """
        // systemUptime in a line comment
        /* block mentions stat( and UserDefaults */
        let url = "https://example.com/x"   // trailing note about mach_absolute_time
        let real = ProcessInfo.processInfo.systemUptime
        """
        let text = Self.code(sample)
        #expect(!text.contains("stat("))
        #expect(!text.contains("UserDefaults"))
        #expect(!text.contains("mach_absolute_time"))
        #expect(text.contains("https://example.com/x"), "글자 리터럴 속 주소는 남는다")
        #expect(text.contains("ProcessInfo.processInfo.systemUptime"))
        let regex = try NSRegularExpression(pattern: Self.markers["NSPrivacyAccessedAPICategorySystemBootTime"]!)
        #expect(regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil)
    }
}
