import Foundation

/// Question of the blind test.
struct BlindTestQuestion: Equatable, Sendable {
    let answer: Track
    let choices: [Track]
}

/// Rules of the blind test (pure logic, no audio).
enum BlindTest {
    static let choiceCount = 4
    static let questionCount = 10

    /// Tracks that can be told apart by their title.
    static func playable(_ tracks: [Track]) -> [Track] {
        var titles = Set<String>()
        return tracks.filter { track in
            let title = track.title.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            return !track.isLive && !title.isEmpty && titles.insert(title).inserted
        }
    }

    /// Never the same answer twice. Empty when there are not enough different titles.
    static func questions(from tracks: [Track], count: Int = BlindTest.questionCount,
                          using generator: inout some RandomNumberGenerator) -> [BlindTestQuestion] {
        let tracks = playable(tracks)
        guard tracks.count >= choiceCount else { return [] }
        var questions: [BlindTestQuestion] = []
        for answer in tracks.shuffled(using: &generator).prefix(count) {
            let others = tracks.filter { $0.id != answer.id }.shuffled(using: &generator).prefix(choiceCount - 1)
            let choices = (Array(others) + [answer]).shuffled(using: &generator)
            questions.append(BlindTestQuestion(answer: answer, choices: choices))
        }
        return questions
    }

    /// Where the extract starts: after the intro, and far enough from the end.
    static func extractStart(duration: TimeInterval?, length: TimeInterval) -> TimeInterval {
        guard let duration, duration.isFinite else { return 0 }
        return max(0, min(duration * 0.3, duration - length - 5))
    }
}
