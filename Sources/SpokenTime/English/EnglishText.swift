import Foundation
import SpokenBase

// 읽는 글 — 말한 글과 글자 수가 같은 소문자 글(따옴표 · 줄표는 곧은 꼴). 토막의 자리는 글자 번호라 말한 글의 같은 자리를 짚는다.
//   읽은 토막 · 따옴표 안 · 견줌은 가림 글자(NUL — 낱말도 빈칸도 아니다)로 덮어 뒤의 꼴이 다시 읽지 않게 한다.

struct EnglishText {
    /// 가림 글자.
    static let blank: Character = "\0"

    /// 말한 글의 글자.
    let original: [Character]
    /// 읽는 글의 글자(글자 수는 `original` 과 같다).
    private(set) var work: [Character]

    init(_ sentence: String, words: EnglishWords) {
        original = Array(sentence)
        work = original.map { c in
            if c.isWhitespace || c == EnglishText.blank { return " " }
            if let straight = words.normalize[String(c)]?.first { return straight }
            let low = c.lowercased()
            return low.count == 1 ? Character(low) : c
        }
    }

    var count: Int { work.count }
    var string: String { String(work) }

    func string(_ r: Range<Int>) -> String { String(work[r]) }

    /// 꼴이 맞은 자리(글자 번호)와 묶음 — 앞에서부터 · 겹치지 않게. `in` 이 있으면 그 자리 안에서만(앞 글은 뒤돌아보기에 보인다).
    func matches(_ pattern: String, in window: Range<Int>? = nil) -> [(range: Range<Int>, groups: [String])] {
        guard let regex = Rx.regex(pattern) else { return [] }
        var starts: [Int] = [], at = 0
        starts.reserveCapacity(work.count + 1)
        var text = ""
        for c in work { starts.append(at); at += c.utf16.count; text.append(c) }
        starts.append(at)
        let ns = text as NSString
        let index = { (utf16: Int) -> Int in
            var lo = 0, hi = starts.count - 1
            while lo < hi { let mid = (lo + hi + 1) / 2; if starts[mid] <= utf16 { lo = mid } else { hi = mid - 1 } }
            return lo
        }
        let w = window ?? 0..<work.count
        let span = NSRange(location: starts[w.lowerBound], length: starts[w.upperBound] - starts[w.lowerBound])
        return regex.matches(in: text, options: [.withTransparentBounds], range: span).map { m in
            (index(m.range.location)..<index(m.range.location + m.range.length),
             (1..<m.numberOfRanges).map { m.range(at: $0).location == NSNotFound ? "" : ns.substring(with: m.range(at: $0)) })
        }
    }

    func has(_ pattern: String, in window: Range<Int>? = nil) -> Bool { !matches(pattern, in: window).isEmpty }

    mutating func hide(_ r: Range<Int>) {
        for i in r { work[i] = EnglishText.blank }
    }

    /// 말한 글의 그 자리들 — 나온 차례로 잇는다(때로 읽은 글자만).
    func phrase(_ ranges: [Range<Int>]) -> String {
        ranges.sorted { $0.lowerBound < $1.lowerBound }
            .map { String(original[$0]).trimmingCharacters(in: .whitespaces) }
            .joined(separator: " ")
    }
}
