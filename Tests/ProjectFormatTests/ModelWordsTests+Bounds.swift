import Foundation
@testable import ProjectFormat
import Testing
import TestScratch

// 모델의 말 이름 표 — 값의 상한 · 공개 꼴 · 서가 폴더.

extension ModelWordsTests {
    // MARK: 값의 상한

    /// 이 스레드가 쓴 CPU 시간(초) — 벽시계가 아니라 곁에서 도는 시험에 흔들리지 않는다.
    static func cpu(_ body: () throws -> Void) rethrows -> Double {
        func now() -> Double {
            var t = timespec()
            clock_gettime(CLOCK_THREAD_CPUTIME_ID, &t)
            return Double(t.tv_sec) + Double(t.tv_nsec) / 1e9
        }
        let start = now()
        try body()
        return now() - start
    }

    /// 두 일을 번갈아 재어 저마다 가장 적게 든 값 — 느린 코어에 가면 둘이 함께 느려진다. 두 번 재고 `fine` 이면 멈추며, 아니면 다섯 번까지 다시 잰다.
    static func cheapest(_ first: () throws -> Void, _ second: () throws -> Void, fine: (Double, Double) -> Bool) rethrows -> (first: Double, second: Double) {
        var best = (first: Double.infinity, second: Double.infinity)
        for round in 0..<5 {
            best.first = min(best.first, try cpu(first))
            best.second = min(best.second, try cpu(second))
            if round > 0, fine(best.first, best.second) { break }
        }
        return best
    }

    typealias Table = (name: String, text: String, models: [String])

    /// 1 MiB 안의 나쁜 표 — 글과 부를 모델 — 과 같은 꼴의 넷째 몫.
    static let worst = tables(1), quarter = tables(4)

    static func tables(_ part: Int) -> [Table] {
        func models(_ n: Int, _ kind: (Int) -> String) -> String { (0..<n).map { #""m\#($0)":{"kind":"\#(kind($0))"}"# }.joined(separator: ",") }
        func table(_ kinds: String, _ models: String) -> String { #"{"version":1,"kinds":{\#(kinds)},"models":{\#(models)}}"# }
        let count = 30000 / part, names = (0..<count).map { "m\($0)" }
        let chain = (0..<22000 / part).map { #""\#($0)":{"parent":"\#($0 + 1)","words":{"x":["w\#($0)"]}}"# }.joined(separator: ",")
        let bare = (0..<count).map { #""\#($0)":{"parent":"\#(($0 + 1) % count)"}"# }.joined(separator: ",")
        let marks = (0..<500 / part).map { #""\#($0)a\#(String(repeating: "\u{301}\u{316}", count: 250))""# }.joined(separator: ",")
        let wide = (0..<7000).map { #""w\#($0)""# }.joined(separator: ",")
        let acute = String(repeating: "e\u{301}", count: 20)
        let nfd = table((0..<62).map { #""\#(acute)\#($0)":{"parent":"\#(acute)\#($0 + 1)"}"# }.joined(separator: ","), models(8000 / part) { "\(acute)\($0 % 62)" })
        let spread = (0..<10000 / part).map { #""w\#(String(repeating: " ", count: $0 % 100))\#(String(repeating: "-", count: $0 * part / 100))""# }.joined(separator: ",")
        return [
            ("낱말이 다른 긴 사슬", table(chain, models(count) { "\($0 % (20000 / part))" }), names),
            ("긴 고리 — 모델마다 다른 자리에서", table(bare, models(count) { "\($0)" }), names),
            ("낱말 많은 종류에 모델 많이 — 상한 가까이", table(#""k":{"words":{"x":[\#(wide)]}}"#, models(299 / part) { _ in "k" }), Array(names.prefix(299 / part))),
            ("낱말이 아주 많은 종류 하나", table(#""k":{"words":{"x":[\#((0..<count).map { #""w\#($0)""# }.joined(separator: ","))]}}"#, models(1) { _ in "k" }), ["m0"]),
            ("NFD 이름의 62 겹 사슬에 모델 많이", nfd, names),
            ("닿지 않는 항목이 적은, 접으면 같은 글자", table(#""k":{"words":{"x":[\#(spread)]}}"#, #""m0":{"words":{"x":["w"]}}"#), ["m0"]),
            ("결합 글자가 이어진 낱말 · 키", #"{"version":1,"kinds":{\#(marks.replacingOccurrences(of: ",", with: ":{},")):{}},"models":{"m0":{"words":{"x":[\#(marks)]}}}}"#, names),
        ]
    }

    @Test("나쁜 표도 크기만큼만 든다 — 네 배 큰 표의 읽기 · 묻기 · 목록이 CPU 시간 열 배 안", arguments: worst.indices)
    func costIsBounded(_ i: Int) throws {
        let (name, text, _) = Self.worst[i]
        #expect(text.utf8.count <= ModelWordsFormat.maxBytes && text.utf8.count > ModelWordsFormat.maxBytes / 100, "\(name) \(text.utf8.count)")
        func ask(_ made: Table) throws {
            let table = try ModelWords(data: Data(made.text.utf8))
            _ = table.candidates(for: "w1", language: "x", among: made.models)
            let rows = table.words(language: "x", among: made.models)
            #expect(rows.reduce(0) { $0 + $1.candidates.count } <= ModelWordsFormat.maxReach)
        }
        // 크기를 따라 들면 네 배 남짓, 제곱이면 열여섯 배
        let spent = try Self.cheapest({ try ask(Self.quarter[i]) }, { try ask(Self.worst[i]) }) { $1 < $0 * 10 }
        #expect(spent.second < spent.first * 10, "\(name) — 넷째 몫 \(spent.first) 초 · 제 크기 \(spent.second) 초")
        if ProcessInfo.processInfo.environment["MODEL_WORDS_COST"] == "1" { print("model-words cost", name, spent.first, spent.second) }
    }

    @Test("긴 말 · 긴 이름은 접기 앞에서 거른다 — 결합 글자가 이어진 글이 같은 크기의 보통 글만큼만 든다")
    func longTextIsJudgedBeforeFolding() throws {
        let stacked = "a" + String(repeating: "\u{301}\u{316}", count: 25_000)   // 상한을 크게 넘되, 거르지 않는 읽기도 곧 끝나 빨강이 되는 길이
        let plain = String(repeating: "a", count: stacked.utf8.count)
        func read(_ long: String) throws {   // 읽기도 안에서 잰다
            let table = try ModelWords(data: Data(#"{"version":1,"models":{"m":{"words":{"x":["\#(long)","ab"]}}}}"#.utf8))
            #expect(table.candidates(for: long, language: "x", among: ["m"]).isEmpty)
            #expect(table.candidates(for: "ab", language: "x", among: [long, "m"]).map(\.model) == ["m"])
            #expect(table.words(language: "x", among: [long, "m"]).map(\.text) == ["ab"])
            #expect(table.words(language: long, among: ["m"]).isEmpty && table.candidates(for: "ab", language: long, among: ["m"]).isEmpty)
        }
        let spent = try Self.cheapest({ try read(plain) }, { try read(stacked) }) { $1 < $0 * 4 }
        #expect(spent.second < spent.first * 4, "보통 글 \(spent.first) 초 · 결합 글자 \(spent.second) 초")
        if ProcessInfo.processInfo.environment["MODEL_WORDS_COST"] == "1" { print("model-words cost long", spent.first, spent.second) }
    }

    @Test("앱의 의무(규칙 32) — 실은 표를 낼 언어와 모델로 물어 빈 답이면 빨강")
    func theShippedTableCheck() throws {
        func passes(_ shelf: URL, _ languages: [String], _ models: [String]) throws -> Bool {
            let table = try ModelWords.load(shelf: shelf)
            return languages.allSatisfy { !table.words(language: $0, among: models).isEmpty }
        }
        try TestScratch.withFolder("model-words") { folder in
            let file = folder.appendingPathComponent(ModelWords.fileName)
            #expect(try !passes(folder, ["ko"], ["pot"]))   // 파일이 없다
            for (text, fine) in [(#"{"version":1,"models":{"pot":{"words":{"ko":["분"]}}}}"#, true),   // 종류 없는 표도 선다
                                 (#"{"version":1,"kinds":{"k":{"words":{"ko":["분"]}}},"models":{"pot":{"kind":"k"}}}"#, true),
                                 (#"{"version":1}"#, false), (#"{"version":1,"models":{"pot":{}}}"#, false),
                                 (#"{"version":1,"models":{"other":{"words":{"ko":["분"]}}}}"#, false), (#"{"version":1,"models":{"pot":{"words":{"en":["pot"]}}}}"#, false)] {
                try Data(text.utf8).write(to: file)
                #expect(try passes(folder, ["ko"], ["pot"]) == fine, "\(text)")
            }
            for text in [#"{"version":2}"#, "{"] {
                try Data(text.utf8).write(to: file)
                #expect(throws: ModelWords.Unreadable.self) { try passes(folder, ["ko"], ["pot"]) }
            }
        }
        // 문서의 예문이 이 꼴이다
        #expect(try String(contentsOf: Self.document, encoding: .utf8).contains("#expect(!table.words(language: language, among: shippedModels).isEmpty)"))
    }

    @Test("접기의 지름길 — 그대로인 글자 · 소문자가 저 자신인 글자 · 빈칸이 유니코드와 같다")
    func shortcutsAgreeWithUnicode() {
        var wrong: [UInt32] = []
        for value in UInt32(0)...0xFFFF {
            guard let scalar = Unicode.Scalar(value) else { continue }
            let text = String(scalar)
            if ModelWords.isSettled(text), scalar.properties.canonicalCombiningClass != .notReordered
                || Array(text.precomposedStringWithCompatibilityMapping.unicodeScalars) != [scalar] { wrong.append(value) }
            switch value {
            case 0x00..<0x41, 0x5B..<0x80, 0x0300..<0x0370, 0x0590..<0x10A0, 0x1100..<0x13A0, 0x2E80..<0xA640, 0xAC00..<0xFB00, 0xFB50..<0xFF00:
                if scalar.properties.lowercaseMapping.unicodeScalars.elementsEqual([scalar]) == false { wrong.append(value) }
            default: break
            }
            // 빈칸은 접혀 사라진다 — 사라지는 것은 빈칸과 적힌 하이픈 · 폭 없는 글자뿐
            let gone = [0x2D, 0xAD, 0x2060, 0xFEFF].contains(value) || (0x2010...0x2015).contains(value) || (0x200B...0x200D).contains(value)
            if text.precomposedStringWithCompatibilityMapping.unicodeScalars.elementsEqual([scalar]), ModelWords.fold(text).isEmpty != (scalar.properties.isWhitespace || gone) { wrong.append(value) }
        }
        #expect(wrong.isEmpty, "\(wrong.prefix(8).map { String($0, radix: 16) })")
        // 그대로인 글자끼리 나란해도 그대로다
        var rng = Seeded(state: 11)
        let settled = (UInt32(0)...0xFFFF).compactMap(Unicode.Scalar.init).filter { ModelWords.isSettled(String($0)) }
        for _ in 0..<3000 {
            var view = String.UnicodeScalarView()
            for _ in 0..<12 { view.append(settled.randomElement(using: &rng)!) }
            let text = String(view)
            #expect(Array(text.precomposedStringWithCompatibilityMapping.utf8) == Array(text.utf8))
        }
    }

    // MARK: 공개 꼴

    @Test("열린 낱말 · 오류의 말 · 빈 표")
    func publicShapes() throws {
        #expect(ModelWords.Match(rawValue: "exact") == .exact && ModelWords.Match(rawValue: "broader") == .broader && ModelWords.Match(rawValue: "near").rawValue == "near")
        #expect(ModelWords().words(language: "ko", among: ["pot"]).isEmpty && ModelWords() == Self.tables["empty"])
        #expect(ModelWords.fileName == "model-words.json")
        let error = #expect(throws: ModelWords.Unreadable.self) { try ModelWords(data: Data(#"{"version":1,"models":{"pot":{"words":{"ko":["분",3]}}}}"#.utf8)) }
        #expect(error?.message.contains("models.pot.words.ko[1]") == true && error?.errorDescription == error?.message)
        // 자료의 자리가 0 에서 시작하지 않아도 같다
        #expect(try ModelWords(data: Data("xx{\"version\":1}".utf8).dropFirst(2)) == ModelWords())
    }

    // MARK: 서가 폴더

    @Test("서가 폴더 — 없는 폴더 · 없는 파일은 빈 표 · 있는 파일은 읽는다(링크 끝도)")
    func loadsFromAShelf() throws {
        try TestScratch.withFolder("model-words") { folder in
            #expect(try ModelWords.load(shelf: folder.appendingPathComponent("none")) == ModelWords())
            #expect(try ModelWords.load(shelf: folder) == ModelWords())
            let bytes = try JSONEncoder().encode(#require(Self.vectors.tables["main"]))
            try bytes.write(to: folder.appendingPathComponent("real.json"))
            let file = folder.appendingPathComponent(ModelWords.fileName)
            try FileManager.default.createSymbolicLink(at: file, withDestinationURL: folder.appendingPathComponent("real.json"))
            #expect(try ModelWords.load(shelf: folder) == Self.tables["main"])
            let link = folder.appendingPathComponent("linked-shelf")
            try FileManager.default.createSymbolicLink(at: link, withDestinationURL: folder)
            #expect(try ModelWords.load(shelf: link) == Self.tables["main"])
            // 하위 폴더는 보지 않는다
            let outer = folder.appendingPathComponent("outer")
            try FileManager.default.createDirectory(at: outer.appendingPathComponent("inner"), withIntermediateDirectories: true)
            try bytes.write(to: outer.appendingPathComponent("inner").appendingPathComponent(ModelWords.fileName))
            #expect(try ModelWords.load(shelf: outer) == ModelWords())
        }
    }

    @Test("서가 폴더 — 이름은 글자 그대로 · 있는데 못 읽으면 던진다")
    func loadRefuses() throws {
        func code(_ shelf: URL) -> String {
            do { _ = try ModelWords.load(shelf: shelf); return "reads" } catch let error as ModelWords.Unreadable { return error.code } catch { return "\(error)" }
        }
        try TestScratch.withFolder("model-words") { folder in
            func shelf(_ name: String) throws -> URL {
                let url = folder.appendingPathComponent(name)
                try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
                return url
            }
            // 대소문자만 다른 이름은 다른 파일이다 — 볼륨이 가르지 않아도
            let other = try shelf("case")
            try Data("broken".utf8).write(to: other.appendingPathComponent("Model-Words.json"))
            #expect(try ModelWords.load(shelf: other) == ModelWords())
            let broken = try shelf("broken")
            try Data("{".utf8).write(to: broken.appendingPathComponent(ModelWords.fileName))
            #expect(code(broken) == "file.unreadable")
            let newer = try shelf("newer")
            try Data(#"{"version":2}"#.utf8).write(to: newer.appendingPathComponent(ModelWords.fileName))
            #expect(code(newer) == "version.tooNew")
            let directory = try shelf("directory")
            _ = try shelf("directory/\(ModelWords.fileName)")
            #expect(code(directory) == "file.unreadable")
            let dangling = try shelf("dangling")
            try FileManager.default.createSymbolicLink(at: dangling.appendingPathComponent(ModelWords.fileName), withDestinationURL: folder.appendingPathComponent("nowhere"))
            #expect(code(dangling) == "file.unreadable")
            for (bytes, want) in [(ModelWordsFormat.maxBytes, "reads"), (ModelWordsFormat.maxBytes + 1, "file.tooLarge"), (ModelWordsFormat.maxBytes * 3, "file.tooLarge")] {
                let big = try shelf("big-\(bytes)")
                try Data((#"{"version":1}"# + String(repeating: " ", count: bytes - 13)).utf8).write(to: big.appendingPathComponent(ModelWords.fileName))
                #expect(code(big) == want)
            }
            // 폴더가 아닌 자리
            let plain = folder.appendingPathComponent("plain")
            try Data().write(to: plain)
            #expect(code(plain) == "file.unreadable")
        }
    }
}
