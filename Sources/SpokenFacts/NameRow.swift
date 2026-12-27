import Foundation
import SpokenBase

// 쉼표로 벌여 부른 이름(「민재, 여울이, 지훈이한테」) — 마지막 이름에 붙은 토씨는 앞 이름들의 것이기도 하다.

extension PeopleReader {
    /// 「이」를 붙여 부른 이름(「지훈이 · 여울이」) — 이름으로 아는 말에 붙은 것만이다(「사진이」는 아니다).
    static func isCalledName(_ word: String, _ w: FactWords.People) -> Bool {
        let stem = called(word, w)
        return stem != word && (isGivenName(stem, w) || w.namesToo.contains(stem))
    }
}

/// 일을 한 사람을 거슬러 찾으며 모은 벌인 이름 — `at` 은 일 앞 낱말 가운데 건너뛸 자리다.
/// `isEither` 는 이름 둘만 벌였고 「씩」이 없어 앞 이름이 한 일인지 갈리는 것이다(「여울이, 지훈이한테 만 원 줬다」).
struct NameRows { var at: Set<Int> = [], isEither = false, end = 0 }

extension DoerReader {
    /// `before[k]` 가 상대나 함께한 이의 토씨를 단 낱말이면, 그 앞에 벌여 그 토씨를 함께 갖는 「이」 이름을 모은다 — 임자가 아니라 받거나 함께한 사람이다.
    /// `i` 는 임자를 찾는 자리다.
    func gather(_ rows: inout NameRows, at k: Int, of before: [SpokenWord], until i: Int) {
        // 이미 읽은 줄 안의 낱말은 다시 읽지 않는다
        guard k >= rows.end, let holder = tail(before[k].text) else { return }
        // 「민재, 여울이, 지훈이 셋한테」의 지훈이는 수 앞에 그대로 서고, 「민재랑 지훈이 둘한테」의 민재는 랑으로 이어진다
        let row = before.row(from: k + 1, step: 1, most: before.count, joins: holder.count != nil, links: { holder.count != nil && isJoined($0) }, takes: isMember)
        rows.end = k + 1 + row.count
        // 「김민준이 셋한테」 — 부른 이름과 수가 다르면 그 이름은 셋 가운데 하나가 아니다
        if let n = holder.count, n != row.count { return }
        let called = row.filter { PeopleReader.isCalledName(before[$0].text, text.words.people) }
        guard !called.isEmpty else { return }
        let isPair = row.count == 1 && holder.count == nil
        // 「씩」은 그 줄과 바로 뒤에서만 본다 — 뒤에 딴 일이 섰으면 그 일의 것이다(「지훈이한테 만 원 줬어, 엄마는 2만 원씩 보냈어」)
        let after = i..<max(i, text.sentence(i).upperBound), isLast = deeds.said(in: after).count <= 1
        let near = text[before[k].range.lowerBound..<i] + (isLast ? String(text[after].prefix(MoneyText.reach)) : "")
        let isEach = isPair && Rx.has(near, p.apiece)
        rows.at.formUnion(called)
        // 「여울이, 엄마한테 만 원 줬다」의 여울이는 임자가 아니라 갈리지 않는다. 말을 끝내고 이어 한 말의 돈은 그 줄의 것이 아니다(「… 지훈이한테 연락했어, 커피값 5만 원 냈어」)
        if isPair, holder != .kin, !isEach, !Rx.has(text[before[k].range.upperBound..<i], p.clauseDone) { rows.isEither = true }
    }

    private enum Holder: Equatable {
        case name, kin, count(Int)

        var count: Int? { if case .count(let n) = self { n } else { nil } }
    }

    /// 상대나 함께한 이의 토씨가 붙은 낱말 — 누구에게 붙었나. 그런 낱말이 아니면 nil.
    private func tail(_ word: String) -> Holder? {
        let people = text.words.people
        let (base, with) = PeopleReader.split(word, people)
        guard with != nil else { return nil }
        if let n = NumberWords.shared.native(base) { return .count(n) }
        if PeopleReader.isKin(base, people) { return .kin }
        let n = PeopleReader.called(base, people)
        return people.namesToo.contains(n) || PeopleReader.isGivenName(n, people) ? .name : nil
    }

    /// 「랑 · 하고 · 와 · 과」로 뒤의 이름과 이어지나.
    private func isJoined(_ word: String) -> Bool {
        let people = text.words.people
        return PeopleReader.split(word, people).with.map { with in with.hasSuffix(people.beside) || people.joining.contains(where: with.hasSuffix) } ?? false
    }

    /// 벌여 부른 줄에 설 수 있는 낱말 — 사람 낱말이나 이름의 꼴이다. 임자 · 부림 토씨가 붙은 말(「엄마가, 아빠한테」)은 벌인 것이 아니다.
    private func isMember(_ word: String) -> Bool {
        let people = text.words.people
        if PeopleReader.isCalledName(word, people) || tail(word) != nil { return true }
        if PeopleReader.subjectWord(word, people) != nil { return false }
        return PeopleReader.isKin(word, people) || Rx.has(word, p.hangulName) && ![people.notName, people.notPerson, people.modifiers].contains { $0.contains(word) }
    }
}
