import Foundation
import Testing
@testable import SpokenFacts

// 문장의 언어 — 한국어의 답은 언어를 받지 않는 함수와 같고, 읽을 줄 모르는 언어면 비운다.

@Suite struct PeopleLanguageTests {
    static let sentences = ["지훈이랑 산책했다", "수빈 언니한테 전화했다", "민수 지원 서연 셋이 만났다", "점심을 먹었다", "약국이랑 마트에 들렀다", ""]
    static let words = ["친구랑", "박팀장님", "화분", ""]

    @Test(arguments: ["ko", "ko-KR", "KO_kr"])
    func koreanIsTheDefault(language: String) {
        for sentence in Self.sentences {
            #expect(SpokenPeople.names(sentence, language: language) == SpokenPeople.names(sentence), "\(sentence)")
            #expect(SpokenPeople.names(sentence, language: language, model: ["지훈이", "수빈", "화분"]) == SpokenPeople.names(sentence, model: ["지훈이", "수빈", "화분"]), "\(sentence)")
        }
        for word in Self.words { #expect(SpokenPeople.kin(word, language: language) == SpokenPeople.kin(word), "\(word)") }
        #expect(SpokenPeople.names("지훈이랑 산책했다", language: language) == ["지훈"])
        #expect(SpokenPeople.kin("친구랑", language: language) == "친구")
    }

    @Test(arguments: ["", "k", "korean", "zz"])
    func unreadLanguage(language: String) {
        for sentence in Self.sentences {
            #expect(SpokenPeople.names(sentence, language: language).isEmpty)
            #expect(SpokenPeople.names(sentence, language: language, model: ["지훈"]).isEmpty)
        }
        for word in Self.words { #expect(SpokenPeople.kin(word, language: language) == nil) }
    }

    @Test func readers() { #expect(PeopleReaders.all.languages == ["ko"]) }
}
