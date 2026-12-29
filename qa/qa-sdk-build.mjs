// qa-sdk-build.mjs — SDK(이 패키지 · 공개 저장소 `muc-sdk`)의 빌드 · 시험 · 경계 · 공개 적합 · 판 꼬리표 게이트. 이 저장소 안의 것만 읽는다(다른 저장소의 자리 0).
//
//   ① **혼자 선다** — `swift build` · `swift test` · 시험 대상(`Tests/*`)마다 0건이 아니다(0건 통과는 통과가 아니다 · Swift Testing 요약은 대상마다 한 줄).
//      + 표식 켠 빌드 — `swift test --traits ActiveMarks`(표식 시험만 · 빌드 자리 `.build/active-marks`) · 켠 빌드에만 있는 시험이 돌았다.
//   ①″ **기기 플랫폼마다 선다** — 매니페스트 `platforms` 가 적은 macOS 밖 플랫폼(지금 iOS · tvOS — `dump-package` 에서 읽는다 · 표를 따로 두지 않는다)마다
//      패키지의 제품 전부(`muc-sdk-Package` 스킴)를 기기 일반 목적지로 짓는다(`xcodebuild -destination generic/platform=<플랫폼>` · 빌드 자리 `.build/<플랫폼>`) —
//      `swift build` 는 이 Mac 만 지어 그 플랫폼에 없는 API 가 계약에 새도 못 본다. 런타임 소스는 `#if os(macOS)` 라 빈 모듈로 선다.
//      이 게이트가 모르는 플랫폼 낱말이 매니페스트에 서면 빨강(`DEVICE` 에 한 줄) · 그 플랫폼이 이 Xcode 에 설치되지 않았으면 빌드 실패와 가른 문구로 빨강(`xcodebuild -showsdks`).
//      겨냥 확인은 로그가 아니라 산출물 자리(`Debug-<기기 SDK>`)로 잰다(증분 빌드는 컴파일 줄을 찍지 않는다).
//   ② **잎** — `swift package show-dependencies` 의 의존 0 · 매니페스트 의존 0 · 모든 타깃에 `unsafeFlags` 0(태그 의존으로 받는 패키지라 SwiftPM 이 거부한다).
//   ③ **갈래**(계약 ⟂ 런타임 ⟂ 시험 — 아래 `CONTRACT` · `RUNTIME` · `TEST` · 새 모듈은 한쪽에 적어야 선다 · 정본 `Docs/SDK.md` §1):
//      ⓐ 계약 소스의 `import` = Foundation · CryptoKit · CoreGraphics · SwiftUI · 계약 모듈 · 그 모듈에만 허용한 것(`MODULE_IMPORTS`) · 계약이 런타임 모듈을 물지 않는다
//      ⓑ 런타임 소스 = + 플랫폼 프레임워크(`PLATFORM`) · 런타임 모듈 · 소스는 통째로 `#if os(macOS)`(첫 줄 · 끝 줄)
//      ⓒ 시험 갈래 소스 = Foundation · 시험 아닌 타깃이 시험 갈래를 물지 않는다
//      ⓓ 소스 · 시험이 부르는 이 패키지의 모듈 ⊆ 제 타깃이 매니페스트에서 직접 문 의존(허용 목록에 든 모듈이어도 물지 않은 것을 부르면 짓는 차례에 따라 서기도 안 서기도 한다)
//      ⓔ 소스에 자식 프로세스 · 저장소 자리 가정(`Process(` · `posix_spawn` · 제 자리 위로 오르는 상대 경로 리터럴 `"../…"` · `.git` · `#filePath`) 0
//   ④ **공개 적합(경성 0)** — 텍스트 파일 전부(확장자를 가리지 않는다 — NUL 바이트가 없으면 글 · 데이터 · 픽스처 · 확장자 없는 파일 포함)에
//      홈 · 볼륨 절대경로(사용자 홈 · 리눅스 홈 · 마운트한 볼륨 아래 · 물결표 홈 — OS 표준 자리 `Library` 아래는 뺀다 · `HOME`) 0 · 다른 저장소의 자리(그 파일에서 풀면 이 저장소 뿌리 밖으로 나가는 상대 경로 — `UP`) 0.
//      일반 검사만 든다 — 특정 이름의 목록은 공개 바이트에 실으면 그 목록이 곧 누출이라 이 저장소에 두지 않는다(소비자 쪽 게이트의 몫).
//   ⑤ **판 꼬리표** — `SDKVersion.current`(코드의 한 자리) = HEAD 에 꼬리표가 있으면 그 꼬리표 · README 의 설치 줄(`exact: "<판>"`) = 같은 판 · 라이브러리가 쓰는 범위 줄(`from: "<판>"`)은 이 판을 품는다(같은 주 판의 이 판 이하).
//      `Docs/SDK.md` §5 의 판 칸은 시험(`SDKDocumentTests`)이 잰다.
//   ⑥ **시험이 남긴 자리 0** — 자식에 범위 폴더(`TMPDIR` · `TEST_SCRATCH_ROOT`)를 주고 시험 뒤 범위 안 `test-scratch-*` · 새 `~/Library/Preferences/test-scratch-*.plist` 가 있으면 빨강.
//   ⑦ **공개 표면 깨짐 진단** — `swift package diagnose-api-breaking-changes <기준선>`(이 명령은 `-j` 를 받지 않아 `SWIFT_BUILD_JOBS` 를 넘기지 않는다).
//      기준선 = HEAD 가 지금 판의 꼬리표 그 자체면 그 앞 꼬리표 · 아니면 HEAD 에서 닿는 가장 가까운 꼬리표(지금 판의 꼬리표 포함 — 꼬리표 뒤 개발 커밋은 그 꼬리표와 맞댄다)
//      · 판 꼬리표(숫자 셋)만 본다 — 가지를 간직하는 꼬리표처럼 판이 아닌 것이 더 가까우면 그 앞에서 지운 이름이 가려진다.
//      · 1.x 의 꼬리표 사슬은 1.0.0 에서 시작하므로 1.0.0 표면이 바닥이다 · 고르는 손은 빈 저장소에 꼬리표를 세워 골라 보는 자체 시험이 붙든다.
//      보조 점검 — 소스의 public 선언 목록(멤버 포함 · `<둘레>.<종류> <이름>(<레이블>)`)을 기준선의 것과 맞대 사라진 선언을 센다(도구가 못 보는 `public → package` 강등) ·
//      기준선 매니페스트(`dump-package`)의 제품 · 트레이트 이름을 지금 매니페스트와 맞대 사라진 이름을 센다(도구 · 선언 목록이 못 보는 자리) ·
//      프로토콜 판(`PreviewProtocolVersion.current`)을 기준선의 것과 맞댄다(다르면 와이어 호환이 깨진다 — 엔진은 같은 판의 호스트만 받는다).
//      넷 중 하나라도 있으면 빨강 — 주 판을 올리는 변경이면 `qa/api-major.txt` 에 **지금 판 글자**와 까닭 한 줄이
//      있을 때만 통과(판이 바뀌면 지난 선언은 무효 — 판 글자가 없는 선언 파일은 빨강 · 선언 판은 N.0.0 꼴이고 N 이 기준선 꼬리표의 주 번호보다 커야 한다 — 부 판 글자는 빨강).
//      기본 구현 없는 프로토콜 요구를 더한 것도 이 도구가 깨짐으로 센다. git 밖 · 기준 꼬리표 없음이면 건너뛴다(그 까닭을 적는다). `SDK_API_LIST=1` 이면 깨짐을 줄마다 찍는다.
//   ⑧ **공개 이름 = §2 표** — `Sources/**` 의 맨 위 `public` 타입 이름(struct · enum · class · protocol · typealias · actor) 집합 = `Docs/SDK.md` §2 표 첫 칸의 백틱 이름
//      (점 · 괄호 없는 이름) 집합(차집합 0 양방향) · 「종류를 얼린 이름」 표의 이름마다 선언 종류가 표와 같다(소비자의 범위 import 가 기댄다).
//   ⑨ **판 품은 기본 인자 0** — `public` 함수 · init 의 기본 인자 값에 `.current` · `currentVersion` · `Format.` · `Version` 글자가 없다(판은 이름으로 적는다 —
//      기본 인자는 부르는 쪽 목적 코드에 묻혀 증분 빌드가 판의 변경을 놓친다 · 판 없는 손은 오버로드로).
//   ⑩ **자원 낱말은 자원에만** — 자원(`resources`)을 든 타깃의 Swift 소스에서 주석 밖 코드 전체(글자 리터럴 · 끼움 안 리터럴 · 정규식 리터럴 · 식별자)에
//      ASCII 밖 글자 0 · 유니코드 이스케이프 `\u{` 0(낱말 · 꼴은 그 모듈의 자원 파일이 정본이다 — 소스에 낱말이 서면 실행물에 낱말이 실리고 정본이 둘이 된다 · 주석은 셈 밖).
//      주석을 가르는 손은 자체 시험이 붙든다(주석 · 블록 주석의 글자는 빼고 리터럴 셋 · 끼움 · 이스케이프 · 정규식 리터럴 둘 · 식별자를 잡는가).
//   ⑪ **영어 읽개의 낱말은 자원에만** — `Sources/*/English/` 의 글자 리터럴에 두 글자 이상 이어진 영문자가 있으면 그것은 자원(`words.en.json`)의 열쇠 이름이어야 한다
//      (⑩ 은 ASCII 낱말을 못 잡는다 · 끼움 `\(…)` 안과 `fatalError` 진단은 셈 밖).
//
// macOS + Swift 툴체인 · git(⑤ 꼬리표 — 저장소가 아니면 「꼬리표 없음」) · 빌드 자리는 패키지의 `.build`.
// 사용: node qa/qa-sdk-build.mjs       SWIFT_BUILD_JOBS=6 node qa/qa-sdk-build.mjs
//       node qa/qa-sdk-build.mjs --text  빌드 · 시험 없이 글로 재는 것만(② ~ ⑤ · ⑧ ~ ⑪ · 몇 초)

import { spawnSync } from "node:child_process";
import { existsSync, mkdirSync, readdirSync, readFileSync, statSync, writeFileSync } from "node:fs";
import { dirname, join, relative, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { residueLine, residueScope, residueSelfTest } from "./lib/test-residue.mjs";

// git 이 물려준 저장소 환경(훅 안에서 부르면 선다)을 걷는다 — 남으면 자체 시험이 빈 저장소에 세우는 커밋 · 꼬리표가 부른 저장소에 선다.
// 환경으로 준 설정(`GIT_CONFIG_…`)은 둔다 — `safe.directory` 를 그렇게 준 곳에서 걷으면 이 저장소를 못 읽어 꼬리표 · 깨짐 검사가 말없이 건너뛴다.
for (const name of spawnSync("git", ["rev-parse", "--local-env-vars"], { encoding: "utf8" }).stdout.split("\n")) if (!name.startsWith("GIT_CONFIG")) delete process.env[name];

const QA = dirname(fileURLToPath(import.meta.url));
const ROOT = resolve(QA, "..");
const JOBS = process.env.SWIFT_BUILD_JOBS ? ["-j", process.env.SWIFT_BUILD_JOBS] : [];
const TEXT = process.argv.includes("--text");

// 갈래 — 정본 `Docs/SDK.md` §1
const CONTRACT = ["ProjectFormat", "ScreenMarks", "DesignTokens", "LaunchTrace", "PreviewProtocol", "SpokenTime", "SpokenFacts", "SpokenBase", "Phrases", "SDKPrivacyManifest"];
const RUNTIME = ["CShm", "PreviewWire", "PreviewHostKit"];
const TEST = ["TestScratch"];
const CONTRACT_IMPORTS = new Set(["Foundation", "CryptoKit", "CoreGraphics", "SwiftUI", "Testing", ...CONTRACT]);
// 한 모듈과 그 시험에만 허용한 것 — 까닭과 함께.
const MODULE_IMPORTS = {
  Phrases: ["Observation"], // 지금 언어를 읽은 화면만 언어가 바뀔 때 다시 그린다(`CurrentLanguage` · Swift 툴체인이 싣는 플랫폼 중립 모듈)
};
// PDFKit — 호스트가 청한 장을 벡터 한 쪽으로 다시 그려 글의 문자열을 글꼴의 문자표로 푼다(그린 글줄 읽기 · `PreviewHostKit` 의 `DrawnMarks`)
// Accelerate — 호스트가 그림 한 장마다 자리표시의 색을 센다(`UnrenderablePlaceholder` — 최적화하지 않은 빌드에서도 빨라야 한다)
const PLATFORM = ["Darwin", "AppKit", "Observation", "ImageIO", "UniformTypeIdentifiers", "PDFKit", "Accelerate"];
const RUNTIME_IMPORTS = new Set([...CONTRACT_IMPORTS, ...PLATFORM, ...RUNTIME]);
const TEST_IMPORTS = new Set(["Foundation"]);

// 공개 적합 — 홈 절대경로 · 뿌리 밖으로 오르는 상대 경로(그 파일의 폴더에서 푼다)
const HOME = /(?<![\w.-])\/(?:Users|home|Volumes)\/[^\s/"'`)]|(?<![\w.~-])~\/(?!Library\/)/;
const UP = /(?<![\w.])((?:\.\.\/)+)([^\s"'`)\]>]*)/g;

const fail = (msg) => { console.error(`✗ ${msg}`); console.log(`=== qa-sdk-build FAIL — ${msg.split("\n")[0]} ===`); process.exit(1); };
if (process.platform !== "darwin") fail("macOS 에서만 돈다(런타임 갈래 · SwiftUI)");
if (!existsSync(join(ROOT, "Package.swift"))) fail(`패키지 없음: ${ROOT}/Package.swift`);
const scope = residueScope("qa-sdk-build");
// 검사는 색인(편집기 찾아보기용)을 쓰지 않아 만들지 않는다 — 짓는 명령에만 붙인다.
const indexOff = (args) => {
  const [command, verb, subverb] = args;
  if (command === "xcodebuild" && args.includes("build")) return [...args, "COMPILER_INDEX_STORE_ENABLE=NO"];
  if (command !== "swift") return args;
  if (verb === "build" || verb === "test") return [...args, "--disable-index-store"];
  // `swift package` 는 이 깃발을 부명령 앞에서만 받는다 — 그 가운데 짓는 것은 깨짐 진단이다
  if (subverb === "diagnose-api-breaking-changes") return [command, verb, "--disable-index-store", ...args.slice(2)];
  return args;
};
const run = (args) => {
  const t0 = Date.now();
  const [command, ...rest] = indexOff(args);
  const r = spawnSync(command, rest, { cwd: ROOT, encoding: "utf8", maxBuffer: 64 << 20, env: scope.env });
  return { ok: r.status === 0, out: (r.stdout || "") + (r.stderr || ""), sec: Math.round((Date.now() - t0) / 1000) };
};
const explain = (out) => { for (const l of out.split("\n").filter((l) => /error:|failed/.test(l)).slice(0, 30)) console.error(`  ${l.trim()}`); };
const walk = (d, keep) => !existsSync(d) ? [] : readdirSync(d).flatMap((e) => {
  if (e === ".build" || e === ".swiftpm" || e === "node_modules" || e === ".git") return [];
  const f = join(d, e);
  return statSync(f).isDirectory() ? walk(f, keep) : keep(e) ? [f] : [];
});
const rel = (f) => relative(ROOT, f);
const failures = [];
console.log(`qa-sdk-build — ${ROOT}`);

const manifest = run(["swift", "package", "dump-package"]);
if (!manifest.ok) { explain(manifest.out); fail("매니페스트를 읽지 못했다(swift package dump-package)"); }
const dump = JSON.parse(manifest.out.replace(/^[^{]*/, ""));
const testTargets = dump.targets.filter((x) => x.type === "test").map((x) => x.name);

// 지어 서고 시험이 돌고 기기 플랫폼마다 선다(① ①′ ①″) — `--text` 는 건너뛴다.
function standsAlone() {
  // ① 혼자 선다 · 시험 대상마다
  const b = run(["swift", "build", ...JOBS]);
  if (!b.ok) { explain(b.out); fail(`swift build 실패 (${b.sec}s)`); }
  const t = run(["swift", "test", ...JOBS]);
  const runs = [...t.out.matchAll(/Test run with (\d+) tests? in \d+ suites? (passed|failed)/g)];
  const xct = [...t.out.matchAll(/Executed (\d+) tests?, with (?:\d+ tests? skipped and )?(\d+) failures?/g)];
  if (!t.ok || runs.some((m) => m[2] !== "passed") || xct.some((m) => Number(m[2]) > 0)) { explain(t.out); fail(`swift test 실패 (${t.sec}s)`); }
  const nonEmpty = runs.filter((m) => Number(m[1]) > 0).length;
  const total = runs.reduce((n, m) => n + Number(m[1]), 0);
  if (nonEmpty < testTargets.length) { explain(t.out); fail(`시험 대상 ${testTargets.length} 중 ${nonEmpty} 만 돌았다 — 대상마다 0건이면 빨강(${testTargets.join(" · ")})`); }
  // ①′ 표식 켠 빌드 — 트레이트 `ActiveMarks` 를 켜야 서는 표식 시험(표식은 레이아웃을 바꾸지 않는다 · 경계를 올린다)이 여기서만 돈다.
  //     빌드 자리를 따로 둔다(`.build/active-marks`) — 트레이트가 다른 두 그래프가 한 자리를 번갈아 덮어 증분을 잃지 않게.
  //     켜진 것의 증거 = 켠 빌드에만 있는 시험 `markRaisesBoundsWhenOn` 이 돌았다(트레이트 배선이 끊겨 끈 빌드로 돌면 빨강).
  const a = run(["swift", "test", ...JOBS, "--traits", "ActiveMarks", "--scratch-path", join(ROOT, ".build", "active-marks"), "--filter", "ScreenMarksTests"]);
  const aRuns = [...a.out.matchAll(/Test run with (\d+) tests? in \d+ suites? (passed|failed)/g)];
  if (!a.ok || !aRuns.length || aRuns.some((m) => m[2] !== "passed")) { explain(a.out); fail(`swift test --traits ActiveMarks 실패 (${a.sec}s)`); }
  if (!/Test markRaisesBoundsWhenOn\(\) passed/.test(a.out)) { explain(a.out); fail("swift test --traits ActiveMarks — 켠 빌드 시험 markRaisesBoundsWhenOn 이 돌지 않았다(트레이트가 서지 않음)"); }
  const aTotal = aRuns.reduce((n, m) => n + Number(m[1]), 0);
  console.log(`  ✓ ① 혼자 선다 · swift test ${total}건 · 대상 ${testTargets.length} · 표식 켠 빌드 ${aTotal}건(${b.sec + t.sec + a.sec}s)`);

  // ①″ 기기 플랫폼마다 선다 — 매니페스트가 적은 macOS 밖 플랫폼마다 패키지 스킴 하나(제품 전부)를 기기 일반 목적지로
  // 플랫폼 낱말(dump-package) → 목적지 이름 · 기기 SDK(산출물 폴더 `Debug-<sdk>` · `xcodebuild -showsdks` 의 `-sdk <sdk>`)
  const DEVICE = { ios: { name: "iOS", sdk: "iphoneos" }, tvos: { name: "tvOS", sdk: "appletvos" }, watchos: { name: "watchOS", sdk: "watchos" }, visionos: { name: "visionOS", sdk: "xros" } };
  const named = (dump.platforms || []).map((x) => x.platformName).filter((n) => n !== "macos");
  const unknown = named.filter((n) => !DEVICE[n]);
  if (unknown.length) fail(`매니페스트가 적은 플랫폼 ${unknown.join(" · ")} 를 이 게이트가 모른다 — qa-sdk-build.mjs 의 DEVICE 에 한 줄(목적지 이름 · 기기 SDK)`);
  const sdks = run(["xcodebuild", "-showsdks"]).out;
  const deviceWords = [];
  for (const n of named) {
    const d = DEVICE[n];
    if (!new RegExp(`-sdk ${d.sdk}\\d`).test(sdks)) fail(`${d.name} 플랫폼이 이 Xcode 에 설치되지 않았다 — 빌드 실패가 아니다(Xcode ▸ Settings ▸ Components 에서 ${d.name} 를 받고 다시)`);
    const dir = join(ROOT, ".build", n);
    const r = run(["xcodebuild", "-scheme", "muc-sdk-Package", "-destination", `generic/platform=${d.name}`, "-derivedDataPath", dir,
      ...(process.env.SWIFT_BUILD_JOBS ? ["-jobs", process.env.SWIFT_BUILD_JOBS] : []), "build"]);
    if (!r.ok || !r.out.includes("** BUILD SUCCEEDED **")) { explain(r.out); fail(`${d.name} 빌드 실패 (${r.sec}s · 계약에 ${d.name} 에 없는 API 가 샜나)`); }
    const missing = CONTRACT.filter((m) => !existsSync(join(dir, "Build", "Products", `Debug-${d.sdk}`, `${m}.o`)));
    if (missing.length) fail(`${d.name} 빌드 산출물이 없다 — ${missing.join(" · ")}(목적지 · 스킴이 바뀌었나)`);
    deviceWords.push(`${d.name} ${r.sec}s`);
  }
  console.log(`  ✓ ①″ 기기 플랫폼마다 선다 — ${deviceWords.join(" · ") || "적은 기기 플랫폼 없음"} · 계약 ${CONTRACT.length} 산출물`);
  return { total, devices: deviceWords.length };
}
const built = TEXT ? null : standsAlone();

// ② 잎 · unsafeFlags 0
const deps = JSON.parse(run(["swift", "package", "show-dependencies", "--format", "json"]).out.replace(/^[^{]*/, "")).dependencies;
if (deps.length || (dump.dependencies || []).length) failures.push(`② SDK 가 패키지를 문다(잎이어야 한다): ${deps.map((d) => d.identity).join(" · ")}`);
const unsafe = dump.targets.filter((x) => JSON.stringify(x.settings || []).includes("unsafeFlags")).map((x) => x.name);
if (unsafe.length) failures.push(`② unsafeFlags 가 든 타깃 — ${unsafe.join(" · ")}(태그 의존으로 받는 패키지는 SwiftPM 이 거부한다)`);
console.log(`  ${deps.length + unsafe.length ? "✗" : "✓"} ② 잎 — 의존 ${deps.length} · unsafeFlags ${unsafe.length}`);

// ③ 갈래
const modules = dump.targets.filter((x) => x.type !== "test").map((x) => x.name);
const loose = modules.filter((m) => ![...CONTRACT, ...RUNTIME, ...TEST].includes(m));
if (loose.length) failures.push(`③ 갈래가 적히지 않은 모듈 — ${loose.join(" · ")}(이 게이트의 CONTRACT · RUNTIME · TEST 와 Docs/SDK.md §1 에 한 줄)`);
const depsOf = (x) => (x.dependencies || []).map((d) => (d.byName || d.target || d.product || [])[0]).filter(Boolean);
const c2r = dump.targets.filter((x) => CONTRACT.includes(x.name)).flatMap((x) => depsOf(x).filter((d) => RUNTIME.includes(d)).map((d) => `${x.name} → ${d}`));
if (c2r.length) failures.push(`③ⓐ 계약 모듈이 런타임 모듈을 문다 — ${c2r.join(" · ")}`);
const testLeak = dump.targets.filter((x) => x.type !== "test" && !TEST.includes(x.name)).flatMap((x) => depsOf(x).filter((d) => TEST.includes(d)).map((d) => `${x.name} → ${d}`));
if (testLeak.length) failures.push(`③ⓒ 시험 아닌 타깃이 시험 갈래를 문다 — ${testLeak.join(" · ")}`);
const runtimeTests = new Set(dump.targets.filter((x) => x.type === "test" && depsOf(x).some((d) => RUNTIME.includes(d))).map((x) => x.name));
const side = (f) => {
  const m = /^(Sources|Tests)\/([^/]+)\//.exec(rel(f));
  if (!m) return "contract";
  if (m[1] === "Sources" && TEST.includes(m[2])) return "test";
  return (m[1] === "Sources" ? RUNTIME.includes(m[2]) : runtimeTests.has(m[2])) ? "runtime" : "contract";
};
const allowed = { contract: CONTRACT_IMPORTS, runtime: RUNTIME_IMPORTS, test: TEST_IMPORTS };
const declared = new Map(dump.targets.map((x) => [x.name, new Set(depsOf(x))]));
const badImports = [], undeclared = [], assumptions = [], unguarded = [];
for (const f of walk(join(ROOT, "Sources"), (e) => e.endsWith(".swift")).concat(walk(join(ROOT, "Tests"), (e) => e.endsWith(".swift")))) {
  const text = readFileSync(f, "utf8"), s = side(f), inTests = rel(f).startsWith("Tests/"), own = rel(f).split("/")[1];
  text.split("\n").forEach((line, i) => {
    const m = /^\s*(?:@\w+\s+)*(?:(?:public|package|internal|private|fileprivate)\s+)?import\s+(?:(?:struct|class|enum|protocol|func|var|let|typealias)\s+)?([A-Za-z_]\w*)/.exec(line);
    if (m && !allowed[s].has(m[1]) && !(MODULE_IMPORTS[own.replace(/Tests$/, "")] || []).includes(m[1]) && !(inTests && (TEST.includes(m[1]) || CONTRACT.includes(m[1]) || RUNTIME.includes(m[1])))) badImports.push(`${rel(f)}:${i + 1} [${s}] — ${line.trim()}`);
    if (m && modules.includes(m[1]) && m[1] !== own && !declared.get(own)?.has(m[1])) undeclared.push(`${rel(f)}:${i + 1} — ${line.trim()}`);
    if (!inTests) {
      const code = line.replace(/\/\/.*$/, "");
      if (/\bProcess\s*\(|\bNSTask\b|posix_spawn|"node"|"(?:\.\.\/)+|\.git\b|#filePath/.test(code)) assumptions.push(`${rel(f)}:${i + 1} — ${line.trim()}`);
    }
  });
  if (s === "runtime" && rel(f).startsWith("Sources/")) {
    const lines = text.split("\n").map((l) => l.trim()).filter(Boolean);
    if (lines[0] !== "#if os(macOS)" || lines[lines.length - 1] !== "#endif") unguarded.push(rel(f));
  }
}
if (badImports.length) failures.push(`③ 갈래의 허용 목록 밖 import:\n    ${badImports.join("\n    ")}`);
if (undeclared.length) failures.push(`③ⓓ 매니페스트에서 물지 않은 모듈을 부른다(Package.swift 의 그 타깃에 의존 한 줄):\n    ${undeclared.join("\n    ")}`);
if (assumptions.length) failures.push(`③ⓔ 소스에 자식 프로세스 · 저장소 자리 가정:\n    ${assumptions.join("\n    ")}`);
if (unguarded.length) failures.push(`③ⓑ 런타임 소스가 통째로 \`#if os(macOS)\` 안이 아니다 — ${unguarded.join(" · ")}`);
console.log(`  ${loose.length + c2r.length + testLeak.length + badImports.length + undeclared.length + assumptions.length + unguarded.length ? "✗" : "✓"} ③ 갈래 — 계약 ${modules.filter((m) => CONTRACT.includes(m)).length} · 런타임 ${modules.filter((m) => RUNTIME.includes(m)).length} · 시험 ${modules.filter((m) => TEST.includes(m)).length} · 허용 밖 import ${badImports.length} · 물지 않은 모듈 ${undeclared.length} · 자리 가정 ${assumptions.length} · macOS 밖 런타임 ${unguarded.length}`);

// ④ 공개 적합 — 텍스트 파일 전부(NUL 없는 파일 · 확장자 무관 · 빌드 산출 · git 밖)
const hits = [];
let scanned = 0, binaries = 0;
for (const f of walk(ROOT, () => true)) {
  const buf = readFileSync(f);
  if (buf.includes(0)) { binaries += 1; continue; }
  scanned += 1;
  buf.toString("utf8").split("\n").forEach((line, i) => {
    const at = `${rel(f)}:${i + 1} — ${line.trim().slice(0, 140)}`;
    if (HOME.test(line)) { hits.push(`[홈 · 볼륨 절대경로] ${at}`); return; }
    for (const m of line.matchAll(UP)) {
      if (relative(ROOT, resolve(dirname(f), m[1] + m[2])).startsWith("..")) { hits.push(`[뿌리 밖 상대 경로] ${at}`); return; }
    }
  });
}
if (hits.length) failures.push(`④ 공개 적합 — 홈 · 볼륨 절대경로 · 이 저장소 뿌리 밖을 가리키는 상대 경로가 있다(경성 0):\n    ${hits.join("\n    ")}`);
console.log(`  ${hits.length ? "✗" : "✓"} ④ 공개 적합 — 텍스트 파일 ${scanned}(이진 ${binaries} 건너뜀) · 홈 경로 · 뿌리 밖 자리 ${hits.length}`);

// ⑤ 판 꼬리표
const version = (/public static let current = "([0-9]+\.[0-9]+\.[0-9]+)"/.exec(readFileSync(join(ROOT, "Sources/ProjectFormat/SDKVersion.swift"), "utf8")) || [])[1];
if (!version) failures.push("⑤ SDKVersion.current 를 못 읽었다(x.y.z)");
const readme = existsSync(join(ROOT, "README.md")) ? readFileSync(join(ROOT, "README.md"), "utf8") : "";
const pinned = [...readme.matchAll(/exact:\s*"([^"]+)"/g)].map((m) => m[1]);
if (!pinned.length || pinned.some((p) => p !== version)) failures.push(`⑤ README 의 설치 줄 판 [${pinned.join(" · ")}] ≠ SDKVersion.current ${version}`);
const floors = [...readme.matchAll(/from:\s*"([^"]+)"/g)].map((m) => m[1]);
const [major, minor, patch] = (version ?? "").split(".").map(Number);
const takesThis = (floor) => { const [a, b, c] = floor.split(".").map(Number); return a === major && (b < minor || (b === minor && c <= patch)); };
if (!floors.every(takesThis)) failures.push(`⑤ README 의 범위 줄 판 [${floors.join(" · ")}] 이 SDKVersion.current ${version} 를 품지 않는다(같은 주 판의 그 판 이하) — 두 예를 함께 따르면 의존이 풀리지 않는다`);
const top = spawnSync("git", ["-C", ROOT, "rev-parse", "--show-toplevel"], { encoding: "utf8" });
let tagWord = "git 밖 — 꼬리표 없음";
const inRepo = top.status === 0 && resolve(top.stdout.trim()) === ROOT;
const headTags = inRepo ? (spawnSync("git", ["-C", ROOT, "tag", "--points-at", "HEAD"], { encoding: "utf8" }).stdout || "").split("\n").filter(Boolean) : [];
if (top.status === 0) {
  const tags = headTags;
  if (resolve(top.stdout.trim()) !== ROOT) tagWord = `다른 저장소 안의 폴더(${relative(top.stdout.trim(), ROOT)}) — 꼬리표는 SDK 저장소의 몫`;
  else if (tags.length && !tags.includes(version)) {
    failures.push(`⑤ HEAD 의 꼬리표 [${tags.join(" · ")}] ≠ SDKVersion.current ${version}(꼬리표 = 판)`);
    tagWord = `HEAD 꼬리표 ${tags.join(" · ")}`;
  }
  else tagWord = tags.length ? `HEAD 꼬리표 ${version}` : "HEAD 꼬리표 없음";
}
console.log(`  ${failures.some((f) => f.startsWith("⑤")) ? "✗" : "✓"} ⑤ 판 — SDKVersion ${version} · README 설치 줄 ${pinned.join(" · ")} · ${tagWord}`);

// ⑥ 은 시험이, ⑦ 은 깨짐 진단의 빌드가 있어야 선다 — `--text` 는 둘을 통째로 건너뛴다(⑦ 의 글로 재는 보조 점검도 전부 돌릴 때 잰다).
let diagWord;
function residueAndBreakage() {
  // ⑥ 시험이 남긴 자리
  const selfBad = residueSelfTest();
  if (selfBad) failures.push(`⑥ ${selfBad}`);
  const left = scope.check();
  if (left.length) failures.push(`⑥ ${residueLine(left)}`);
  console.log(`  ${selfBad || left.length ? "✗" : "✓"} ⑥ 시험이 남긴 자리 ${left.length}`);

  // ⑦ 공개 표면 깨짐 진단 — 진단 도구 + 보조 점검(소스의 public 선언 목록 ⟂ 직전 꼬리표 — `public → package` 강등 · 빼기를 도구가 못 보는 자리)
  // 주 판 선언 — `qa/api-major.txt` 에 지금 판 글자(SDKVersion)가 적혀 있을 때만 유효(판이 바뀌면 지난 선언은 무효)
  const majorNote = existsSync(join(QA, "api-major.txt")) ? readFileSync(join(QA, "api-major.txt"), "utf8") : "";
  // 선언은 주 판 글자(N.0.0)이고 그 N 이 기준선 꼬리표의 주 번호보다 클 때만 유효하다(기준선을 고른 뒤 잰다 — 부 판 글자를 적기만 해서 깨짐을 통과시키지 못하게)
  let majorDeclared = !!version && majorNote.split(/\s+/).includes(version);
  /// 소스 한 벌의 public 선언 — `<둘레 타입>.<종류> <이름>(<레이블>)` 집합(줄 단위 · 둘레는 중괄호 깊이로 · 주석 · 글자 리터럴은 걷고 센다).
  const publicDecls = (files) => {
    const out = new Set();
    for (const text of files) {
      const stack = [];
      let depth = 0;
      for (const raw of text.split("\n")) {
        const line = raw.replace(/"(?:[^"\\]|\\.)*"/g, '""').replace(/\/\/.*$/, "");
        const scope = stack.map((s) => s.name).join(".");
        const t = /\b(struct|enum|class|protocol|extension|actor)\s+([A-Za-z_][\w.]*)/.exec(line);
        const d = /\bpublic\b(?:\s+(?:static|final|convenience|nonisolated|mutating|override|indirect|class))*\s+(func|var|let|init[?!]?|subscript|struct|enum|class|protocol|typealias|actor)\b\s*([^\s(<:={]*)/.exec(line);
        if (d) {
          const labels = d[1].startsWith("init") || d[1] === "func" || d[1] === "subscript"
            ? ((/\(([^)]*)\)?/.exec(line.slice(d.index + d[0].length)) || [])[1] || "").split(",").map((p) => p.trim().split(/[\s:]/)[0]).join(",") : "";
          out.add(`${scope ? scope + "." : ""}${d[1]} ${d[2]}${labels ? `(${labels})` : ""}`);
        }
        for (const ch of line) {
          if (ch === "{") { depth += 1; if (t && !stack.some((s) => s.depth === depth)) stack.push({ name: t[2], depth }); }
          else if (ch === "}") { if (stack.length && stack[stack.length - 1].depth === depth) stack.pop(); depth -= 1; }
        }
      }
    }
    return out;
  };
  /// 저장소 `at` 의 기준선 — HEAD 가 지금 판의 꼬리표 그 자체면 그 꼬리표를 빼고(그 앞 꼬리표) · 아니면 HEAD 에서 닿는 가장 가까운 판 꼬리표(지금 판의 꼬리표 포함 —
  /// 꼬리표 뒤 판을 안 올린 개발 커밋은 그 꼬리표와 맞댄다). 숫자 셋이 아닌 꼬리표는 고르지 않는다.
  const baseline = (at, tagsAtHead, ver) => (spawnSync("git", ["-C", at, "describe", "--tags", "--abbrev=0", "--match", "[0-9]*.[0-9]*.[0-9]*", "--exclude", "*[!0-9.]*", "--exclude", "*.*.*.*",
    ...(ver && tagsAtHead.includes(ver) ? ["--exclude", ver] : []), "HEAD"], { encoding: "utf8" }).stdout || "").trim();
  // 기준선 고르기의 자체 시험 — 빈 저장소에 커밋마다 꼬리표를 세우고 실제로 골라 본다: [커밋마다의 꼬리표(끝 = HEAD), 지금 판, 골라야 할 꼬리표]
  const baselineCases = [
    [[["0.9.0"], ["1.0.0"]], "1.0.0", "0.9.0"],                   // 판 꼬리표 커밋 → 그 앞 꼬리표
    [[["0.9.0"], ["1.0.0"], []], "1.0.0", "1.0.0"],               // 꼬리표 뒤 개발 커밋 → 가장 가까운 꼬리표(1.0.0 포함)
    [[["0.9.0"], ["1.0.0"], []], "1.1.0", "1.0.0"],               // 판을 올렸고 꼬리표 전 → 가장 가까운 꼬리표
    [[["0.9.0"], ["0.16.0"]], "1.0.0", "0.16.0"],                 // 꼬리표 ≠ 판(⑤ 가 빨강) → 가장 가까운 꼬리표
    [[["1.0.0"], ["archive/kept"], []], "1.0.1", "1.0.0"],        // 판이 아닌 꼬리표가 더 가깝다 → 그 앞의 판 꼬리표
    [[["1.0.0"], ["1.0.1", "archive/kept"]], "1.0.1", "1.0.0"],   // HEAD 에 판 꼬리표와 다른 꼬리표가 함께
    [[["1.0.0"], ["1.0.1-rc1", "1.0.1.2"], []], "1.0.1", "1.0.0"],   // 숫자 셋 뒤에 무엇이 더 붙은 꼬리표가 더 가깝다 → 그 앞의 판 꼬리표
    [[["archive/kept"], []], "1.0.0", ""],                        // 판 꼬리표가 하나도 없다 → 없음
  ];
  const picked = baselineCases.map(([commits, ver], i) => {
    const at = join(scope.dir, `baseline-pick-${i}`);
    mkdirSync(at, { recursive: true });
    const git = (...a) => spawnSync("git", ["-C", at, "-c", "user.name=gate", "-c", "user.email=gate@localhost", "-c", "commit.gpgsign=false", "-c", "tag.gpgsign=false", ...a], { encoding: "utf8" });
    git("init", "-q");
    for (const tags of commits) { git("commit", "-q", "--allow-empty", "--no-verify", "-m", "commit"); for (const t of tags) git("tag", t); }
    return baseline(at, commits[commits.length - 1], ver);
  });
  const baselineBad = baselineCases.flatMap(([commits, ver, want], i) => picked[i] === want ? [] : [`꼬리표 ${commits.map((t) => `[${t.join(" ")}]`).join(" → ")} · 판 ${ver} → 「${picked[i]}」(바람 「${want}」)`]);
  if (baselineBad.length) failures.push(`⑦ 기준선 고르기 자체 시험 ${baselineBad.length} 어긋남 — ${baselineBad.join(" / ")}`);
  /// 매니페스트의 제품 · 트레이트 이름 — `swift package dump-package` 의 JSON 에서.
  const manifestNames = (j) => new Set([...(j.products || []).map((p) => `제품 ${p.name}`), ...(j.traits || []).map((t) => `트레이트 ${t.name}`)]);
  let declWord = "";
  let manifestWord = "";
  const lastTag = inRepo ? baseline(ROOT, headTags, version) : "";
  if (majorDeclared && lastTag) {
    const m = /^(\d+)\.0\.0$/.exec(version), base = Number((/^(\d+)\./.exec(lastTag) || [])[1]);
    if (!m || !(Number(m[1]) > base)) {
      failures.push(`⑦ qa/api-major.txt 의 선언 ${version} 은 주 판이 아니다 — 주 판 선언은 N.0.0 꼴이고 N 이 기준선 ${lastTag} 의 주 번호 ${base} 보다 커야 한다`);
      majorDeclared = false;
    }
  }
  if (!lastTag) diagWord = "기준 꼬리표 없음(git 밖 · 첫 판) — 건너뜀";
  else {
    // 진단 도구는 `-j` 를 받지 않는다 — JOBS 를 넘기지 않는다
    const d = run(["swift", "package", "diagnose-api-breaking-changes", lastTag]);
    const breaks = d.out.split("\n").filter((l) => /API breakage:/.test(l)).map((l) => l.replace(/^.*API breakage:\s*/, "").trim());
    const ran = /No breaking changes detected|API breakage:/.test(d.out);
    if (!ran) failures.push(`⑦ 깨짐 진단이 돌지 않았다(${lastTag}):\n    ${d.out.split("\n").filter((l) => /error/i.test(l)).slice(0, 10).join("\n    ")}`);
    else if (breaks.length && !majorDeclared) {
      failures.push(`⑦ 공개 표면 깨짐 ${breaks.length} — 기준선 ${lastTag} 대비(주 판을 올리는 변경이면 qa/api-major.txt 에 지금 판 글자 ${version} 와 까닭 한 줄):\n    ${breaks.slice(0, 40).join("\n    ")}`);
    }
    diagWord = `기준선 ${lastTag} 대비 깨짐 ${breaks.length}`;
    if (process.env.SDK_API_LIST && breaks.length) console.log(`    ${breaks.join("\n    ")}`);
    // 보조 점검 — 직전 꼬리표의 public 선언 가운데 지금 소스에 없는 것(빼기 · 이름 바꿈 · package 로 강등)
    const tagFiles = (spawnSync("git", ["-C", ROOT, "ls-tree", "-r", "--name-only", lastTag, "--", "Sources"], { encoding: "utf8" }).stdout || "")
      .split("\n").filter((f) => f.endsWith(".swift"))
      .map((f) => spawnSync("git", ["-C", ROOT, "show", `${lastTag}:${f}`], { encoding: "utf8", maxBuffer: 64 << 20 }).stdout || "");
    const before = publicDecls(tagFiles);
    const now = publicDecls(walk(join(ROOT, "Sources"), (e) => e.endsWith(".swift")).map((f) => readFileSync(f, "utf8")));
    const gone = [...before].filter((x) => !now.has(x)).sort();
    if (!before.size) failures.push(`⑦ 기준선 ${lastTag} 의 public 선언을 못 읽었다(보조 점검이 거짓 초록이 된다)`);
    else if (gone.length && !majorDeclared) {
      failures.push(`⑦ 기준선 ${lastTag} 의 public 선언 ${gone.length} 이 사라졌다(빼기 · 이름 바꿈 · package 강등 — 주 판이면 qa/api-major.txt 에 지금 판 글자):\n    ${gone.slice(0, 40).join("\n    ")}`);
    }
    declWord = ` · public 선언 ${before.size} → ${now.size}(사라짐 ${gone.length})`;
    if (process.env.SDK_API_LIST && gone.length) console.log(`    사라진 public 선언:\n    ${gone.join("\n    ")}`);
    // 보조 점검 둘 — 기준선 매니페스트의 제품 · 트레이트 가운데 지금 매니페스트에 없는 것(진단 도구 · 선언 목록이 못 본다)
    const baseDir = join(scope.dir, "baseline-manifest");
    mkdirSync(baseDir, { recursive: true });
    writeFileSync(join(baseDir, "Package.swift"), spawnSync("git", ["-C", ROOT, "show", `${lastTag}:Package.swift`], { encoding: "utf8", maxBuffer: 64 << 20 }).stdout || "");
    const baseDump = run(["swift", "package", "--package-path", baseDir, "dump-package"]);
    let baseNames = new Set();
    try { baseNames = manifestNames(JSON.parse(baseDump.out.replace(/^[^{]*/, ""))); } catch {}
    const nowNames = manifestNames(dump);
    const goneNames = [...baseNames].filter((x) => !nowNames.has(x)).sort();
    if (!baseNames.size) failures.push(`⑦ 기준선 ${lastTag} 의 매니페스트 제품 · 트레이트를 못 읽었다(보조 점검이 거짓 초록이 된다)`);
    else if (goneNames.length && !majorDeclared) {
      failures.push(`⑦ 기준선 ${lastTag} 의 제품 · 트레이트 ${goneNames.length} 이 사라졌다(빼기 · 이름 바꿈 — 주 판이면 qa/api-major.txt 에 지금 판 글자):\n    ${goneNames.join("\n    ")}`);
    }
    manifestWord = ` · 제품 · 트레이트 ${baseNames.size} → ${nowNames.size}(사라짐 ${goneNames.length})`;
    // 보조 점검 셋 — 프로토콜 판(`PreviewProtocolVersion.current`)이 기준선과 다르면 와이어 호환이 깨진다(엔진은 같은 판의 호스트만 받는다 — 진단 도구 · 선언 목록이 못 본다)
    const negotiation = "Sources/PreviewProtocol/Negotiation.swift";
    const protocolOf = (t) => Number((/enum PreviewProtocolVersion[\s\S]*?static let current = (\d+)/.exec(t) || [])[1] || 0);
    const baseProtocol = protocolOf(spawnSync("git", ["-C", ROOT, "show", `${lastTag}:${negotiation}`], { encoding: "utf8" }).stdout || "");
    const nowProtocol = protocolOf(readFileSync(join(ROOT, negotiation), "utf8"));
    if (!baseProtocol || !nowProtocol) failures.push(`⑦ 프로토콜 판을 못 읽었다(기준선 ${lastTag} ${baseProtocol || "?"} · 지금 ${nowProtocol || "?"} — 보조 점검이 거짓 초록이 된다)`);
    else if (baseProtocol !== nowProtocol && !majorDeclared) {
      failures.push(`⑦ 프로토콜 판이 기준선 ${lastTag} 의 ${baseProtocol} 에서 ${nowProtocol} 로 바뀌었다 — 엔진은 같은 판의 호스트만 받아 와이어 호환이 깨진다(주 판 — qa/api-major.txt 에 지금 판 글자 ${version} 와 까닭 한 줄)`);
    }
    manifestWord += ` · 프로토콜 판 ${baseProtocol || "?"} → ${nowProtocol || "?"}`;
  }
  if (majorNote && !majorNote.split(/\s+/).includes(version)) failures.push(`⑦ qa/api-major.txt 에 지금 판 글자 ${version} 가 없다 — 지난 판의 주 판 선언이다(지우거나 이 판의 까닭으로 고친다)`);
  console.log(`  ${failures.some((f) => f.startsWith("⑦")) ? "✗" : "✓"} ⑦ 공개 표면 깨짐 진단 — ${diagWord}${declWord}${manifestWord}`);
}
if (!TEXT) residueAndBreakage();

// ⑧ 공개 이름 = SDK.md §2 표 · 종류를 얼린 이름
const sourceNames = new Map();
for (const f of walk(join(ROOT, "Sources"), (e) => e.endsWith(".swift"))) {
  for (const m of readFileSync(f, "utf8").matchAll(/^public (?:final |indirect )?(struct|enum|class|protocol|typealias|actor) ([A-Za-z_]\w*)/gm)) sourceNames.set(m[2], m[1]);
}
const sdkDoc = readFileSync(join(ROOT, "Docs", "SDK.md"), "utf8");
const sec2 = sdkDoc.split(/^## /m).find((x) => x.startsWith("2. ")) || "";
const docNames = new Set();
for (const line of sec2.split("\n").filter((l) => /^\|\s*`/.test(l))) {
  for (const m of (line.split("|")[1] || "").matchAll(/`([^`]+)`/g)) if (/^[A-Za-z_]\w*$/.test(m[1])) docNames.add(m[1]);
}
const frozen = sdkDoc.split(/^### /m).find((x) => x.startsWith("종류를 얼린 이름")) || "";
const frozenRows = frozen.split("\n").map((l) => /^\|\s*`([A-Za-z_]\w*)`\s*\|\s*`?(struct|enum|class|protocol|typealias|actor)`?\s*\|/.exec(l)).filter(Boolean);
const undocumented = [...sourceNames.keys()].filter((n) => !docNames.has(n)).sort();
const phantom = [...docNames].filter((n) => !sourceNames.has(n)).sort();
const kindDrift = frozenRows.filter((m) => sourceNames.get(m[1]) !== m[2]).map((m) => `${m[1]} 표 ${m[2]} ≠ 소스 ${sourceNames.get(m[1]) || "없음"}`);
if (!frozenRows.length) failures.push("⑧ 「종류를 얼린 이름」 표를 못 읽었다(Docs/SDK.md ### 종류를 얼린 이름)");
if (undocumented.length) failures.push(`⑧ 표에 없는 공개 이름 ${undocumented.length} — ${undocumented.join(" · ")}(Docs/SDK.md §2 표에 한 줄 · 또는 public 을 거둔다)`);
if (phantom.length) failures.push(`⑧ 소스에 없는 표의 이름 ${phantom.length} — ${phantom.join(" · ")}`);
if (kindDrift.length) failures.push(`⑧ 종류를 얼린 이름의 선언 종류가 바뀌었다 — ${kindDrift.join(" · ")}(소비자의 범위 import 가 깨진다)`);
console.log(`  ${undocumented.length + phantom.length + kindDrift.length || !frozenRows.length ? "✗" : "✓"} ⑧ 공개 이름 = SDK.md §2 표 — 소스 ${sourceNames.size} · 표 ${docNames.size} · 종류 얼림 ${frozenRows.length}`);

// ⑨ 판 품은 기본 인자 0 — public 함수 · init 의 괄호 안(괄호 짝을 센다)에서 `= <값>` 마다
const VERSIONED = /\.current\b|currentVersion|Format\.|Version/;
const versionedDefaults = [];
for (const f of walk(join(ROOT, "Sources"), (e) => e.endsWith(".swift"))) {
  const text = readFileSync(f, "utf8");
  for (const m of text.matchAll(/public\s+(?:(?:static|convenience|nonisolated|mutating|override)\s+)*(?:init[?!]?|func\s+[^(\s<]+)\s*(?:<[^>]*>)?\(/g)) {
    let depth = 1, i = m.index + m[0].length;
    const start = i;
    while (i < text.length && depth > 0) { if (text[i] === "(") depth += 1; else if (text[i] === ")") depth -= 1; i += 1; }
    for (const d of text.slice(start, i - 1).matchAll(/=\s*([^,]+)/g)) {
      if (VERSIONED.test(d[1])) versionedDefaults.push(`${rel(f)}:${text.slice(0, m.index).split("\n").length} — = ${d[1].trim().slice(0, 60)}`);
    }
  }
}
if (versionedDefaults.length) failures.push(`⑨ 판 품은 기본 인자 ${versionedDefaults.length} — 오버로드로(판 없는 손의 몸이 판을 든다):\n    ${versionedDefaults.join("\n    ")}`);
console.log(`  ${versionedDefaults.length ? "✗" : "✓"} ⑨ 판 품은 기본 인자 ${versionedDefaults.length}`);

// ⑩ 자원 낱말은 자원에만 — 자원을 든 타깃의 소스에서 주석 밖 코드 전체에 ASCII 밖 글자 0 · 유니코드 이스케이프 `\u{` 0
/// Swift 소스의 주석을 빈칸으로 지운 줄들 — `{ line, text }`(글자 리터럴 안의 `//` · `/*` 는 주석이 아니다 · 줄 수는 그대로).
/// 리터럴은 보통 `"…"` · 날 `#"…"#` · 여러 줄 `"""…"""` 을 안다(보통 리터럴의 `\` 는 다음 글자와 함께 건넌다). 정규식 리터럴 · 식별자 · 끼움 안은 코드로 남는다.
const codeLines = (src) => {
  let out = "", i = 0;
  while (i < src.length) {
    if (src.startsWith("//", i)) { while (i < src.length && src[i] !== "\n") { out += " "; i += 1; } continue; }
    if (src.startsWith("/*", i)) { const e = src.indexOf("*/", i + 2), stop = e < 0 ? src.length : e + 2; out += src.slice(i, stop).replace(/[^\n]/g, " "); i = stop; continue; }
    const m = /^(#*)("""|")/.exec(src.slice(i, i + 12));
    if (!m) { out += src[i]; i += 1; continue; }
    const close = m[2] + m[1];
    let j = i + m[0].length;
    while (j < src.length && !src.startsWith(close, j) && !(m[2] === '"' && src[j] === "\n")) j += !m[1] && src[j] === "\\" ? 2 : 1;
    const stop = Math.min(src.length, j + close.length);
    out += src.slice(i, stop);
    i = stop;
  }
  return out.split("\n").map((text, k) => ({ line: k + 1, text }));
};
const nonAscii = /[^\x00-\x7F]/;
const escaped = /\\u\{/;
const bad = (t) => nonAscii.test(t) || escaped.test(t);
// 자체 시험 — 주석 · 블록 주석은 셈 밖 · 리터럴(보통 · 날 · 여러 줄) · 끼움 안 리터럴 · 이스케이프 · 정규식 리터럴 둘 · 식별자를 잡는다
const sample = ["// 주석 \"낱말\"", "/* 블록 \"낱말\" */ let a = \"ascii\"", "let b = #\"날\\d\"#", "let c = \"\\(x)값\"", "let d = \"\"\"", "여러 줄", "\"\"\"",
  "let e = \"ok\" // 뒤 주석 \\u{B0B1}", "let f = \"\\(g(\"낱말\"))\"", "let h = \"\\u{B0B1}\"", "let i = #/낱말/#", "let j = /낱말/", "let 낱말 = 1"].join("\n");
const want = [3, 4, 6, 9, 10, 11, 12, 13];
const sampleHits = codeLines(sample).filter((l) => bad(l.text)).map((l) => l.line);
const selfOK = JSON.stringify(sampleHits) === JSON.stringify(want);
if (!selfOK) failures.push(`⑩ 주석 가르기 자체 시험 어긋남 — 잡힌 줄 [${sampleHits.join(" · ")}] ≠ [${want.join(" · ")}]`);
const resourced = dump.targets.filter((x) => x.type !== "test" && (x.resources || []).length).map((x) => x.name);
const wordHits = [];
for (const m of resourced) {
  for (const f of walk(join(ROOT, "Sources", m), (e) => e.endsWith(".swift"))) {
    for (const l of codeLines(readFileSync(f, "utf8"))) if (bad(l.text)) wordHits.push(`${rel(f)}:${l.line} — ${l.text.trim().slice(0, 80)}`);
  }
}
if (wordHits.length) failures.push(`⑩ 자원을 든 모듈의 주석 밖 코드에 ASCII 밖 글자 · 유니코드 이스케이프 ${wordHits.length} — 낱말 · 꼴은 그 모듈의 자원 파일로:\n    ${wordHits.join("\n    ")}`);
console.log(`  ${wordHits.length || !selfOK ? "✗" : "✓"} ⑩ 자원 낱말은 자원에만 — 자원 모듈 ${resourced.join(" · ") || "없음"} · 주석 밖 코드의 ASCII 밖 글자 · 이스케이프 ${wordHits.length}`);

// ⑪ 영어 읽개의 낱말은 자원에만 — ⑩ 은 ASCII 낱말을 못 잡으므로 `Sources/*/English/` 의 글자 리터럴을 따로 잰다:
//   두 글자 이상 이어진 영문자가 든 리터럴은 자원 열쇠 이름이 아니면 낱말이다(끼움 `\(…)` 안과 `fatalError` 진단은 셈 밖)
/// Swift 소스의 글자 리터럴 — `{ line, body }`(주석은 건넌다 · 끼움은 지운다).
const literalsOf = (src) => {
  const out = [];
  const code = codeLines(src).map((l) => l.text.replace(/\bfatalError\("(?:[^"\\]|\\.)*"\)/g, "fatalError()")).join("\n");
  let i = 0;
  while (i < code.length) {
    const m = /^(#*)("""|")/.exec(code.slice(i, i + 12));
    if (!m) { i += 1; continue; }
    const close = m[2] + m[1];
    let j = i + m[0].length;
    while (j < code.length && !code.startsWith(close, j) && !(m[2] === '"' && code[j] === "\n")) j += !m[1] && code[j] === "\\" ? 2 : 1;
    const body = code.slice(i + m[0].length, j).replace(/\\#*\((?:[^()]|\((?:[^()]|\([^()]*\))*\))*\)/g, "");
    out.push({ line: code.slice(0, i).split("\n").length, body });
    i = Math.min(code.length, j + close.length);
  }
  return out;
};
const englishWordy = /[A-Za-z]{2,}/;
// 칸 이름만 — 맨 위 열쇠와 목록 안 객체의 열쇠. 낱말이 열쇠인 표(수 · 달 · 요일 …)의 열쇠는 낱말이다
const resourceKeys = (value) => {
  const out = new Set(Object.keys(value));
  for (const list of Object.values(value)) if (Array.isArray(list)) for (const item of list) if (item && typeof item === "object") for (const k of Object.keys(item)) out.add(k);
  return out;
};
const englishSample = literalsOf(['let a = "ok \\(x.name) " // "comment"', 'let b = "plainword"', 'fatalError("boom \\(e)")', 'let c = "-"', 'let d = "hidden"; fatalError("x")'].join("\n")).filter((l) => englishWordy.test(l.body));
const englishSelfOK = JSON.stringify(englishSample.map((l) => l.line)) === JSON.stringify([1, 2, 5])
  && !resourceKeys({ months: { may: 5 }, rules: [{ kind: "x" }] }).has("may") && resourceKeys({ rules: [{ kind: "x" }] }).has("kind");
if (!englishSelfOK) failures.push(`⑪ 영어 낱말 가르기 자체 시험 어긋남 — 잡힌 줄 [${englishSample.map((l) => l.line).join(" · ")}]`);
const englishHits = [];
let englishFiles = 0;
let englishUnpaired = 0;
for (const m of new Set([...resourced, ...readdirSync(join(ROOT, "Sources"))])) {
  const folder = join(ROOT, "Sources", m, "English");
  const resource = join(ROOT, "Sources", m, "Resources", "words.en.json");
  if (existsSync(folder) !== existsSync(resource)) {
    englishUnpaired += 1;
    failures.push(`⑪ ${m} 의 영어 폴더와 words.en.json 이 짝이 아닙니다`);
  }
  if (!existsSync(folder) || !existsSync(resource)) continue;
  // 자원 열쇠 이름 · 자원 파일의 이름과 꼴
  const allowed = new Set([...resourceKeys(JSON.parse(readFileSync(resource, "utf8"))), "words.en", "json"]);
  for (const f of walk(folder, (e) => e.endsWith(".swift"))) {
    englishFiles += 1;
    for (const l of literalsOf(readFileSync(f, "utf8"))) if (englishWordy.test(l.body) && !allowed.has(l.body)) englishHits.push(`${rel(f)}:${l.line} — "${l.body.slice(0, 60)}"`);
  }
}
if (!englishFiles) failures.push("⑪ 잰 영어 읽개 파일 0 — `Sources/*/English/` 와 words.en.json 의 자리를 확인하세요");
if (englishHits.length) failures.push(`⑪ 영어 읽개 코드의 글자 리터럴에 낱말 ${englishHits.length} — 낱말은 자원 파일로:\n    ${englishHits.join("\n    ")}`);
console.log(`  ${englishHits.length || englishUnpaired || !englishSelfOK || !englishFiles ? "✗" : "✓"} ⑪ 영어 읽개의 낱말은 자원에만 — 파일 ${englishFiles} · 글자 리터럴의 낱말 ${englishHits.length}`);

if (failures.length) {
  for (const f of failures) console.error(`✗ ${f}`);
  console.log(`=== qa-sdk-build FAIL — ${failures.length}건 ===`);
  process.exit(1);
}
if (TEXT) console.log(`=== qa-sdk-build OK(--text · 빌드 · 시험 없이) — SDK ${version} · 잎 · unsafeFlags 0 · 갈래 · 공개 적합 · ${tagWord} · 공개 이름 = 표 · 판 품은 기본 인자 0 · 자원 낱말은 자원에만 · 영어 낱말은 자원에만 ===`);
else console.log(`=== qa-sdk-build OK — SDK ${version} · 시험 ${built.total}건(대상 ${testTargets.length}) · 기기 플랫폼 ${built.devices} · 잎 · unsafeFlags 0 · 갈래 · 공개 적합 · ${tagWord} · 깨짐 진단 ${diagWord} · 공개 이름 = 표 · 판 품은 기본 인자 0 · 자원 낱말은 자원에만 · 영어 낱말은 자원에만 ===`);
