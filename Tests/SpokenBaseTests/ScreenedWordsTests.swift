import Foundation
import Testing

// 말을 읽는 모듈 셋의 낱말 파일 — 무는 앱의 번들에 글자 그대로 실린다.

@Suite struct ScreenedWordsTests {
    /// 앱의 공개 검사가 예시 글에서 막는 갈래(의료 · 술과 약 · 계절과 명절 · 곳 · 살아온 차례)의 낱말은 문서의 표가 까닭을 적은 것뿐이다.
    /// 늘면 앱도 허용 목록을 고쳐야 이 SDK 를 받는다 — 꼴로 묶어 적을 수 있으면 묶고(「연[말초]」), 아니면 `Docs/SDK.md` 의 표에 줄을 더한다.
    @Test(arguments: [("SpokenTime", "words.json", true), ("SpokenFacts", "words.json", true), ("SpokenBase", "numbers.json", true), ("SpokenBase", "people.json", false)])
    func onlyWordsTheTableGives(_ module: String, _ file: String, _ hasRows: Bool) throws {
        let screened = ["카페", "병원", "약국", "의사", "간호", "진료", "진단", "증상", "치료", "수술", "입원", "검진", "처방", "복용", "알약",
                        "술", "맥주", "소주", "와인", "막걸리", "위스키", "칵테일", "담배", "흡연", "봄", "여름", "가을", "겨울", "명절", "설날", "추석", "연휴", "연말", "새해", "크리스마스", "방학", "학기",
                        "서울", "DC", "일곱", "군대", "재수"]
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appending(path: "../..").standardizedFileURL
        let words = try String(contentsOf: root.appending(path: "Sources/\(module)/Resources/\(file)"), encoding: .utf8)
        let doc = try String(contentsOf: root.appending(path: "Docs/SDK.md"), encoding: .utf8)
        let table = doc.components(separatedBy: "| 낱말 | 자리 | 까닭 |").dropFirst().first?.components(separatedBy: "\n\n").first ?? ""
        let rows = table.split(separator: "\n").filter { $0.contains("`muc-sdk_\(module)` 의 `\(file)`") }.map { $0.split(separator: "|").first.map(String.init) ?? "" }
        let listed = Set(rows.flatMap { $0.matches(of: /「([^」]+)」/).map { String($0.1) } })
        #expect(!table.isEmpty && listed.isEmpty != hasRows && listed == Set(screened.filter(words.contains)), "\(module)/\(file)")
    }
}
