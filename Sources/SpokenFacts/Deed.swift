import Foundation
import SpokenBase

/// 돈이 움직인 일의 갈래 — 낱말은 자원의 `acts` 가 갖는다.
enum Act: String, Decodable, CaseIterable, Sendable {
    /// 하지 않은 일(「안 샀다 · 포기했다」).
    case idle
    /// 마음만 먹은 일(「고민하다 · 살까 말까 · 사기로 하고」) — 뒤에 움직인 일이 서면 그 일이 뜻을 정하고, 없으면 하지 않은 일이다.
    case waver
    /// 빌려줬다 · 돌려받았다 · 갚았다.
    case lend, regain, repay
    /// 값을 내고 빌렸다(「8만 원에 빌렸다」) · 돈을 빌렸다.
    case rent, borrow
    /// 샀다 · 팔았다 · 값에 넘겼다(「3만 원에 드렸다 · 5만 원에 해 주셨다」) · 깎아 줬다 · 줬다 · 받았다 · 냈다.
    case buy, sell, trade, discount, give, take, pay

    /// 돈이 움직인 일인가.
    var moves: Bool { self != .idle && self != .waver }

    /// 내가 했을 때 돈이 움직인 쪽.
    var mine: SpokenMoney.Direction {
        switch self {
        case .lend, .repay, .rent, .buy, .give, .pay: .outgoing
        case .regain, .borrow, .sell, .trade, .discount, .take: .incoming
        case .idle, .waver: .unknown
        }
    }

    /// 남이 했을 때 돈이 움직인 쪽 — 나와 주고받는 일이 아니면(「형이 저녁값을 냈다」) nil. `toMe` 는 나한테 했다고 말했나(「친구가 나한테 자전거를 5만 원에 팔았다」).
    func theirs(toMe: Bool) -> SpokenMoney.Direction? {
        switch self {
        case .lend, .repay, .give: .incoming
        case .borrow, .trade, .discount: .outgoing
        case .sell, .take, .regain: toMe ? .outgoing : nil
        case .rent, .buy, .pay, .idle, .waver: nil
        }
    }
}

/// 글에 선 일 하나.
struct Deed {
    let act: Act
    let range: Range<Int>
    /// 풀이말의 자리 — 꼴의 끝 글자(「3만 원 친구한테 받」의 받).
    var at: Int { range.upperBound - 1 }
}

/// 글에 선 일들 — 처음 물을 때 한 번 읽는다(금액이 없는 글에서는 묻지 않는다).
final class Deeds {
    private let text: MoneyText
    private lazy var all = Self.read(text)

    init(_ text: MoneyText) { self.text = text }

    /// 앞에서부터. 풀이말이 앞선 갈래의 것이면 그 갈래가 이긴다(「안 샀다」는 산 일이 아니고 「빌려줬다」는 준 일이 아니다) — 앞의 말만 겹친 것(「통장에 고민 없이 100만 원 넣었다」)은 두 일이다.
    private static func read(_ text: MoneyText) -> [Deed] {
        var taken = [Bool](repeating: false, count: text.c.count), out: [Deed] = []
        for row in text.words.acts {
            for r in text.places(row.pattern) where !r.isEmpty && !taken[max(r.lowerBound, text.word(r.upperBound - 1).range.lowerBound)..<r.upperBound].contains(true) {
                out.append(Deed(act: row.act, range: r))
                for i in r { taken[i] = true }
            }
        }
        return out.sorted { $0.at < $1.at }
    }

    /// 그 자리에 풀이말이 선 일들 — 차례대로 선 것을 반씩 갈라 찾는다.
    func said(in area: Range<Int>) -> ArraySlice<Deed> {
        func first(_ i: Int) -> Int {
            var low = 0, high = all.count
            while low < high {
                let mid = (low + high) / 2
                if all[mid].at < i { low = mid + 1 } else { high = mid }
            }
            return low
        }
        return all[first(area.lowerBound)..<first(area.upperBound)]
    }

    /// 그 자리에서 돈이 움직였나.
    func moves(in area: Range<Int>) -> Bool { said(in: area).contains { $0.act.moves } }
}
