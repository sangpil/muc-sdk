import Foundation
import Testing
@testable import SpokenTime

// 밖의 문장 묶음으로 재기 — 묶음은 이 저장소에 싣지 않는다. 환경 값 `SPOKEN_EN_SETS`(묶음 `*.jsonl` 이 든 폴더)가 없으면 건너뛴다.
//   줄 = {id, zone, now, life?, text, direction?, gold: {from?, to?, …}}. 정답에 없는 날을 내거나 다른 날을 내면 「틀린 날짜」, 날이 정답인데 묻으면 「비움」.

private struct SetRow: Decodable {
    struct Anchor: Decodable { let typeKey: String; let start: String }
    struct Life: Decodable { let birth: String?; let anchors: [Anchor]? }
    struct Gold: Decodable { let from: String?; let to: String?; let precision: String?; let branch: String?; let blur: String?; let ask: String?; let anchorKey: String? }
    let id: String
    let zone: String?
    let now: String
    let life: Life?
    let text: String
    let direction: String?
    let gold: Gold
}

@Suite struct EnglishSetsTests {
    @Test(.enabled(if: ProcessInfo.processInfo.environment["SPOKEN_EN_SETS"] != nil))
    func setsHaveNoWrongDate() throws {
        let env = ProcessInfo.processInfo.environment
        let folder = URL(fileURLWithPath: env["SPOKEN_EN_SETS"]!)
        let iso = ISO8601DateFormatter()
        var rows = 0, right = 0, asked = 0, wrong: [String] = [], blank: [String] = [], other: [String] = []
        for name in try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted() where name.hasSuffix(".jsonl") {
            for line in try String(contentsOf: folder.appendingPathComponent(name), encoding: .utf8).split(separator: "\n") {
                let row = try JSONDecoder().decode(SetRow.self, from: Data(line.utf8))
                rows += 1
                let zone = TimeZone(identifier: row.zone ?? "Asia/Seoul")!
                let noon = { (s: String) -> Date in day(s, in: zone) }
                let context = SpokenReading.Context(birth: row.life?.birth.map(noon),
                                                    anchors: (row.life?.anchors ?? []).map { .init(key: $0.typeKey, start: noon($0.start)) })
                let reading = SpokenReading.read(row.text, language: "en", now: iso.date(from: row.now)!, zone: zone, context: context,
                                                 direction: row.direction == "future" ? .future : .past)
                var from: String?, to: String?, precision: String?, branch: String?, soft: Bool?, why: String?, key: String?
                switch reading {
                case .span(let s): (from, to, precision, branch, soft) = (text(s.from, in: zone), text(s.to, in: zone), s.precision.rawValue, s.rule, s.soft)
                case .ask(let a): (why, key, branch) = (a.reason.rawValue, a.anchorKey, a.rule)
                case .recurring: branch = "recurring"
                }
                let told = "\(row.id) \(row.text) | 정답 \(row.gold.from ?? row.gold.ask ?? row.gold.branch ?? "-")..\(row.gold.to ?? "") \(row.gold.branch ?? "") | 낸 값 \(from ?? why ?? "recurring")..\(to ?? "") \(branch ?? "")"
                if from != nil {
                    if from == row.gold.from, to == row.gold.to {
                        right += 1
                        if precision != row.gold.precision || branch != row.gold.branch || (row.gold.blur == "soft") != soft { other.append(told + " [\(precision ?? "-")/\(soft == true ? "soft" : "none") 정답 \(row.gold.precision ?? "-")/\(row.gold.blur ?? "-")]") }
                    } else { wrong.append(told) }
                } else if row.gold.from != nil {
                    blank.append(told)
                } else {
                    let same = row.gold.ask.map { $0 == why && (row.gold.anchorKey == key || row.gold.ask == "conflict") } ?? (branch == row.gold.branch)
                    if same { asked += 1 } else { other.append(told) }
                }
            }
        }
        print("맞은 날짜 \(right) · 맞게 물음 \(asked) · 틀린 날짜 \(wrong.count) · 비움 \(blank.count) · 날은 맞고 다른 칸 \(other.count)")
        print("== 틀린 날짜\n" + wrong.joined(separator: "\n"))
        print("== 비움\n" + blank.joined(separator: "\n"))
        print("== 다른 칸\n" + other.joined(separator: "\n"))
        #expect(rows > 0, "읽은 줄 0 — \(folder.path)")
        #expect(wrong.isEmpty, "틀린 날짜 \(wrong.count)")
    }
}
