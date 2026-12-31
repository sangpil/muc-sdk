import Foundation
import SpokenBase

/// 낱말 하나만 보고 사람을 가리는 손 — 돈을 준 사람과 벌여 말한 이름을 같은 눈으로 본다.
extension PeopleReader {
    /// 수를 말한 이름들을 거슬러 보는 걸음.
    private static let most = 10
    /// 상대 토씨 뒤에서 함께 한 일을 찾는 걸음(「가을이랑 지난주 금요일에 한강 산책했다」).
    private static let clause = 6

    /// 흔한 이름인가(「민지 · 김민지」) — 토씨나 호칭이 없어도 사람인 것이 뚜렷하다. 보통 낱말에 뒤끝이 붙은 말(「현재형 · 공유하는」)과 꼴이 같은 이름(「김지형」)은 뚜렷하지 않다.
    static func isGivenName(_ x: String, _ w: FactWords.People) -> Bool {
        x.count == 2 ? !w.notName.contains(x) && isGiven(x[...], w) : hasGivenName(x, w) && !(x.last.map(w.wordEnds.contains) ?? true)
    }

    /// 성에 흔한 이름을 이은 꼴인가(「김민지 · 김지혜 · 김지형」) — 사람인 것이 뚜렷한 자리(「김지형이랑」)에서 본다.
    /// `marked` 는 사람을 가리키는 토씨나 「이」가 바로 붙었나(「이정은이랑 · 이지은이 줬다」).
    static func hasGivenName(_ x: String, _ w: FactWords.People, marked: Bool = false) -> Bool {
        guard x.count == 3, x.first.map(w.surnames.contains) ?? false, !w.notName.contains(x), !w.namesToo.contains(x) else { return false }
        // 「변경은 · 고정은」 — 받침 뒤의 「은」은 토씨이기 쉽다
        if !marked, w.after.first.map(x.hasSuffix) ?? false, x.dropLast().last.map(Hangul.hasFinal) ?? false { return false }
        return isSurnamed(x.dropFirst(), w)
    }

    /// 성 뒤에 서면 이름인 말인가 — 흔한 이름이거나 낱말이기도 한 이름(「지수 · 현미」)이다.
    private static func isSurnamed(_ x: Substring, _ w: FactWords.People) -> Bool { isGiven(x, w) || w.namesToo.contains(String(x)) || w.surnamedOnly.contains(String(x)) }

    private static func isGiven(_ x: Substring, _ w: FactWords.People) -> Bool { x.first.flatMap { w.givenNames[String($0)] }.map { $0.contains(x.last ?? " ") } ?? false }

    /// 성에 직함을 붙인 말인가(「김대리 · 박과장」).
    static func isRanked(_ x: String, _ w: FactWords.People) -> Bool {
        x.count == 3 && x.first.map(w.surnames.contains) ?? false && w.ranks.contains(String(x.dropFirst())) && !w.notPerson.contains(x)
    }

    /// 토씨를 뗀 말이 대는 사람 — 사람 낱말 · 흔한 이름 · 직함 · 호칭을 붙인 이름. 사람인 것이 뚜렷하지 않으면 nil.
    static func personWord(_ base: String, _ w: FactWords.People) -> String? {
        let one = single(base, w, always: false), n = called(base, w)
        if isKin(one, w), !w.bareKinOnly.contains(one) { return one }
        // 「지은이가」 — 「이」를 붙여 불렀으면 낱말이기도 한 이름도 이름이다
        if isGivenName(n, w) || n != base && (w.namesToo.contains(n) || hasGivenName(n, w, marked: true)) { return n }
        if w.ranks.contains(one) || isRanked(one, w) { return one }
        return untitled(base, w).flatMap { isGivenName($0, w) || hasGivenName($0, w) ? $0 : nil }
    }

    /// 임자로 선 사람(「엄마가 · 지훈이가 · 민수는」) — 집으로 부른 것(「이모네가 · 지현이네는」)도 그 사람이다.
    static func subjectWord(_ word: String, _ w: FactWords.People) -> String? {
        // 「사원가 3만 원」 — 받침 뒤의 「가 · 는」은 토씨가 아니다
        func isTail(_ tail: String) -> Bool { word.hasSuffix(tail) && word.count > tail.count && !(w.caseOpen.prefix(2).contains(tail) && Hangul.hasFinal(word.dropLast().last ?? " ")) }
        return w.subjectMarks.lazy.filter(isTail).compactMap { (tail) -> String? in
            let base = String(word.dropLast(tail.count))
            return personWord(base, w) ?? (base.hasSuffix(w.household) ? personWord(String(base.dropLast()), w) : nil)
        }.first ?? fullName(word, w)
    }

    /// 성까지 부르고 임자 토씨를 붙인 이름(「이지은이 · 최태형은 · 김보라가」) — 끝 글자가 토씨나 풀이말의 끝과 꼴이 같아도 이름이다.
    /// 「이」를 붙여 부른 이름(「이재민이가」)은 낱말과 꼴이 같아도 이름이다 — 낱말에는 이 꼴이 서지 않는다.
    private static func fullName(_ word: String, _ w: FactWords.People) -> String? {
        let x = String(word.dropLast()), isClosed = x.last.map(Hangul.hasFinal) ?? false, isOpenTail = w.caseOpen.first.map(word.hasSuffix) ?? false
        if isOpenTail, called(x, w) != x, isFullName(called(x, w), w) { return called(x, w) }
        guard [w.calling, w.after.first ?? ""].contains(where: word.hasSuffix) && isClosed || isOpenTail && !isClosed else { return nil }
        return hasGivenName(x, w, marked: true) ? x : nil
    }

    /// 낱말 목록을 보지 않고 성에 흔한 이름을 이은 꼴인가(「이재민 · 배수지」).
    static func isFullName(_ x: String, _ w: FactWords.People) -> Bool {
        x.count == 3 && x.first.map(w.surnames.contains) ?? false && isSurnamed(x.dropFirst(), w)
    }

    /// 낱말이기도 한 이름에 임자 토씨가 붙었나(「지수가 · 진수는」).
    static func isNamedToo(_ word: String, _ w: FactWords.People) -> Bool { w.subjectMarks.contains { word.hasSuffix($0) && w.namesToo.contains(String(word.dropLast($0.count))) } }

    /// 낱말과 꼴이 같은 이름에 「가 · 이」가 붙었나(「지수가 · 정지선이 · 배수지가」). 끝 글자가 풀이말과 같은 이름(「이준하는」)은 성까지 부르고 「은 · 는」이 붙어도 그렇다.
    /// 표에 없는 이름은 성으로 연 세 글자에 「가 · 이」가 붙었을 때만 본다(「최라희가」) — 비용(「진료비가」)은 아니다.
    /// `isDues` 면 사람이 내는 돈(「회비」)을 말한 자리라, 「은 · 는」이 붙은 말이 낱말과 꼴이 같아도 물건이 아니다(「이재민은 회비 3만 원 냈어」).
    static func isNamedPayer(_ word: String, _ words: FactWords, isDues: Bool = false) -> Bool {
        guard let end = word.last.map(String.init), let last = word.dropLast().last else { return false }
        let w = words.people, base = String(word.dropLast()), isClosed = Hangul.hasFinal(last)
        if end == (isClosed ? w.calling : w.caseOpen.first) {
            return w.namesToo.contains(base) || isFullName(base, w) || base.count == 3 && looksLikeName(base, words) && !Rx.has(base, words.patterns.costNoun)
        }
        // 「현미경은 · 유정란은」 — 물건은 산 것으로도 이렇게 선다
        if w.notName.contains(base), !isDues { return false }
        // 「신청하는」의 「신청」처럼 낱말 뒤에 「하」가 붙은 꼴은 이름이 아니다
        let stem = String(base.dropLast())
        return end == (isClosed ? w.after.first : w.caseOpen.dropFirst().first) && isFullName(base, w) && !w.namesToo.contains(base) && !w.actions.contains(stem) && !w.notName.contains(stem)
    }

    /// 「이」를 붙여 부른 말이 임자로 섰나(「준이가 · 해담이는」) — 이름다운 글자로 끝났으면 true, 「가」가 붙었어도 그렇지 않으면(「곰돌이가」) 사람인지 갈려 false, 그런 꼴이 아니거나 물건 이름(「떡볶이」)이면 nil.
    static func isCalledDoer(_ word: String, _ words: FactWords) -> Bool? {
        let w = words.people, called = String(word.dropLast()), name = String(called.dropLast())
        guard let end = word.last.map(String.init), w.caseOpen.contains(end), w.subjectMarks.contains(end), called.hasSuffix(w.calling), name.last.map(Hangul.hasFinal) ?? false,
              !w.notName.contains(called), NumberWords.shared.native(name) == nil else { return nil }
        if name.count == 1 ? w.nameEnds.contains(name) : looksLikeName(name, words) { return true }
        return end == w.caseOpen.first ? false : nil
    }

    /// 이름으로 내지 않아도 사람인 임자인가(「첫째가 · 집주인이 · 알바생들이 · 사위가」).
    static func isFolk(_ word: String, _ w: FactWords.People) -> Bool {
        w.subjectMarks.contains { tail in
            guard word.hasSuffix(tail) else { return false }
            let base = String(word.dropLast(tail.count)), one = base.hasSuffix(w.plural) ? String(base.dropLast()) : base
            // 「회원가 3만 원」 — 받침 뒤의 「가」는 토씨가 아니다
            guard let end = base.last, !w.caseOpen.prefix(2).contains(tail) || !Hangul.hasFinal(end) else { return false }
            // 「이번 이사가 30만 원 들었다」 — 일 이름이기도 한 직함은 사람이 아니다
            return !w.actions.contains(one) && [w.folk, w.posts, w.bareKinOnly].contains { $0.contains(one) }
        }
    }

    /// 사람을 이르는 낱말인가 — 토씨가 붙었어도 본다.
    static func isPerson(_ word: String, _ w: FactWords.People) -> Bool { personWord(split(word, w).base, w) != nil || subjectWord(word, w) != nil }

    // ── 토씨 없이 선 이름

    /// 흔한 이름 — 맨몸이거나(「민지 만났다 · 준호 부부랑」) 토씨가 붙었다(「민지가 · 지훈을 · 김대리는」). 가게의 이름(「수진 헤어」)과 다른 사람을 꾸미는 이름(「민수 이모」)은 아니다.
    func given(_ i: Int) -> String? {
        let text = said[i].text, n = Self.called(text, w), next = goesOn(i) ? said[i + 1].text : ""
        if isShop(i) { return nil }
        if Self.isGivenName(n, w) { return Rx.has(next, p.couple) || next.isEmpty || kin(at: i + 1) == nil ? n : nil }
        if w.namesToo.contains(n), Rx.has(next, p.ownEvent) { return n }
        if let n = paying(i) ?? hailed(text) { return n }
        // 「영숙이 이모」의 영숙은 이모를 꾸민다
        if n != text, goesOn(i), kin(at: i + 1) != nil { return nil }
        if let n = Self.fullName(text, w) { return n }
        // 「민지네 분식」은 가게다 — 「네」가 붙은 이름은 여기서 보지 않는다
        let bases = w.case.lazy.filter { $0 != w.household && text.hasSuffix($0) }.map { Self.called(String(text.dropLast($0.count)), w) }
        return bases.first { Self.isGivenName($0, w) || Self.isRanked($0, w) }
    }

    /// 부르는 토씨를 붙인 이름(「준서야 생일 축하해 · 지훈아」).
    private func hailed(_ text: String) -> String? {
        let n = String(text.dropLast())
        guard let last = text.last, let k = w.vocative.firstIndex(of: last), let end = n.last, Hangul.hasFinal(end) == (k == w.vocative.startIndex) else { return nil }
        return Self.isGivenName(n, w) ? n : nil
    }

    /// 가게의 이름인가(「수진 헤어 · 카페 민지가 새로 생겼다」) — 토씨가 붙은 이름(「민수가 치킨 샀다」)과 벌여 말한 이름(「민수 서연 지훈 치킨 먹었다」)은 뒤에 가게가 서도 사람이다.
    private func isShop(_ i: Int) -> Bool {
        if i > 0, goesOn(i - 1), Rx.has(said[i - 1].text, p.shopKind) { return true }
        guard goesOn(i), Rx.has(said[i + 1].text, p.shop), !(i > 0 && goesOn(i - 1) && Self.isGivenName(Self.called(said[i - 1].text, w), w)) else { return false }
        let n = Self.called(said[i].text, w)
        return Self.isGivenName(n, w) || w.namesToo.contains(n)
    }

    /// 낱말이기도 한 이름이 돈을 치른 임자로 섰나(「지수가 먼저 계산해서 · 정지선이 냈다」) — 「지수가 올랐다」는 이름이 아니고, 일 이름에 「이」가 붙은 것(「지원이 끊겨」)은 갈려 읽지 않는다.
    private func paying(_ i: Int) -> String? {
        let n = String(said[i].text.dropLast())
        guard w.namesToo.contains(n), Self.isNamedPayer(said[i].text, words), !(w.actions.contains(n) && said[i].text.hasSuffix(w.calling)) else { return nil }
        var j = i
        while goesOn(j), j < i + 4 {
            j += 1
            if Rx.has(said[j].text, p.pays) { return n }
            // 「진주가 박힌 반지 샀다 · 지수가 오를 때 샀다」 — 꾸미는 풀이말의 임자다
            if Rx.has(said[j].text, p.closes) || Rx.has(said[j].text, p.whenWord) || j == i + 1 && Rx.has(said[j].text, p.adorns) || DoerReader.isLinked(said[j].text, p) { return nil }
        }
        return nil
    }

    /// 「…랑 · …와 · …하고」의 앞말이 사람인가 — 사물과 일에도 붙는 토씨라(「신라면이랑 참치캔 · 샌드위치와 커피 · 주유하고」) 흔한 이름이 아니면 근거가 곁에 있을 때만이다.
    func isCompanion(_ i: Int, _ n: String, _ base: String, _ with: String) -> Bool {
        let next = i + 1 < said.count ? said[i + 1].text : "", isDoing = with.hasSuffix(w.doing), isBeside = with.hasSuffix(w.beside)
        // 「결혼하고 나서 · 퇴사하고 싶다」
        if isDoing, Rx.has(next, p.doingNext) { return false }
        // 「경력을 과장하고 이력서를 냈다」 — 부림 토씨 뒤의 「…하고」는 풀이말이다(「영화를 민수하고 봤다」의 민수는 이름이다)
        if isDoing, i > 0, goesOn(i - 1), Rx.has(said[i - 1].text, p.objectTail), !Self.isGivenName(n, w) { return false }
        // 「술값하고 대리하고 8만 원」 — 비용과 벌인 대리는 대리운전이다
        if w.ranks.contains(base), i > 0, goesOn(i - 1), Rx.has(parts(i - 1).base + " ", p.costLead) { return false }
        // 일 이름이기도 한 이름(「지연과 점심을 먹었다」)은 사람과 하는 일이 바로 뒤에 설 때만이다 — 「연주하고 왔다」는 풀이말이다
        if w.actions.contains(n), !isBeside { return !isDoing && isTitledName(n) && (Rx.has(next, p.social) || Self.isPerson(next, w)) }
        // 「이슬비랑 만났다」 — 「이슬비랑 안개」는 이름이 아니다
        if n.count > 2, w.namesToo.contains(n) { return isKnown(i, n) }
        if Self.personWord(base, w) != nil || Self.hasGivenName(n, w, marked: true) || isTitledName(n) && Self.untitled(base, w) != nil { return true }
        // 「소라하고 멍게 · 유리랑 창호」
        if w.thingsToo.contains(n) { return isKnown(i, n) }
        // 「장비 철수하고 · 단아하고 예쁜 그릇」
        if w.namesToo.contains(n) { return isDoing ? !isCompound(i) && !Rx.has(next, p.describes) : isBeside || isKnown(i, n) }
        // 「학생들과 소풍 · 첫째랑 키즈카페 · 회장과」
        if w.folk.contains(base) || w.posts.contains(base) && !w.actions.contains(base) { return true }
        guard isDoing else { return isKnown(i, n) }
        return isLikelyName(n) && (with.hasPrefix(w.calling) || i > 0 && goesOn(i - 1) && isIntroducer(said[i - 1].text))
    }

    /// 사람이라는 근거가 곁에 있는가 — 바로 앞에서 사람을 벌여 말했거나 불렀거나(「엄마랑 로운이랑 · 조카 로운이랑」) 바로 뒤에 사람이 서거나(「로운과 민수가」) 그 마디 안에 사람과 하는 일이 선다(「까망이랑 놀았다 · 가을이랑 한강 산책했다」).
    /// 이름의 꼴이 아닌 말(「샌드위치」)은 이름 둘을 벌인 뒤거나(「지민이 태형이 정국이랑」) 사람과 하는 일이 설 때만이고, 끼니를 이르는 말은 음식 뒤에도 서므로(「김치찌개랑 밥 먹었다」) 이름의 꼴인 말 뒤에서만 근거다.
    private func isKnown(_ i: Int, _ name: String) -> Bool {
        let isLikely = isTitledName(name)
        if isLikely {
            // 「다현 채령 류진이랑」 — 맨 이름꼴을 건너 뚜렷한 사람까지 거슬러 본다
            var j = i - 1
            while j > 0, goesOn(j), j > i - Self.clause, Self.personWord(said[j].text, w) == nil, isLikelyName(said[j].text) { j -= 1 }
            if j >= 0, !said[j].stop, leads(j) { return true }
            if goesOn(i), isAmong(i + 1) { return true }
        } else if i > 1, (i - 2..<i).allSatisfy({ goesOn($0) && Self.isGivenName(Self.called(said[$0].text, w), w) }) {
            return true
        }
        var j = i
        while goesOn(j), j < i + Self.clause {
            j += 1
            if Rx.has(said[j].text, j == i + 1 && isLikely ? p.social : p.mingle) { return true }
            if Rx.has(said[j].text, p.closes) || DoerReader.isLinked(said[j].text, p) { return false }
        }
        return false
    }

    /// 앞말과 벌여 말한 사람인가 — 뒤의 이름씨를 꾸미는 사람(「맥주랑 아빠 선물」의 아빠)은 아니다.
    private func isAmong(_ i: Int) -> Bool {
        guard Self.isPerson(said[i].text, w) else { return false }
        return Self.personWord(said[i].text, w) == nil || !goesOn(i) || Rx.has(said[i + 1].text, p.counted) || Rx.has(said[i + 1].text, p.mingle)
    }

    /// 뒤의 말도 사람이게 하는 사람인가 — 벌여 말했거나(「이모랑 · 민수,」) 뒤의 이름을 부르거나(「조카」) 이름이다. 「이모 반찬이랑」의 이모는 반찬의 주인이다.
    private func leads(_ j: Int) -> Bool {
        let (base, with) = parts(j)
        guard Self.personWord(base, w) != nil else { return false }
        return with != nil || said[j].comma || isIntroducer(base) || Self.isGivenName(Self.called(base, w), w)
    }

    /// 사람들과 벌여 말한 직함과 덜 흔한 이름(「팀장 과장 대리 다 휴가」 · 「민수, 로운, 서연이랑」) — 혼자 선 것은 사람인지 알 수 없어 읽지 않는다.
    /// 이름의 꼴만 있는 낱말은 쉼표로 벌였을 때만(「민지 내복 서연 양말」의 내복은 물건이다), 낱말이기도 한 이름은 벌인 끝이 뚜렷할 때만이다(「민수 지원 서연 셋이」 — 「민수 서연 지원 받아서」는 둘이다).
    func rows(_ found: [Int: String]) -> [Int: String] {
        var out: [Int: String] = [:], i = 0
        while i < said.count {
            var row: [(at: Int, name: String, sure: Int)] = [], j = i
            while j < said.count {
                if !row.isEmpty, w.links.contains(said[j].text) { j += 1 }
                guard j < said.count, let one = found[j].map({ ($0, 2) }) ?? bare(j) else { break }
                row.append((j, one.0, one.1))
                j += 1
                if !lists(j - 1) { break }
            }
            if row.count(where: { $0.sure == 2 }) >= 2 {
                while let last = row.last, last.sure == 0 || last.sure == 1 && !said[last.at - 1].comma && !endsRow(last.at) { row.removeLast() }
                let isClear = row.last.map { endsRow($0.at) || isMarked($0.at) } ?? false
                let ends = (row.first?.at, row.last?.at)
                // 「지원 민수 서연 셋이 만났다」 — 수가 맞으면 맨 앞의 낱말도 이름이다
                let isWhole = row.last.flatMap { goesOn($0.at) ? Rx.groups(said[$0.at + 1].text, p.counted)?.first : nil }.flatMap { NumberWords.shared.native($0) ?? Int($0) } == row.count
                for r in row.drop(while: { !isWhole && ($0.sure == 0 || $0.sure == 1 && !said[$0.at].comma) }) where found[r.at] == nil {
                    let isListed = (r.at == ends.0 || said[r.at - 1].comma) && (r.at == ends.1 || said[r.at].comma)
                    if r.sure == 2 || r.sure == 1 && isClear || isListed { out[r.at] = r.name }
                }
            }
            i = max(j, i + 1)
        }
        return out
    }

    /// 쉼표로 벌이고 그 수를 말한 이름들(「루카스, 에밀리, 제임스 셋이서 만났다」) — 수가 맞고 사람과 하는 일이 바로 뒤에 서거나 뚜렷한 이름이 끼었으면 흔하지 않은 이름도 사람이다(「마라탕, 꿔바로우, 탕수육 셋이서 먹고」는 아니다).
    func counted() -> [Int: String] {
        var out: [Int: String] = [:]
        for i in said.indices {
            guard let g = Rx.groups(said[i].text, p.together), let n = g.first(where: { !$0.isEmpty }).flatMap({ NumberWords.shared.native($0) ?? Int($0) }), n > 1, n <= min(i, Self.most) else { continue }
            let row = (i - n)..<i, names = row.map { Self.called(said[$0].text, w) }
            guard row.dropLast().allSatisfy({ said[$0].comma }), goesOn(i - 1), i == n || !said[i - n - 1].comma, names.allSatisfy(isName) else { continue }
            guard goesOn(i) && Rx.has(said[i + 1].text, p.mingle) || names.contains(where: { Self.isGivenName($0, w) || w.namesToo.contains($0) && ($0.count == 2 || Self.isFullName($0, w)) }) else { continue }
            for (at, name) in zip(row, names) { out[at] = name }
        }
        return out
    }

    /// 같은 말로 부른 사람들을 띄어 쓴 성으로 가른다(「김 대리랑 박 대리랑」 → 김대리 · 박대리) — 성이 둘이 아니면 부른 말 그대로다(「이 언니랑 저 언니랑」).
    func apart(_ found: [Int: String]) -> [Int: String] {
        func surname(_ i: Int) -> String? {
            guard i > 0, goesOn(i - 1), !isWon(i - 1) else { return nil }
            let front = said[i - 1].text
            return front.count == 1 && front.allSatisfy(w.surnames.contains) ? front : nil
        }
        var out = found
        for (name, at) in Dictionary(grouping: found.keys, by: { found[$0] ?? "" }) {
            let called = at.compactMap { i in surname(i).map { (i, $0) } }
            guard Set(called.map(\.1)).count > 1 else { continue }
            for (i, front) in called { out[i] = front + name }
        }
        return out
    }

    /// 벌여 말한 끝이 뚜렷한가 — 문장이 끝났거나 사람의 수나 사람과 하는 일이 바로 뒤에 섰다.
    /// 「우주 이야기만 했다」의 우주는 이야기의 주제다.
    private func endsRow(_ i: Int) -> Bool { !goesOn(i) || [p.counted, p.mingle].contains { Rx.has(said[i + 1].text, $0) } && !(w.namesToo.contains(Self.called(said[i].text, w)) && Rx.has(said[i + 1].text, p.talkOf)) }

    /// 사람을 가리키는 토씨가 붙었나(「서연이랑 · 서연한테 · 서연이가」).
    private func isMarked(_ i: Int) -> Bool { parts(i).with != nil || Self.personWord(said[i].text, w) == nil && Self.subjectWord(said[i].text, w) != nil }

    /// 토씨 없이 선 이름이나 직함과 그 뚜렷함 — 2 뚜렷함 · 1 낱말이기도 한 이름 · 0 이름의 꼴만(「로운」). 사람 낱말을 꾸미는 이름(「순자 할머니」 · 「민수 이모」)은 딴 사람이 아니다.
    private func bare(_ i: Int) -> (String, Int)? {
        let text = said[i].text, n = Self.called(text, w)
        if w.ranks.contains(text) || Self.isRanked(text, w) { return (text, 2) }
        if isShop(i) || goesOn(i) && kin(at: i + 1) != nil { return nil }
        // 「현수네랑 민경이네」
        if text.hasSuffix(w.household), i > 0, parts(i - 1).base.hasSuffix(w.household) {
            let one = Self.called(String(text.dropLast()), w)
            return Self.isGivenName(one, w) ? (one, 2) : nil
        }
        // 「김민성 이태율 박현석한테」 — 성까지 부른 이름들이 이어 섰다
        if Self.isGivenName(n, w) || Self.hasGivenName(n, w) && [i - 1, i + 1].contains(where: { said.indices.contains($0) && Self.hasGivenName(parts($0).base, w) }) { return (n, 2) }
        // 「지원이랑 수정이 만나서」 — 사람 뒤에 「이」를 붙여 불렀다
        if w.namesToo.contains(n) { return (n, n != text && i > 0 && parts(i - 1).with != nil ? 2 : 1) }
        return isLikelyName(n) && Self.split(text, w).with == nil ? (n, 0) : nil
    }

    /// 다음 낱말과 벌여 놓은 낱말인가 — 쉼표나 상대 토씨로 이었거나 맨몸이다. 임자 · 부림 토씨가 붙은 말(「엄마가 지은 밥」)은 벌이지 않는다.
    private func lists(_ i: Int) -> Bool {
        let text = said[i].text
        if said[i].stop { return false }
        if Self.split(text, w).with != nil || Self.personWord(text, w) != nil { return true }
        // 「엄마가, 아빠한테 만 원씩 줬다」의 엄마는 임자다
        return said[i].comma ? Self.subjectWord(text, w) == nil : w.namesToo.contains(Self.called(text, w)) || isLikelyName(Self.called(text, w))
    }

    /// 마지막으로 말한 받는 이들의 수(「세라, 미주, 종현이한테」 = 3) — 받는 이를 말하지 않았으면 nil.
    func handed() -> Int? {
        guard let last = said.indices.last(where: { Rx.has(said[$0].text, p.toWhom) }) else { return nil }
        let n = row(endingAt: last)
        return n > 0 ? n : nil
    }

    /// 돈 이름 앞에 벌여 말한 임자의 수(「할머니 할아버지 용돈」 = 2) — 하나면 nil. `isJoined` 는 상대 토씨로 이었나(「언니랑 할머니 용돈」의 언니는 함께 준 사람일 수 있다).
    func owners() -> (n: Int, isJoined: Bool)? {
        guard let last = said.indices.last, last > 1, Rx.has(said[last].text, p.giftNoun) else { return nil }
        // 「이모랑 이모부가 용돈 5만 원씩 주셨다」의 이모부는 준 사람이다
        if kin(at: last - 1)?.marked ?? (w.caseOpen.first.map(said[last - 1].text.hasSuffix) ?? false) { return nil }
        let n = row(endingAt: last - 1)
        return n > 1 ? (n, parts(last - 2).with != nil) : nil
    }

    /// 저마다 준 임자의 수(「할머니 할아버지가 5만 원씩」 = 2) — 하나면 nil.
    func givers() -> Int? {
        // 「민수 씨와 지훈 씨가」 — 임자 토씨가 띄어 쓴 호칭에 붙었다
        guard let last = said.indices.last(where: { i in Self.subjectWord(said[i].text, w) != nil || isCalling(i) && w.subjectMarks.contains(where: said[i].text.hasSuffix) }) else { return nil }
        let n = row(endingAt: last)
        return n > 1 ? n : nil
    }

    /// 글의 끝에 벌여 말한 사람의 수(「태호, 준기, 성훈」 = 3) — 끝이 사람이 아니면 0.
    func lastRow() -> Int { said.isEmpty ? 0 : row(endingAt: said.count - 1) }

    private func row(endingAt last: Int) -> Int {
        var names = people()
        // 「아빠한테서 엄마한테 만 원씩」 — 돈이 나온 사람은 받는 이가 아니다
        for i in said.indices where Rx.has(said[i].text, p.fromWhom) { names[names[i] == nil && isCalling(i) ? i - 1 : i] = nil }
        // 띄어 쓴 호칭(「지훈 씨한테」)이 이르는 사람은 앞 낱말에 섰다
        func seat(_ i: Int) -> Int? {
            if names[i] != nil { return i }
            return i > 0 && names[i - 1] != nil && goesOn(i - 1) && isCalling(i) ? i - 1 : nil
        }
        guard let end = seat(last) else { return 0 }
        var n = 1, i = end - 1
        while i >= 0 {
            // 「김 대리랑 박 대리한테」의 박은 뒤의 직함에 딸린 성이다
            if w.links.contains(said[i].text) || said[i].text.count == 1 && names[i + 1] != nil && said[i].text.allSatisfy(w.surnames.contains) { i -= 1; continue }
            guard lists(i), let at = seat(i) else { break }
            (n, i) = (n + 1, at - 1)
        }
        return n
    }
}
