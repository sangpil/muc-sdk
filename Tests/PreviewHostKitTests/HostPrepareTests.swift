import CoreGraphics
import Foundation
@testable import PreviewHostKit
import PreviewProtocol
import PreviewWire
import ProjectFormat
import SwiftUI
import Testing

// 그리기 전의 준비 — 첫 장 · 외양마다 · 닫힘 · 시한.

/// 그리기 전 준비 — 세션의 비동기 원천(모델 그림)이 차기 전에는 장을 그리지 않는다. 시간으로 기다리지 않는다: 원천의 끝을 시험이 손으로 연다.
/// 다섯 길(render · patch · 토큰 바뀜 · shot · 자기 창)이 모두 기다린다 · 준비는 그 장의 틀(외양)을 받는다 · 닫히면 남은 우편으로 되살아나지 않는다 · 시한을 넘기면 취소하고 그린다.
@Suite(.serialized) struct HostPrepareTests {
    /// 외양(테마)마다 따로 데우는 세션 — 준비가 열리기 전의 그림은 「빈 자리」 · 연 뒤는 「찬 자리」. 그린 장마다 (테마, 찼었나)를 적는다.
    @MainActor final class Slow: PreviewSession {
        var filled: Set<String> = []
        var drawn: [String] = []
        var prepared: [String] = []
        var cancelled = 0
        /// 준비가 기다리는 손 — 시험이 연다(`open`). nil = 기다리는 중이 아님.
        var gate: CheckedContinuation<Void, Never>?
        /// 문이 열리지 않는 시험이 끝없이 서지 않게 — 넘으면 무엇을 기다렸는지 말하고 연다.
        private var watch: Task<Void, Never>?
        static let limit = Duration.seconds(30)
        func load(style: StyleValues?, layers: [LayerState], fixture: JSONValue?) throws {}
        func apply(_ edit: Edit) throws { filled = [] }
        func prepare(_ context: RenderContext) async {
            let theme = context.theme ?? "light"
            prepared.append(theme)
            guard !filled.contains(theme) else { return }
            // 취소되면(시한 · 닫힘) 원천을 놓는다 — 협력 취소를 따르는 원천의 꼴
            await withTaskCancellationHandler {
                await withCheckedContinuation { continuation in
                    gate = continuation
                    watch = Task { @MainActor in
                        do { try await Task.sleep(for: Self.limit) } catch { return }
                        Issue.record("그리기 전 준비의 문(외양 \(theme))이 \(Self.limit) 안에 열리지 않았다 — 시험의 open() 도 서버의 취소(시한 · 닫힘)도 오지 않았다")
                        open()
                    }
                }
            } onCancel: { Task { @MainActor in self.open() } }
            if Task.isCancelled { cancelled += 1; return }
            filled.insert(theme)
        }
        func open() {
            watch?.cancel()
            watch = nil
            gate?.resume()
            gate = nil
        }
        func view(_ context: RenderContext) -> AnyView {
            let theme = context.theme ?? "light"
            drawn.append(theme + (filled.contains(theme) ? "+" : "-"))
            return AnyView((filled.contains(theme) ? Color.red : Color.clear).frame(width: context.size.width, height: context.size.height))
        }
        func snapFrames() -> [SnapFrame] { [] }
        func elementIDs() -> [String] { [] }
        func layerReports() -> [LayerReport] { [] }
    }
    struct Screen: PreviewScreen {
        let name = "slow"
        let made: Made
        func info() throws -> ScreenInfo { ScreenInfo(name: name, states: ["n"], style: StyleSchema(screen: name, elements: [], fields: [], defaults: [:])) }
        func session(state: String) throws -> any PreviewSession { MainActor.assumeIsolated { made.make() } }
    }
    @MainActor final class Made: @unchecked Sendable {
        var sessions: [Slow] = []
        var session: Slow? { sessions.last }
        func make() -> Slow { let s = Slow(); sessions.append(s); return s }
    }
    /// 엔진 쪽 한 짝 — 몸 · 받은 것.
    @MainActor struct Rig {
        let server: HostServer, engine: Connection, got: Inbox, made: Made
        init() throws {
            let (a, b) = try UnixSocket.pair()
            made = Made()
            server = HostServer(screens: [Screen(made: made)], onTokensChanged: {})
            server.conn = Connection(fd: a)
            engine = Connection(fd: b)
            let got = Inbox()
            self.got = got
            engine.start(name: "test.engine", onInbound: { got.put($0.message) }, onClose: { _ in got.close() })
        }
        func push(_ m: Message) { _ = server.mailbox.push(m, recv: 0) }
        func render(_ seq: UInt64, theme: String = "light") -> Message {
            .render(RenderRequest(seq: seq, screen: "slow", state: "n", theme: theme, size: Size(w: 4, h: 4), scale: 1))
        }
        func close() { engine.close(); server.conn.close() }
    }
    /// 이 액터의 다른 일(우편함을 비우는 줄)에 차례를 넘기며 조건을 기다린다 — 시간이 아니라 차례로.
    @MainActor static func until(_ cond: () -> Bool) async -> Bool {
        for _ in 0..<10_000 { if cond() { return true }; await Task.yield() }
        return cond()
    }
    static func seqs(_ got: Inbox) -> [UInt64] {
        got.messages.compactMap { switch $0 { case .frame(let f): f.seq; case .ack(let a): a.seq; default: nil } }
    }
    /// 답(장 · ack)은 엔진 쪽 읽기 스레드가 받는다 — 보내기는 이미 끝났고 받는 줄만 기다린다(이미 왔으면 곧장).
    static func waitSeqs(_ got: Inbox, _ want: [UInt64]) -> Bool {
        for _ in 0..<200 { if seqs(got) == want { return true }; usleep(10_000) }
        return seqs(got) == want
    }

    /// render — 준비가 열리기 전에는 장이 없고 · 연 뒤의 첫 장이 찬 그림이다 · 기다리는 사이 온 patch 는 그 뒤에 차례대로(그것도 찬 그림).
    @MainActor @Test func theFirstFrameWaitsForThePreparation() async throws {
        let rig = try Rig()
        defer { rig.close() }
        rig.push(rig.render(1))
        let loop = Task { @MainActor in await rig.server.drain() }
        #expect(await Self.until { rig.made.session?.gate != nil }, "준비가 원천을 기다린다")
        let session = try #require(rig.made.session)
        #expect(session.drawn.isEmpty, "준비가 열리기 전에는 그리지 않는다")
        rig.push(.patch(Patch(seq: 2, edits: [Edit(field: "x", value: .bool(true))])))
        session.open()
        #expect(await Self.until { session.gate != nil }, "patch 도 제 준비를 기다린다")
        #expect(session.drawn == ["light+"])
        session.open()
        await loop.value
        #expect(session.drawn == ["light+", "light+"], "장마다 찬 그림")
        #expect(Self.waitSeqs(rig.got, [1, 2]), "장은 차례대로 — render 다음 patch")
    }

    /// 외양 둘을 나란히 — 준비는 그 장의 테마를 받아 그 외양의 그림을 데운다(라이트를 데웠어도 다크 장은 다크를 기다린다) · 각 장은 제 외양의 찬 그림.
    @MainActor @Test func eachAppearanceWarmsItsOwnPicture() async throws {
        let rig = try Rig()
        defer { rig.close() }
        rig.push(rig.render(1, theme: "light"))
        rig.push(rig.render(2, theme: "dark"))
        rig.push(rig.render(3, theme: "light"))
        let loop = Task { @MainActor in await rig.server.drain() }
        #expect(await Self.until { rig.made.session?.gate != nil })
        let session = try #require(rig.made.session)
        session.open()
        #expect(await Self.until { session.gate != nil }, "다크 장은 다크 그림을 기다린다")
        session.open()
        await loop.value
        #expect(session.prepared == ["light", "dark", "light"])
        #expect(session.drawn == ["light+", "dark+", "light+"])
        #expect(Self.waitSeqs(rig.got, [1, 2, 3]))
    }

    /// 토큰 바뀜 · shot · 자기 창 — 셋 다 그리기 전에 준비를 기다린다(patch 로 값이 바뀌어 원천이 다시 비었다).
    @MainActor @Test func tokensShotAndWindowWaitToo() async throws {
        let rig = try Rig()
        defer { rig.close() }
        rig.push(rig.render(1))
        let loop = Task { @MainActor in await rig.server.drain() }
        #expect(await Self.until { rig.made.session?.gate != nil })
        let session = try #require(rig.made.session)
        session.open()
        await loop.value
        let png = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("mucp-prepare-\(getpid())-\(Int.random(in: 0..<99999)).png")
        defer { try? FileManager.default.removeItem(at: png) }
        // 값을 바꿔 원천을 비운 뒤 셋을 차례로 — 첫 넷째 장(patch)이 기다리고, 그 뒤 셋은 데운 그림을 곧장 쓴다. 매번 비우려고 셋 사이에 patch 를 둔다.
        var seq: UInt64 = 1
        for message in [Message.tokensChanged(TokensChanged(seq: 0)), .shot(ShotRequest(seq: 0, path: png.path)),
                        .window(WindowRequest(seq: 0, x: 6000, y: 6000, show: true, w: 4, h: 4))] {
            seq += 1
            session.filled = []   // 원천을 비운다(토큰이 바뀌어 다시 그려야 하는 꼴)
            let drawnBefore = session.drawn.count
            let m: Message = switch message {
            case .tokensChanged: .tokensChanged(TokensChanged(seq: seq))
            case .shot(let s): .shot(ShotRequest(seq: seq, path: s.path))
            case .window(let w): .window(WindowRequest(seq: seq, x: w.x, y: w.y, show: true, w: w.w, h: w.h))
            default: message
            }
            rig.push(m)
            let l = Task { @MainActor in await rig.server.drain() }
            #expect(await Self.until { session.gate != nil }, "\(m.type) — 준비를 기다린다")
            #expect(session.drawn.count == drawnBefore, "\(m.type) — 준비 전엔 그리지 않는다")
            session.open()
            await l.value
            #expect(session.drawn.count > drawnBefore && session.drawn.last == "light+", "\(m.type) — 찬 그림")
        }
        #expect(FileManager.default.fileExists(atPath: png.path), "shot 이 그림을 썼다")
        #expect(Self.waitSeqs(rig.got, [1, 2, 3, 4]))
        rig.server.shutdown()
    }

    /// 준비하는 사이 세션이 닫히면 그 장은 그리지 않고 · 우편함에 남은 render 로 새 세션이 되살아나지 않는다.
    @MainActor @Test func aSessionClosedWhilePreparingStaysClosed() async throws {
        let rig = try Rig()
        defer { rig.close() }
        rig.push(rig.render(1))
        let loop = Task { @MainActor in await rig.server.drain() }
        #expect(await Self.until { rig.made.session?.gate != nil })
        let session = try #require(rig.made.session)
        rig.push(rig.render(2, theme: "dark"))
        rig.server.shutdown()
        await loop.value
        #expect(session.drawn.isEmpty)
        #expect(await Self.until { session.cancelled == 1 }, "닫힘이 준비를 취소했다")
        #expect(rig.made.sessions.count == 1, "남은 render 가 새 세션을 세우지 않았다")
        #expect(rig.server.current == nil && rig.server.renderer == nil)
        #expect(!rig.got.waitClosed(timeout: 0.1) && rig.got.messages.isEmpty, "보낸 것 없음")
    }

    /// 끝나지 않는 준비 — 시한에 취소하고 그때의 값(빈 자리)으로 그린다 · 줄은 다음 우편으로 간다.
    @MainActor @Test func aPreparationThatNeverEndsIsCutAtTheLimit() async throws {
        let limit = HostServer.prepareLimit
        HostServer.prepareLimit = .milliseconds(50)
        defer { HostServer.prepareLimit = limit }
        let rig = try Rig()
        defer { rig.close() }
        rig.push(rig.render(1))
        await rig.server.drain()
        let session = try #require(rig.made.session)
        #expect(session.drawn == ["light-"], "시한을 넘긴 장은 그때의 값 그대로")
        #expect(await Self.until { session.cancelled == 1 }, "시한이 준비를 취소했다")
        #expect(Self.waitSeqs(rig.got, [1]))
    }
}

/// 엔진 쪽에서 받은 것 — 읽기 스레드가 넣고 시험이 읽는다.
final class Inbox: @unchecked Sendable {
    private let lock = NSLock()
    private var _messages: [Message] = []
    private let closed = DispatchSemaphore(value: 0)
    var messages: [Message] { lock.withLock { _messages } }
    func put(_ m: Message) { lock.withLock { _messages.append(m) } }
    func close() { closed.signal() }
    func waitClosed(timeout: Double = 2) -> Bool { closed.wait(timeout: .now() + timeout) == .success }
}
