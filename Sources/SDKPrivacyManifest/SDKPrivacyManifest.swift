import Foundation

// 모듈 `SDKPrivacyManifest` — 계약 갈래(플랫폼 중립). 모듈 지도는 `Docs/SDK.md` §2.
//   무엇       : 이 SDK 가 쓰는 Apple 의 필수 사유 API(required reason API)를 한 장의 개인정보 매니페스트(`PrivacyInfo.xcprivacy`)로 싣는 자원 모듈이다.
//                코드는 없다 — 번들 접근자 한 줄뿐이다(시험이 번들에 매니페스트가 드는지 잰다).
//   누가 싣나   : `DesignTokens` · `PreviewProtocol` 이 iOS · tvOS 일 때만 이 모듈을 문다(매니페스트의 `condition`) — 그 두 모듈을 문 앱은 따로 적지 않아도
//                자원 번들(`muc-sdk_SDKPrivacyManifest`)이 앱에 실려 Xcode 의 개인정보 보고서가 앱의 매니페스트와 합친다. macOS 는 싣지 않는다(엔진의 묶음 목록이 그대로).
//   무엇을 적나 : 파일 시각(`DesignTokens` 의 토큰 파일 갱신 확인 — `C617.1`) · 부팅 시각(`PreviewProtocol` 의 `PreviewClock` — `35F9.1`).
//                다른 범주는 이 SDK 의 제품 코드에 0이다(시험의 `UserDefaults` 는 시험 타깃뿐 · 앱에 실리지 않는다).
//   시작점     : 없음(공개 이름 0 — 번들 접근자는 package 접근)
//   지키는 것   : 코드를 더해 필수 사유 API 를 쓰면 이 매니페스트도 같은 손으로 고친다 — 시험 `SDKPrivacyManifestTests` 가 소스 ⟂ 매니페스트를 양쪽으로 맞댄다.
package enum SDKPrivacyManifest {
    /// 매니페스트가 든 자원 번들.
    package static let bundle = Bundle.module
    /// 번들 안의 파일 이름(확장자 `xcprivacy` 앞).
    package static let name = "PrivacyInfo"
}
