import Foundation

// 모듈 `Phrases` — 계약 갈래(플랫폼 중립 · iOS · macOS · tvOS). 모듈 지도는 `Docs/SDK.md` §2.
//   무엇       : 화면에 보이는 글을 글 표(`.xcstrings`)에서 지금 언어로 푼다 — 언어 값 · 지금 언어 · 글 풀기 · 한국어 조사 고르기 · 글 꼴 읽기.
//   누가 부르나 : 프로젝트의 앱 · 코어(글 풀기 · 지금 언어) · 엔진의 도구(`PhraseForm` 으로 글 표를 잰다).
//   지키는 것   : 글과 프로젝트의 언어 목록은 들지 않는다(글은 프로젝트의 글 표에만 산다) · 지금 언어에 글이 빠지면 바탕 언어로 떨어진다 ·
//                 조사 표시는 닫힌 목록만 푼다(사람이 적은 글의 중괄호를 건드리지 않는다) · 같은 언어를 다시 골라도 화면에 알리지 않는다.
//   시작점     : `CurrentLanguage` · `PhraseTable` · `PhraseForm` · `KoreanParticle`

/// 글 표의 글 하나를 지금 언어로 — `phrase(.Garden.title)` 처럼 글 표 컴파일러가 낳은 이름을 건넨다.
///
/// 지금 언어에 글이 없으면 바탕 언어의 글이고, 바탕에도 없으면 열쇠를 돌려준다(화면이 비지 않게 · 디버그 빌드에서는 멈춘다).
/// 바탕 언어의 글이 열쇠와 같은 것도 없는 것으로 본다 — 글 표 컴파일러가 바탕 언어의 빠진 글을 열쇠로 채워, 둘을 가를 수 없다.
/// 한국어 글의 조사 표시(「{을|를}」)는 값을 끼운 뒤의 앞 글을 보고 고른다.
public func phrase(_ resource: LocalizedStringResource) -> String {
    let code = CurrentLanguage.code
    if let found = PhraseShelf.find(resource, in: code), !found.isKey || code != CurrentLanguage.base { return found.text }
    let base = CurrentLanguage.base
    if base != code, let found = PhraseShelf.find(resource, in: base), !found.isKey { return found.text }
    assertionFailure("글 표 「\(resource.table ?? PhraseShelf.defaultTable)」의 「\(resource.key)」에 바탕 언어(\(base.rawValue))의 글이 없다")
    return resource.key
}

/// 열쇠를 값에서 얻는 글의 표 — 이름을 소스에 적을 수 없는 글(열쇠가 자료의 id 인 종류 이름 · 물건 이름)을 푼다.
///
/// 열쇠마다 글이 있는지는 컴파일러가 못 본다 — 자료의 id 와 표의 열쇠를 맞대는 시험을 함께 둔다. 글은 열쇠와 같아도 된다(「Tree」 = Tree) · 값은 끼우지 않는다.
public struct PhraseTable: Sendable {
    /// 표의 이름 — `.xcstrings` 파일 이름에서 확장자를 뺀 것.
    public let name: String
    private let place: LocalizedStringResource.BundleDescription

    /// - Parameters:
    ///   - name: 표의 이름.
    ///   - bundle: 표가 실린 묶음 — 패키지는 `.module` · 앱은 `.main`.
    public init(_ name: String, bundle: Bundle) {
        self.name = name
        place = .atURL(bundle.bundleURL)
    }

    /// 그 열쇠의 글 — 지금 언어 → 바탕 언어. 표에 없는 열쇠면 nil 이다(어떻게 보일지는 부르는 쪽이 정한다).
    public func text(_ key: String) -> String? {
        let resource = LocalizedStringResource(String.LocalizationValue(key), table: name, bundle: place)
        let code = CurrentLanguage.code
        if let found = PhraseShelf.find(resource, in: code) { return found.text }
        let base = CurrentLanguage.base
        return base == code ? nil : PhraseShelf.find(resource, in: base)?.text
    }
}
