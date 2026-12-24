// run-all.mjs — SDK 저장소의 전건 러너: 게이트 전부를 차례로 돌린다(하나라도 빨강이면 빨강). 변경을 올리기 전에 도는 게이트다.
// 가벼운 것(빌드 앞의 넷)은 모두 돌리고, 하나라도 빨강이면 빌드 · 시험은 안 돌린다 — `qa-sdk-build` 의 글로 재는 몫만 함께 본다.
//   qa-sdk-public    공개 바이트의 낱말 · 코드 규칙 — 낱말 목록은 공개 저장소에 둘 수 없어 빌더 저장소의 것을 부른다(빌더가 없으면 건너뜀 한 줄)
//   qa-docs.mjs      문서 링크 · 앵커 · 현재형
//   qa-map.mjs       모듈 지도(Docs/SDK.md §2) = 매니페스트 타깃 · Sources · Tests · 모듈 머리 주석 · 실재 시작점
//   sample-model.mjs 모델 파일 시험 표본 = 규칙으로 지은 바이트(손으로 고치지 않는다)
//   qa-sdk-build.mjs 빌드 · 시험(대상마다) · 잎 · 갈래 · 공개 적합 · 판 꼬리표 · 시험이 남긴 자리
// 사용: node qa/run-all.mjs          전부(올리기 전)
//       node qa/run-all.mjs --text   빌드 · 시험을 빼고 글 · 문서 · 지도만(몇 초 — 만지는 중에 도는 길)
//       node qa/run-all.mjs --keep-going   앞이 빨강이어도 빌드 · 시험까지
// 기록: 끝에 커밋 · 인자 · 게이트마다의 답을 한 줄로 남긴다 — `<git 공용 폴더>/run-all.jsonl`(워크트리들이 함께 쓴다 · git 이 추적하지 않는다).
//   꼬리표를 올릴 때 그 커밋에서 모두 초록이었는지 이 줄로 본다. `clean` = 시작과 끝에 같은 커밋이고 커밋 안 한 것이 없었나 — 아니면 그 커밋을 잰 것이 아니다.
// 빌더 저장소의 자리: 환경변수 `MUC_BUILDER_ROOT` → 본 저장소 곁의 `muc-builder`(워크트리에서도 본 저장소 곁). 곁에 없으면 건너뛰고, 환경변수가 가리킨 자리에 없으면 빨강.

import { spawnSync } from "node:child_process";
import { appendFileSync, existsSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const QA = dirname(fileURLToPath(import.meta.url));
const ROOT = resolve(QA, "..");
const TEXT = process.argv.includes("--text");
const KEEP_GOING = process.argv.includes("--keep-going");

const git = (...args) => { const r = spawnSync("git", ["-C", ROOT, ...args], { encoding: "utf8" }); return r.status === 0 ? r.stdout.trimEnd() : null; };
/// 지금 이 폴더가 선 커밋 · 트리와 커밋 안 한 것.
const standing = () => ({ ids: git("rev-parse", "HEAD", "HEAD^{tree}"), dirty: git("status", "--porcelain", "--untracked-files=normal") });

const COMMON = git("rev-parse", "--path-format=absolute", "--git-common-dir");

/// 빌더의 낱말 게이트 — `{ gate, env }` · 곁에 빌더가 없으면 `{ skip }`(까닭) · 적어 준 자리가 틀렸으면 `{ broken }`(까닭).
function publicGate() {
  const named = process.env.MUC_BUILDER_ROOT;
  let builder = named;
  if (!builder) {
    if (!COMMON) return { skip: "git 저장소가 아니라 본 저장소 곁을 알 수 없다(빌더 저장소의 자리는 MUC_BUILDER_ROOT)" };
    builder = resolve(COMMON, "..", "..", "muc-builder");
  }
  const gate = join(builder, "qa", "qa-sdk-public.mjs");
  if (existsSync(gate)) return { gate, env: { SDK_SOURCE: ROOT } };
  if (named) return { broken: `MUC_BUILDER_ROOT 가 가리키는 ${named} 에 빌더의 검사가 없다` };
  return { skip: "본 저장소 곁의 muc-builder 에 빌더의 검사가 없다(SDK 만 받아 돌리면 정상이다)" };
}

const own = (s, args = []) => ({ s, gate: join(QA, s), args });
const SUITES = [
  { s: "qa-sdk-public", ...publicGate() },
  own("qa-docs.mjs"), own("qa-map.mjs"), own("sample-model.mjs"),
  own("qa-sdk-build.mjs", TEXT ? ["--text"] : []),
];
const t0 = Date.now(), before = standing();
let held = false;
const results = [];
for (const { s, gate, skip, broken, env, args = [] } of SUITES) {
  if (skip || broken) { results.push(skip ? { s, skip } : { s, ok: false, sec: 0, broken }); continue; }
  const builds = s === "qa-sdk-build.mjs" && !TEXT;
  if (builds && !KEEP_GOING) held = results.some((r) => r.ok === false);
  const t = Date.now(), given = builds && held ? ["--text"] : args;
  const r = spawnSync(process.execPath, [gate, ...given], { stdio: "inherit", env: { ...process.env, ...env } });
  results.push({ s, given, ok: r.status === 0, sec: Math.round((Date.now() - t) / 1000) });
}
for (const r of results) console.log(r.skip ? `  – ${r.s} 건너뜀 — ${r.skip}` : `  ${r.ok ? "✓" : "✗"} ${r.s} (${r.broken ?? `${r.sec}s`})`);
const ran = results.filter((r) => !r.skip);
const bad = ran.filter((r) => !r.ok);
const skipped = results.length - ran.length;
console.log(`=== run-all(SDK${TEXT ? " · 글만" : ""}) ${bad.length ? "FAIL" : "OK"} — ${ran.length - bad.length}/${ran.length}${skipped ? ` · 건너뜀 ${skipped}` : ""}${held ? " · 빌드 · 시험은 안 돌림 — 앞의 글 검사가 빨강(그래도 보려면 --keep-going)" : ""} · ${Math.round((Date.now() - t0) / 1000)}s ===`);
const code = bad.length ? 1 : 0, after = standing();
if (COMMON && after.ids) {
  const [commit, tree] = after.ids.split("\n");
  appendFileSync(join(COMMON, "run-all.jsonl"), JSON.stringify({ at: new Date().toISOString(), commit, tree, clean: before.ids === after.ids && before.dirty === "" && after.dirty === "", args: process.argv.slice(2), code,
    needed: SUITES.map(({ s }) => s), verdicts: Object.fromEntries(results.map((r) => [[r.s, ...(r.given ?? [])].join(" "), r.skip ? "건너뜀" : r.ok ? "초록" : "빨강"])) }) + "\n");
}
process.exit(code);
