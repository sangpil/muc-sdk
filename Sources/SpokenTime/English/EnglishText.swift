import Foundation
import SpokenBase

// 읽는 글 — 말한 글의 소문자 글(따옴표 · 줄표는 곧은 꼴 · 잇따른 빈칸은 한 칸). 토막의 자리는 읽는 글의 글자 번호이고, 말한 글의 자리는 `places` 가 짚는다.
//   읽은 토막 · 따옴표 안 · 견줌은 가림 글자(NUL — 낱말도 빈칸도 아니다)로 덮어 뒤의 꼴이 다시 읽지 않게 한다.
//   꼴은 지은 한 장(`Page`)에서 맞춘다 — 글을 가리기 전까지 다시 짓지 않고, 글 전체에 물은 꼴의 답도 거기 둔다(토막마다 글을 다시 지으면 긴 글이 길이의 제곱으로 느려진다).

struct EnglishText {
    /// 가림 글자.
    static let blank: Character = "\0"

    /// 말한 글의 글자.
    let original: [Character]
    /// 읽는 글의 글자.
    private(set) var work: [Character] = []
    /// 읽는 글의 글자마다 말한 글에서의 자리.
    private var places: [Int] = []
    private var page = Page()

    /// 꼴을 맞추는 글 한 장 — 처음 맞출 때 짓는다.
    private final class Page {
        var text = ""
        /// 글자마다의 UTF-16 자리(끝 자리까지).
        var starts: [Int] = []
        /// 글 전체에서 그 꼴이 처음 맞은 자리.
        var firsts: [String: Range<Int>?] = [:]

        func write(_ work: [Character]) {
            guard starts.isEmpty else { return }
            starts.reserveCapacity(work.count + 1)
            var at = 0
            for c in work { starts.append(at); at += c.utf16.count; text.append(c) }
            starts.append(at)
        }
        func span(_ r: Range<Int>) -> NSRange { NSRange(location: starts[r.lowerBound], length: starts[r.upperBound] - starts[r.lowerBound]) }
        func at(_ r: NSRange) -> Range<Int> {
            let index = { (utf16: Int) in self.starts.end(while: { $0 <= utf16 }) - 1 }
            return index(r.location)..<index(r.location + r.length)
        }
    }

    init(_ sentence: String, words: EnglishWords) {
        original = Array(sentence)
        for (place, c) in original.enumerated() {
            let read = EnglishText.read(c, words)
            if read == " ", work.last == " " { continue }
            work.append(read)
            places.append(place)
        }
        for r in quotes(words.frame) { hide(r) }
    }
    private static func read(_ c: Character, _ words: EnglishWords) -> Character {
        if c.isWhitespace || c == EnglishText.blank { return " " }
        if let straight = words.normalize[String(c)]?.first { return straight }
        let low = c.lowercased()
        return low.count == 1 ? Character(low) : c
    }

    /// 따옴표 안 — 연 따옴표에서 그 따옴표가 멈추는 첫 자리까지. 멈춘 자리가 닫는 따옴표가 아니면(「rock ' roll」) 인용이 아니다.
    private func quotes(_ frame: EnglishWords.Frame) -> [Range<Int>] {
        let stops = Dictionary(grouping: matches(frame.quoteStop)) { work[$0.range.lowerBound] }
        var found: [Range<Int>] = []
        for open in matches(frame.quoteStart).map(\.range.lowerBound) where open >= found.last?.upperBound ?? 0 {
            guard let same = stops[work[open]] else { continue }
            let next = same.end(while: { $0.range.lowerBound <= open })
            if next < same.count, !same[next].groups[0].isEmpty { found.append(open..<same[next].range.upperBound) }
        }
        return found
    }

    var count: Int { work.count }
    var string: String { String(work) }

    func string(_ r: Range<Int>) -> String { String(work[r]) }

    /// 꼴이 맞은 자리(글자 번호)와 묶음 — 앞에서부터 · 겹치지 않게. `in` 이 있으면 그 자리 안에서만(앞 글은 뒤돌아보기에 보인다).
    func matches(_ pattern: String, in window: Range<Int>? = nil) -> [(range: Range<Int>, groups: [String])] {
        guard let regex = Rx.regex(pattern) else { return [] }
        page.write(work)
        let ns = page.text as NSString
        return regex.matches(in: page.text, options: [.withTransparentBounds], range: page.span(window ?? 0..<work.count)).map { m in
            (page.at(m.range), (1..<m.numberOfRanges).map { m.range(at: $0).location == NSNotFound ? "" : ns.substring(with: m.range(at: $0)) })
        }
    }

    /// 글 전체에서 그 꼴이 처음 맞은 자리.
    func first(_ pattern: String) -> Range<Int>? {
        if let known = page.firsts[pattern] { return known }
        page.write(work)
        let found = Rx.regex(pattern)?.firstMatch(in: page.text, range: page.span(0..<work.count)).map { page.at($0.range) }
        page.firsts[pattern] = .some(found)
        return found
    }
    func has(_ pattern: String) -> Bool { first(pattern) != nil }

    mutating func hide(_ r: Range<Int>) {
        page = Page()
        for i in r { work[i] = EnglishText.blank }
    }

    /// 말한 글의 그 자리들 — 나온 차례로 잇는다(때로 읽은 글자만).
    func phrase(_ ranges: [Range<Int>]) -> String {
        ranges.sorted { $0.lowerBound < $1.lowerBound }
            .map { String(original[places[$0.lowerBound]...places[$0.upperBound - 1]]).trimmingCharacters(in: .whitespaces) }
            .joined(separator: " ")
    }
}

extension Array {
    /// 앞쪽만 참인 물음이 처음 거짓이 되는 자리 — 모두 참이면 끝(반씩 좁힌다).
    func end(while isBefore: (Element) -> Bool) -> Int {
        var lo = 0, hi = count
        while lo < hi {
            let mid = (lo + hi) / 2
            if isBefore(self[mid]) { lo = mid + 1 } else { hi = mid }
        }
        return lo
    }
}
