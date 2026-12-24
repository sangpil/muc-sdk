import Foundation
import Phrases
import Testing

struct KoreanParticleTests {
    private func object(_ word: String) -> String { KoreanParticle.pick(after: word, with: "을", without: "를") }
    private func toward(_ word: String) -> String { KoreanParticle.pick(after: word, with: "으로", without: "로") }

    @Test func hangul() {
        #expect(KoreanParticle.pick(after: "정원", with: "이", without: "가") == "이")
        #expect(KoreanParticle.pick(after: "정원사", with: "과", without: "와") == "와")
        #expect(object("시작") == "을" && object("상태") == "를")
        #expect(object("서울") == "을" && toward("서울") == "로" && toward("12월 19일") == "로" && toward("집") == "으로")
        #expect(KoreanParticle.pick(after: "서울", with: "으로부터", without: "로부터") == "로부터")
        #expect(KoreanParticle.pick(after: "연못", with: "이에요", without: "예요") == "이에요")
        #expect(KoreanParticle.pick(after: "나무", with: "이나", without: "나") == "나")
    }

    /// 파일 이름은 낱자로 풀어쓴 한글로 온다 — 받침 스물일곱과 없음이 모두 모아쓴 글과 같은 답이다.
    @Test func hangulSpelledApartReadsTheSame() {
        for final in UInt32(0)..<28 {
            let word = "정" + String(UnicodeScalar(0xAC00 + final)!), apart = word.decomposedStringWithCanonicalMapping
            #expect(apart.unicodeScalars.count > word.unicodeScalars.count && object(apart) == object(word) && toward(apart) == toward(word), "\(word)")
        }
        #expect(object("「강당」".decomposedStringWithCanonicalMapping) == "을" && toward("서울".decomposedStringWithCanonicalMapping) == "로")
    }

    @Test func closersAndSpacesArePassedOver() {
        #expect(KoreanParticle.pick(after: "「강당」", with: "과", without: "와") == "과")
        #expect(object("강당(별관)") == "을" && object("“나무”") == "를" && object("[연못]") == "을" && object("'나무'") == "를" && object("\"연못\"") == "을")
        #expect(toward("12월 19일 (금)") == "으로" && toward("『집』") == "으로" && toward("물 줌 ") == "으로")
        #expect(object("「10」") == "을" && toward("(제주로)") == "로")
        for (open, close) in ["《》", "〈〉", "【】", "〔〕", "（）", "［］", "{}", "｛｝"].map({ ($0.first!, $0.last!) }) {
            #expect(object("\(open)연못\(close)") == "을" && object("\(open)나무\(close)") == "를", "\(close)")
        }
        for space in ["\t", "\u{A0}", "\u{2003}", "\u{200B}", "\u{3000}"] { #expect(object("연못\(space)") == "을") }
    }

    @Test func numbersAreReadAloud() {
        let object: [(String, String)] = [
            ("0", "을"), ("1", "을"), ("2", "를"), ("3", "을"), ("4", "를"), ("5", "를"), ("6", "을"), ("7", "을"), ("8", "을"), ("9", "를"),
            ("10", "을"), ("100", "을"), ("1000", "을"), ("1,000", "을"), ("12,000", "을"), ("10000", "을"), ("20,000", "을"), ("10,000,000", "을"), ("100000000", "을"),
            ("1000000000000", "를"), ("1,000,000,000,000", "를"), ("1000000000000000", "를"), ("10000000000000000", "을"),
            ("2.5", "를"), ("2.50", "을"), ("2.5000", "을"), ("1.1000", "을"), ("0.0", "을"), ("300,000원", "을"),
        ]
        for (word, want) in object { #expect(self.object(word) == want, "\(word)") }
        for (word, want) in [("1", "로"), ("7", "로"), ("8", "로"), ("3", "으로"), ("3,000", "으로"), ("2", "로"), ("300,000원", "으로")] { #expect(toward(word) == want, "\(word)") }
    }

    @Test func clockTimesAreReadByTheirUnit() {
        for (word, want) in [("오후 1:00", "로"), ("오후 1:30", "으로"), ("오후 11:48", "으로"), ("오후 11:48 (도쿄)", "로"), ("13:00", "로"), ("1:05", "으로")] { #expect(toward(word) == want, "\(word)") }
        #expect(object("오전 12:00") == "를" && KoreanParticle.pick(after: "오전 9:05", with: "이", without: "가") == "이")
    }

    @Test func anythingElseHasNoFinalConsonant() {
        for word in ["", "   ", "Alex", "「」", "왜?", "하나…", "ㄱ", "３", "٣", "🌱"] { #expect(object(word) == "를" && toward(word) == "로", "\(word)") }
    }

    @Test func markersInATableAreSettledAfterTheValues() {
        speaking(.korean) {
            #expect(phrase(.Garden.quoted(name: "연못")) == "「연못」이 피었어요" && phrase(.Garden.quoted(name: "Rose")) == "「Rose」가 피었어요")
            #expect(phrase(.Garden.until(when: "오후 1:00")) == "오후 1:00로 미뤘어요" && phrase(.Garden.until(when: "12월 19일 (금)")) == "12월 19일 (금)으로 미뤘어요")
            #expect(phrase(.Garden.moved(name: "3", place: "1,000")) == "3을 1,000으로 옮겼어요")
        }
    }
}
