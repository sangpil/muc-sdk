import Foundation
import Observation

/// 지금 언어 — 화면이 `phrase(_:)` 나 `code` 를 읽으면 그 화면의 의존으로 잡혀, 언어가 바뀔 때 그 화면만 다시 그려진다(앱을 다시 켜지 않는다).
///
/// `use(_:of:device:)` 를 부르기 전의 값은 한국어다 — 언어를 고르지 않는 시험은 기기의 언어와 상관없이 같은 글을 읽는다.
public final class CurrentLanguage: Observable, Sendable {
    public static let shared = CurrentLanguage()

    /// 이 일 안에서만 다른 언어 — 시험 · 미리보기 · 화면과 다른 언어로 짓는 인쇄가 쓴다(`CurrentLanguage.$override.withValue(.english) { … }`).
    /// 나란한 다른 일에는 닿지 않는다.
    @TaskLocal public static var override: LanguageCode?

    private struct State {
        var code = LanguageCode.korean
        var base = LanguageCode.korean
    }

    private let registrar = ObservationRegistrar()
    private let state = Guarded(State())

    /// 앱과 프로젝트는 `shared` 하나만 쓴다 — 바탕 언어를 바꾸는 시험만 제 것을 짓는다.
    init() {}

    /// 지금 언어 — `override` 가 있으면 그것이다. 글이 아니라 언어로 갈리는 것(날짜 꼴 · 수 꼴)을 짓는 코드가 읽는다.
    public static var code: LanguageCode { shared.code }
    /// 바탕 언어 — 지금 언어에 글이 빠지면 이 언어의 글로 떨어진다.
    public static var base: LanguageCode { shared.base }

    /// 지금 언어 — `CurrentLanguage.code` 와 같다.
    public var code: LanguageCode {
        if let override = Self.override { return override }
        registrar.access(self, keyPath: \.code)
        return state.withLock { $0.code }
    }

    /// 바탕 언어 — `CurrentLanguage.base` 와 같다.
    public var base: LanguageCode {
        registrar.access(self, keyPath: \.base)
        return state.withLock { $0.base }
    }

    /// 고른 언어를 지금 언어로 — 여는 때(앱의 `init`)와 사람이 고친 때 부른다. 언어가 그대로면 화면에 알리지 않는다.
    /// - Parameters:
    ///   - choice: 사람이 고른 것.
    ///   - languages: 프로젝트가 다루는 언어 — 준비 중인 언어를 보려면 `opening(_:)` 으로 연 사본을 건넨다.
    ///   - device: 기기가 바라는 언어의 차례(`Locale.preferredLanguages`).
    public func use(_ choice: LanguageChoice, of languages: ProjectLanguages, device: [String]) {
        let next = State(code: Self.resolve(choice, of: languages, device: device), base: languages.base)
        // 둘을 한 번에 바꾼 뒤에 알린다 — 함께 부른 다른 선택과 섞이지 않고, 알림을 듣고 곧바로 다시 읽는 화면이 새 값을 얻는다.
        let before = state.withLock { state in
            defer { state = next }
            return state
        }
        if before.base != next.base { registrar.withMutation(of: self, keyPath: \.base) {} }
        if before.code != next.code { registrar.withMutation(of: self, keyPath: \.code) {} }
    }

    /// 고른 것 · 싣는 언어 · 기기의 언어에서 쓸 언어 하나 — 못 박은 언어를 싣지 않으면 기기의 언어를 따른다.
    /// 기기의 언어 가운데 싣는 것이 하나도 없으면 영어(`en-US` 처럼 지역이 붙은 것도 · 싣지 않으면 바탕 언어)다.
    public static func resolve(_ choice: LanguageChoice, of languages: ProjectLanguages, device: [String]) -> LanguageCode {
        if case .fixed(let code) = choice, languages.shipping.contains(code) { return code }
        let picked = Bundle.preferredLocalizations(from: [unmatched] + languages.shipping.map(\.rawValue), forPreferences: device).first
        if let picked, picked != unmatched { return LanguageCode(rawValue: picked) }
        return languages.shipping.contains(.english) ? .english : languages.shipping.first { $0.speaks(.english) } ?? languages.base
    }

    /// 어느 언어도 아닌 표지(언어 없이 개인용 갈래만) — 시스템은 맞는 언어가 없으면 목록의 첫 것을 주므로, 맨 앞에 두면 「맞는 것이 없음」이 드러난다.
    private static let unmatched = "x-none"
}

/// 잠금 하나로 지키는 값 — 화면과 뒤 일이 함께 읽고 쓴다.
final class Guarded<Value>: @unchecked Sendable {
    private let lock = NSLock()
    private var value: Value

    init(_ value: Value) { self.value = value }

    /// `body` 안에서 이 값을 다시 부르지 않는다(다시 들어올 수 없는 잠금이다).
    func withLock<Result>(_ body: (inout Value) throws -> Result) rethrows -> Result {
        lock.lock()
        defer { lock.unlock() }
        return try body(&value)
    }
}
