import Foundation
import TestScratch
import Testing

#if os(macOS)
/// 앱 타깃의 글 — 글 표 컴파일러가 앱 타깃에 낳는 이름은 그 타깃의 클래스(`.forClass`)로, 손으로 적은 이름은 앱 본체(`.main`)로 묶음을 가리킨다.
/// 시험 묶음에는 그 두 꼴이 없어, 이 모듈의 소스와 글 표 표본으로 작은 앱을 그 자리에서 지어 돌린다.
struct AppTargetTests {
    private static let here = URL(fileURLWithPath: #filePath).resolvingSymlinksInPath().deletingLastPathComponent()
    private static let module = here.deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Sources/Phrases")

    /// 글을 한 줄에 하나씩 적는 앱 — 앞의 셋은 낳은 이름, 뒤의 셋은 앱 본체를 가리키는 이름이다.
    /// 이어지는 셋은 묶음의 자리 세 꼴이다 — 시스템이 적은 꼴 그대로 돌려줄 때도(이 Mac 의 시스템은 셋을 모두 주소로 돌려준다) 같은 묶음으로 풀린다. 끝은 서로 다른 자리의 수다.
    private static let program = """
    import Foundation

    for code in [LanguageCode.korean, .english] {
        CurrentLanguage.$override.withValue(code) {
            print(phrase(.Garden.title))
            print(phrase(.Garden.moved(name: "연꽃", place: "부산")))
            print(phrase(.Garden.onlyBaseWithName(name: "책")))
            print(phrase(LocalizedStringResource("title", table: "Garden", bundle: .main)))
            print(phrase(LocalizedStringResource("moved", defaultValue: "\\("연꽃")\\("부산")", table: "Garden", bundle: .main)))
            print(PhraseTable("Garden", bundle: .main).text("fullPercent") ?? "없음")
        }
    }
    final class Shed {}
    for place in [LocalizedStringResource.BundleDescription.main, .forClass(CurrentLanguage.self), .atURL(Bundle.main.bundleURL)] {
        print(PhraseShelf.bundle(place)?.bundleURL == Bundle.main.bundleURL)
    }
    let places: [LocalizedStringResource.BundleDescription] = [.main, .forClass(CurrentLanguage.self), .forClass(Shed.self), .atURL(Bundle.main.bundleURL), .atURL(Bundle.main.bundleURL.appendingPathComponent("Shed"))]
    print(Set((places + places).map(PhraseShelf.Place.init)).count)
    """

    @Test func namesOfTheTargetAndTheAppItself() async throws {
        let root = try TestScratch.folder("phrases-app")
        defer { TestScratch.remove(root) }
        let table = Self.here.appendingPathComponent("Resources/Garden.xcstrings").path
        let app = root.appendingPathComponent("Garden.app/Contents"), names = root.appendingPathComponent("names")
        let programFolder = app.appendingPathComponent("MacOS"), resources = app.appendingPathComponent("Resources")
        for folder in [programFolder, resources, names] { try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true) }
        let main = root.appendingPathComponent("main.swift"), built = programFolder.appendingPathComponent("Garden").path
        try Data(Self.program.utf8).write(to: main)

        try await Self.run("/usr/bin/xcrun", ["xcstringstool", "compile", table, "--output-directory", resources.path])
        try await Self.run("/usr/bin/xcrun", ["xcstringstool", "generate-symbols", table, "--language", "swift", "--output-directory", names.path])
        let generated = names.appendingPathComponent("GeneratedStringSymbols_Garden.swift")
        try #require(try String(contentsOf: generated, encoding: .utf8).contains(".forClass("), "앱 타깃의 이름이 묶음을 다른 꼴로 가리킨다 — 이 시험의 전제가 사라졌다")
        let sources = try FileManager.default.contentsOfDirectory(at: Self.module, includingPropertiesForKeys: nil).filter { $0.pathExtension == "swift" }
        try await Self.run("/usr/bin/xcrun", ["swiftc", "-swift-version", "6", "-Onone", "-o", built, main.path, generated.path] + sources.map(\.path).sorted())

        let shown = try await Self.run(built, []).split(separator: "\n").map(String.init)
        #expect(shown == [
            "정원", "연꽃을 부산으로 옮겼어요", "책은 옮기지 않은 글", "정원", "연꽃을 부산으로 옮겼어요", "100% 다 찼어요",
            "Garden", "Moved 연꽃 to 부산", "책은 옮기지 않은 글", "Garden", "Moved 연꽃 to 부산", "100% full",
            "true", "true", "true", "5",
        ])
    }

    /// 도구 하나를 돌려 그 말을 돌려준다 — 끝 코드가 0이 아니면 그 말과 함께 멈춘다.
    @discardableResult
    private static func run(_ tool: String, _ arguments: [String]) async throws -> String {
        let process = Process(), pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: tool)
        process.arguments = arguments
        process.standardOutput = pipe
        process.standardError = pipe
        try process.run()
        var said = Data()
        for try await byte in pipe.fileHandleForReading.bytes { said.append(byte) }
        process.waitUntilExit()
        let text = String(decoding: said, as: UTF8.self)
        try #require(process.terminationStatus == 0, "\(tool) \(arguments.first ?? "") — \(text)")
        return text
    }
}
#endif
