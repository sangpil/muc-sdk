import Foundation
import SpokenBase

/// 문장에서 사람을 읽는 손 — 낱말마다 상대 토씨 · 사람 낱말 · 호칭을 본다.
struct PeopleReader {
    /// 이어 선 사람 낱말을 따라가는 걸음(「사촌 언니 민지랑」) — 더 길게 이어 말하지 않는다.
    private static let chain = 12
    /// 상대 토씨 뒤에서 함께 한 일을 찾는 걸음(「가을이랑 지난주 금요일에 한강 산책했다」).
    private static let clause = 6
    /// 쉼표로 벌인 이름을 거슬러 보는 걸음.
    private static let list = 100

    struct Word {
        let text: String
        /// 바로 뒤에 쉼표가 섰다 — 벌여 놓는 말이다.
        var comma = false
        /// 바로 뒤에서 문장이 끝났다.
        var stop = false
    }

    let said: [Word]
    let words: FactWords
    var p: FactWords.Patterns { words.patterns }
    var w: FactWords.People { words.people }

    init(_ sentence: String, words: FactWords = .shared) {
        self.words = words
        var out: [Word] = [], held = ""
        func close() {
            if !held.isEmpty { out.append(Word(text: held)) }
            held = ""
        }
        let c = Array(sentence.precomposedStringWithCanonicalMapping)
        for (k, ch) in c.enumerated() {
            if Hangul.isWord(ch) { held.append(ch); continue }
            // 따옴표는 이름과 토씨를 가르지 않는다(「'민수'랑」)
            if words.people.quotes.contains(ch) { continue }
            close()
            guard !out.isEmpty else { continue }
            if Sentence.ends(c, k) { out[out.count - 1].stop = true } else if words.people.list.contains(ch) { out[out.count - 1].comma = true }
        }
        close()
        said = out
    }

    /// 말한 차례대로 · 겹치지 않게. `passed` 는 곁의 이름을 부르거나 꾸미기만 해 사람으로 세지 않은 사람 낱말이다(「민호 선배」의 선배).
    func read() -> (names: [String], passed: Set<String>) {
        let (found, passed) = places()
        var seen: Set<String> = []
        return (found.sorted { $0.key < $1.key }.map(\.value).filter { seen.insert($0).inserted }, passed)
    }

    /// 사람이 선 낱말의 자리마다 그 이름.
    func people() -> [Int: String] { places().found }

    private func places() -> (found: [Int: String], passed: Set<String>) {
        var found: [Int: String] = [:], passed: Set<String> = []
        for i in said.indices where !Rx.has(said[i].text, p.notWord) {
            let kin = kin(at: i)
            if let n = named(by: i) {
                found[i - 1] = n
                if let kin { passed.insert(kin.word) }
            } else if let kin {
                if isAside(i, kin) { passed.insert(kin.word) } else { found[i] = whole(i, kin.word) }
            } else if let n = related(i) {
                found[i] = n
                for (j, n) in listed(before: i) { found[j] = n }
            } else if let n = owner(i) ?? guest(i) ?? doer(i) ?? titled(i) ?? named(as: i) ?? given(i) { found[i] = n }
        }
        found.merge(rows(found)) { own, _ in own }
        return (found, passed)
    }

    // ── 낱말 하나

    static func trimmed(_ word: String) -> String { word.trimmingCharacters(in: .punctuationCharacters) }

    /// 상대 토씨를 뗀 말 — 토씨가 없으면 `with` 가 nil. 「들」은 토씨가 섰거나 떼면 사람 낱말일 때만 뗀다(「아들」은 그대로다).
    static func split(_ word: String, _ w: FactWords.People) -> (base: String, with: String?) {
        // 「이랑」은 받침 뒤에만 붙는다 — 「아이랑」은 아이 + 랑이다
        func cut(_ x: String) -> (String, String)? {
            w.with.first { with in
                let rest = x.dropLast(with.count)
                return x.hasSuffix(with) && (rest.last.map { !with.hasPrefix(w.calling) || Hangul.hasFinal($0) } ?? false)
            }.map { (single(String(x.dropLast($0.count)), w, always: true), $0) }
        }
        if let (base, with) = cut(word) { return (base, with) }
        if let tail = w.after.first(where: { word.hasSuffix($0) && word.count > $0.count + 1 }), let (base, with) = cut(String(word.dropLast(tail.count))) { return (base, with) }
        return (single(word, w, always: false), nil)
    }

    static func single(_ x: String, _ w: FactWords.People, always: Bool) -> String {
        guard !isListed(x, w), x.hasSuffix(w.plural), x.count > 1 else { return x }
        let one = String(x.dropLast())
        return always || isKin(one, w) ? one : x
    }

    /// 「…님」으로 부르는 말(「팀장님 · 담임쌤」) — 「님」 홀로와 사람을 짚지 않는 말(「손님」) · 이름에 붙인 것(「민수님」)은 아니다.
    private static func isHonored(_ x: String, _ w: FactWords.People) -> Bool { x.count > 1 && endsHonored(x, w) && !w.notPerson.contains(x) && !isGivenName(String(x.dropLast()), w) }
    private static func endsHonored(_ x: String, _ w: FactWords.People) -> Bool { x.last.map(w.honorific.contains) ?? false }

    private func isKin(_ x: String) -> Bool { Self.isKin(x, w) }
    static func isKin(_ x: String, _ w: FactWords.People) -> Bool { isListed(x, w) || isHonored(x, w) }

    /// 목록의 사람 낱말인가 — 앞말을 붙인 것(「큰이모」)까지.
    private static func isListed(_ x: String, _ w: FactWords.People) -> Bool { w.kin.contains(core(x, w)) }

    /// 앞말을 뗀 사람 낱말(「막내딸」 → 「딸」) — 떼어서 사람 낱말이 아니면 그대로다.
    private static func core(_ x: String, _ w: FactWords.People) -> String {
        if w.kin.contains(x) { return x }
        return w.kinHeads.lazy.filter(x.hasPrefix).map { String(x.dropFirst($0.count)) }.first(where: w.kin.contains) ?? x
    }

    /// 사람 낱말 — `marked` 는 상대 토씨나 임자 · 부림 토씨가 붙었나.
    func kin(at i: Int) -> (word: String, marked: Bool)? {
        let text = said[i].text
        let (base, with) = Self.split(text, w)
        if isKin(base) { return (base, with != nil) }
        guard with == nil else {
            // 「언니네랑」
            let one = String(base.dropLast())
            return base.hasSuffix(w.household) && isKin(one) ? (one, true) : nil
        }
        for tail in w.case where text.hasSuffix(tail) && text.count > tail.count {
            let one = Self.single(String(text.dropLast(tail.count)), w, always: false)
            if isKin(one), !w.bareKinOnly.contains(one) { return (one, true) }
        }
        return nil
    }

    /// 앞 이름을 부르는 호칭(「수빈 언니」 · 「지훈 선배님」).
    private func isTitle(_ x: String) -> Bool { Self.isTitle(x, w) }
    private static func isTitle(_ x: String, _ w: FactWords.People) -> Bool {
        w.titles.contains(x) || endsHonored(x, w) && (x.count <= 2 || w.titles.contains(String(x.dropLast())))
    }

    /// 홀로 선 「씨 · 님」이면 앞말이 이름인 것이 뚜렷한가 — 임자 · 부림 토씨가 붙은 것(「씨가」)은 씨앗과 꼴이 같아 뚜렷하지 않다. 「씨 · 님」이 아니면 nil.
    private func titleAlone(_ i: Int) -> Bool? {
        let text = said[i].text, alone = [w.mister, String(w.honorific.prefix(1))]
        if alone.contains(Self.split(text, w).base) { return true }
        return Rx.has(text, p.titleIs) || w.case.contains { text.hasSuffix($0) && alone.contains(String(text.dropLast($0.count))) } ? false : nil
    }

    /// 이름에 붙여 쓴 호칭을 뗀 말(「민수씨 · 수빈언니 · 지훈이형」) — 호칭이 없으면 nil.
    static func untitled(_ x: String, _ w: FactWords.People) -> String? {
        if x.hasSuffix(w.elder), isGivenName(String(x.dropLast()), w) { return String(x.dropLast()) }
        return w.attached.first { x.hasSuffix($0) && x.count >= $0.count + 2 }.map { called(String(x.dropLast($0.count)), w) }
    }

    /// 이름의 꼴 — 한글 둘에서 넷 · 이름이 아닌 낱말 목록 밖.
    private func isName(_ x: String) -> Bool { Rx.has(x, p.hangulName) && ![w.notName, w.notPerson, w.modifiers, w.kin].contains { $0.contains(x) } }

    /// 성과 이름을 다 부른 꼴 — 세 글자이고 성씨로 열린다.
    private func isFullName(_ x: String) -> Bool { isName(x) && x.count == 3 && x.first.map(w.surnames.contains) ?? false }

    /// 성씨 · 끝 글자까지 이름다운 것 — 토씨가 사람을 가리키지 않는 자리에서만 본다.
    func isLikelyName(_ x: String) -> Bool { !w.actions.contains(x) && looksLikeName(x) }

    /// 호칭이 붙었으면 이름인 것 — 낱말이기도 한 이름(「철수 오빠 · 지원 언니」)까지 든다.
    func isTitledName(_ x: String) -> Bool { isLikelyName(x) || w.namesToo.contains(x) }

    /// 일 이름(「지연 · 지원」)까지 아울러 이름다운 것.
    private func looksLikeName(_ x: String) -> Bool {
        guard isName(x), let first = x.first, let last = x.last, w.nameEnds.contains(last), !Rx.has(x, p.notGiven) else { return false }
        if x.count == 3, !w.surnames.contains(first) { return false }
        if x.count == 4, !w.longSurnames.contains(String(x.prefix(2))) { return false }
        // 「오늘은 · 하루만」 — 이름이 아닌 낱말에 붙은 토씨. 「은」은 받침 뒤에만 붙는데 이름에서는 그 받침이 ㄴ · ㅇ 이다(「정은 · 선은」)
        let base = String(x.dropLast()), tail = String(last)
        if w.after.contains(tail) || tail == w.calling, w.notName.contains(base) || w.kin.contains(base) { return false }
        return tail != w.after.first || Hangul.final(x[x.index(x.endIndex, offsetBy: -2)]).map { [0, 4, 21].contains($0) } ?? true
    }

    /// 받침 뒤에 붙는 「이」를 뗀다(「지훈이」 → 「지훈」) — 받침 없는 글자 뒤의 「이」는 이름의 글자다(「김유이」).
    static func called(_ x: String, _ w: FactWords.People) -> String {
        x.count >= 3 && x.hasSuffix(w.calling) && Hangul.hasFinal(x[x.index(x.endIndex, offsetBy: -2)]) ? String(x.dropLast()) : x
    }

    // ── 이름이 서는 자리

    /// 띄어 쓴 호칭이 부르는 바로 앞의 이름(「민수 씨 · 수빈 언니」) — `i` 는 호칭의 자리다.
    private func named(by i: Int) -> String? {
        if let sure = titleAlone(i) { return nameBefore(i, sure: sure) }
        // 「진호 대리랑 · 희영 과장님이」 — 직함 앞의 흔한 이름
        if i > 0, goesOn(i - 1), isRank(said[i].text) {
            let n = Self.called(said[i - 1].text, w)
            if Self.isGivenName(n, w) || Self.hasGivenName(n, w) { return n }
        }
        guard let kin = kin(at: i), isTitle(kin.word) else { return nil }
        return nameBefore(i, sure: false)
    }

    /// 직함인가(「대리랑 · 과장님이」) — 토씨와 「님」은 뗀다.
    private func isRank(_ text: String) -> Bool {
        let base = Self.split(text, w).base
        return ([base] + w.case.filter(base.hasSuffix).map { String(base.dropLast($0.count)) }).contains {
            let post = Self.endsHonored($0, w) ? String($0.dropLast()) : $0
            return w.ranks.contains(post) || w.posts.contains(post)
        }
    }

    /// 호칭 바로 앞의 이름. 호칭인 것이 뚜렷하면(`sure`) 이름의 꼴만 본다.
    private func nameBefore(_ i: Int, sure: Bool) -> String? {
        guard i > 0, goesOn(i - 1) else { return nil }
        let (base, with) = Self.split(said[i - 1].text, w)
        // 성까지 부른 이름은 뒤에 「이」를 붙이지 않는다(「김윤이 씨」) · 「씨」가 뒤에 서면 끝 글자를 가리지 않는다(「한보검 씨가」)
        let mister = titleAlone(i) != nil, n = mister && isFullName(base) ? base : Self.called(base, w)
        guard with == nil else { return nil }
        if w.notName.contains(base) { return sure && isCalled(base, by: i) ? base : nil }
        return (sure ? isName(n) : isTitledName(n) || mister && isFullName(n)) ? n : nil
    }

    /// 「장미 씨와 통화했다」 — 이름이 아닌 낱말도 「씨」로 부르고 사람과 하는 일이 바로 뒤에 서면 이름이다(「장미 씨와 흙」은 씨앗이다). `i` 는 「씨 + 토씨」가 선 자리다.
    private func isCalled(_ x: String, by i: Int) -> Bool { Rx.has(x, p.hangulName) && goesOn(i) && Rx.has(said[i + 1].text, p.social) }

    /// 상대 토씨가 붙은 이름(「지훈이랑」).
    private func related(_ i: Int) -> String? {
        let (base, with) = Self.split(said[i].text, w)
        guard let with, isName(base), !Rx.has(base + with, p.notWord), !Rx.has(base + with, p.comeVerb) else { return nil }
        // 「떡볶이랑 · 고양이랑」
        if with.hasPrefix(w.calling), w.notName.contains(base + w.calling) { return nil }
        // 「케이크 하나랑」은 수다 — 앞말이 토씨나 때로 끊겼을 때만 이름이다
        if base == w.oneOrName, i > 0, goesOn(i - 1), !Rx.has(said[i - 1].text, p.loneLead) { return nil }
        let home = String(base.dropLast())
        // 「수진이네랑」
        if base.count >= 3, base.hasSuffix(w.household), isLikelyName(Self.called(home, w)) { return Self.called(home, w) }
        let n = Self.untitled(base, w).flatMap { base.hasSuffix(w.mister) || isTitledName($0) ? $0 : nil } ?? Self.called(base, w)
        if with == w.doing {
            // 「결혼하고 · 운동하고」는 풀이말이다
            guard isLikelyName(n), i + 1 >= said.count || !Rx.has(said[i + 1].text, p.doingNext) else { return nil }
        } else if w.joining.contains(with) {
            let next = i + 1 < said.count ? said[i + 1].text : ""
            // 일 이름이기도 한 이름(「지연과 점심을 먹었다」)은 사람과 하는 일이 바로 뒤에 설 때만이다
            if w.actions.contains(n) { return looksLikeName(n) && Rx.has(next, p.social) ? n : nil }
            // 「시작과 같은 · 도출과 다른」 — 견주는 말 앞은 사물이 흔하다
            guard isLikelyName(n) || !Rx.has(next, p.alike) else { return nil }
        } else if with.hasSuffix(w.beside), Self.person(base, w) == nil, !Self.hasGivenName(n, w), !w.namesToo.contains(n), !isKnown(i) {
            // 「신라면이랑 참치캔 · 김치랑 밥」 — 흔한 이름이 아니면 사람이라는 근거가 곁에 있을 때만이다
            return nil
        }
        return isName(n) || base.hasSuffix(w.mister) && isCalled(n, by: i) ? n : nil
    }

    /// 사람이라는 근거가 곁에 있는가 — 바로 앞에서 사람을 말했거나(「친구 마이클이랑 · 지민이 태형이 정국이랑」) 바로 뒤나 그 마디 안에 사람과 하는 일이 선다(「까망이랑 놀았다 · 가을이랑 한강 산책했다」).
    private func isKnown(_ i: Int) -> Bool {
        // 「다현 채령 류진이랑」 — 맨 이름꼴을 건너 뚜렷한 사람까지 거슬러 본다
        var j = i - 1
        while j > 0, goesOn(j), j > i - Self.clause, Self.person(said[j].text, w) == nil, isLikelyName(said[j].text) { j -= 1 }
        if j >= 0, !said[j].stop, Self.person(said[j].text, w) != nil { return true }
        j = i
        while goesOn(j), j < i + Self.clause {
            j += 1
            if Rx.has(said[j].text, j == i + 1 ? p.social : p.mingle) { return true }
            if Rx.has(said[j].text, p.closes) { return false }
        }
        return false
    }

    /// 「가은, 재윤, 시후랑」 — 상대 토씨가 붙은 이름 앞에 쉼표로 벌여 놓은 이름들(둘부터 — 하나는 이름인지 알 수 없다: 「맑음, 지훈이랑」).
    private func listed(before i: Int) -> [(Int, String)] {
        var out: [(Int, String)] = [], n = 0, j = i - 1
        while j >= 0, n < Self.list, said[j].comma, !said[j].stop {
            let word = Self.called(said[j].text, w)
            if isLikelyName(word) { out.append((j, word)) } else if !isKin(said[j].text) { break }
            (n, j) = (n + 1, j - 1)
        }
        return n >= 2 ? out : []
    }

    /// 「이」를 붙여 부른 이름에 토씨가 붙은 것(「지훈이가 · 수진이는」) — 받침으로 끝난 이름씨에는 이 꼴이 서지 않는다.
    private func doer(_ i: Int) -> String? {
        let text = said[i].text
        guard let tail = w.caseOpen.first(where: text.hasSuffix) else { return nil }
        let called = String(text.dropLast(tail.count)), n = String(called.dropLast())
        guard called.hasSuffix(w.calling), !w.notName.contains(called), n.count >= 2, n.last.map(Hangul.hasFinal) ?? false else { return nil }
        return isLikelyName(n) || w.namesToo.contains(n) ? n : nil
    }

    /// 붙여 쓴 호칭으로 부른 이름(「민수씨가 왔다 · 수빈언니 만났다」).
    private func titled(_ i: Int) -> String? {
        let text = said[i].text
        return ([text] + w.case.filter(text.hasSuffix).map { String(text.dropLast($0.count)) })
            .lazy.compactMap { Self.untitled($0, w) }.first(where: isTitledName)
    }

    /// 풀이말로 댄 이름 — 「상대는 서연이다」. 받침 없는 이름(「민지다」)은 풀이말(「강하다」)과 꼴이 같아 읽지 않는다.
    private func named(as i: Int) -> String? {
        guard i > 0, goesOn(i - 1), Rx.has(said[i - 1].text, p.role), let n = Rx.groups(said[i].text, p.roleIs)?.first else { return nil }
        return isLikelyName(n) ? n : nil
    }

    /// 임자 이름 — 「채윤이 생일」 · 「하윤이네 집들이」.
    private func owner(_ i: Int) -> String? {
        guard goesOn(i) else { return nil }
        let next = said[i + 1].text, event = Rx.has(next, p.ownEvent)
        var x = said[i].text
        if x.hasSuffix(w.household), event || Rx.has(next, p.home) { x.removeLast() }
        else if !event || !x.hasSuffix(w.calling) { return nil }
        if x.hasSuffix(w.calling) {
            x.removeLast()
            guard x.last.map(Hangul.hasFinal) ?? false else { return nil }
        }
        return isLikelyName(x) ? x : nil
    }

    /// 곁의 사람을 꾸미기만 하는 사람 낱말인가 — 「조카 민지랑」 · 「동기 민수 결혼식」의 조카 · 동기, 「사촌 언니」의 언니, 「아빠 친구」의 아빠.
    private func isAside(_ i: Int, _ kin: (word: String, marked: Bool)) -> Bool {
        if !kin.marked, leadsToName(i, kin.word) { return true }
        if !kin.marked, goesOn(i), let next = self.kin(at: i + 1), isCompany(next.word) { return !isInRow(i) }
        guard i > 0, goesOn(i - 1), !isCompany(kin.word), let front = self.kin(at: i - 1) else { return false }
        return !front.marked && isCompany(front.word)
    }

    /// 앞에서부터 벌여 말한 사람 낱말인가(「고모 고모부 사촌」의 고모부) — 「아빠 친구」의 아빠는 아니다.
    private func isInRow(_ i: Int) -> Bool {
        guard i > 0, goesOn(i - 1), let front = kin(at: i - 1) else { return false }
        return !front.marked && !isCompany(front.word)
    }

    /// 다른 사람 낱말과 이어 서면 저 하나가 사람인 말인가(「사촌 언니 · 아빠 친구」).
    private func isCompany(_ x: String) -> Bool { w.aside.contains(Self.core(x, w)) }

    /// 사람 낱말들 바로 뒤에 이름이 서는가(「사촌 언니 민지랑」).
    private func leadsToName(_ i: Int, _ word: String) -> Bool {
        var word = word
        for i in i..<(i + Self.chain) {
            guard w.introducers.contains(Self.core(word, w)), goesOn(i) else { return false }
            guard let next = kin(at: i + 1) else {
                return (related(i + 1) ?? owner(i + 1) ?? guest(i + 1) ?? doer(i + 1) ?? titled(i + 1) ?? given(i + 1)) != nil || i + 2 < said.count && named(by: i + 2) != nil
            }
            if next.marked { return false }
            word = next.word
        }
        return false
    }

    /// 사람 낱말 뒤의 토씨 없는 이름(「친구 민수 만났다」 · 「동기 영준 결혼식」).
    private func guest(_ i: Int) -> String? {
        guard i > 0, goesOn(i - 1), let front = kin(at: i - 1), !front.marked else { return nil }
        let text = said[i].text, n = Self.called(text, w)
        if w.introducers.contains(Self.core(front.word, w)), Self.isGivenName(n, w) || Self.hasGivenName(n, w) || n != text && w.namesToo.contains(n) { return n }
        // 「친구 유리까지」
        if w.introducers.contains(Self.core(front.word, w)), let n = w.case.lazy.filter(text.hasSuffix).map({ String(text.dropLast($0.count)) }).first(where: w.namesToo.contains) { return n }
        return goesOn(i) && Rx.has(said[i + 1].text, p.ownEvent) && isLikelyName(text) ? text : nil
    }

    /// 띄어 쓴 사람 낱말(「남자 친구」 → 「남자친구」).
    private func whole(_ i: Int, _ word: String) -> String {
        guard i > 0, goesOn(i - 1), !said[i].text.hasPrefix(word + w.plural), w.kin.contains(said[i - 1].text + word) else { return word }
        return said[i - 1].text + word
    }

    /// 다음 낱말로 쉼 없이 이어지는가.
    func goesOn(_ i: Int) -> Bool { i + 1 < said.count && !said[i].comma && !said[i].stop }

    // ── 모델이 낸 이름

    /// 규칙의 이름과 같은 꼴로 — 뒤의 호칭 · 조사 · 「씨」 · 「이」를 뗀다. 사람 낱말 자체(「이모」 · 「팀장님」)는 그대로다.
    static func clean(_ name: String) -> String {
        let w = FactWords.shared.people
        var parts = name.precomposedStringWithCanonicalMapping.split(whereSeparator: \.isWhitespace).map { trimmed(String($0)) }.filter { !$0.isEmpty }
        // 띄어 쓴 사람 낱말(「남자 친구 · 큰 이모」)은 한 낱말이다
        let joined = split(parts.joined(), w).base
        if isListed(joined, w) { return joined }
        while parts.count > 1, let last = parts.last, isTitle(split(last, w).base, w) { parts.removeLast() }
        guard !parts.isEmpty else { return "" }
        let x = split(parts.joined(separator: " "), w).base
        if isListed(x, w) || endsHonored(x, w) { return x }
        if x.count >= 3, x.hasSuffix(w.mister) { return String(x.dropLast()) }
        return Rx.has(x, FactWords.shared.patterns.hangulName) && !w.notName.contains(x) ? called(x, w) : x
    }

    /// 모델이 낸 이름을 규칙의 이름에 맞댄다 — 겹치면 규칙의 이름, 글에 선 사람 낱말이면 그 낱말(모델의 「이모」 ⟂ 글의 「이모처럼」), 아니면 nil(모델은 사물 · 곳을 사람으로 내기도 한다).
    /// 글에 없는 말이 섞였으면 글에 선 사람 낱말만 남긴다.
    func own(_ name: String, among read: (names: [String], passed: Set<String>)) -> String? {
        if name.isEmpty { return nil }
        if let n = read.names.first(where: { $0.contains(name) || name.contains($0) }) { return n }
        let parts = name.split(separator: " ").map(String.init), kin = parts.filter { isKin($0) && !read.passed.contains($0) && stands($0) }
        return kin.isEmpty ? nil : parts.allSatisfy(stands) ? name : kin.joined(separator: " ")
    }

    /// 글에 그 낱말이 섰나 — 홀로거나 토씨가 붙은 것(「이모티콘」의 이모는 아니다).
    private func stands(_ part: String) -> Bool { said.contains { $0.text.hasPrefix(part) && Rx.has(String($0.text.dropFirst(part.count)), p.kinTail) } }
}
