import Foundation

enum ReadingTime {
    static let wordsPerMinute = 230

    static func wordCount(in text: String) -> Int {
        text.split { $0.isWhitespace }.count
    }

    /// Minutes at 230 words per minute, rounded up. Nil when the text has no words.
    static func minutes(wordCount: Int) -> Int? {
        guard wordCount > 0 else { return nil }
        return max(1, Int((Double(wordCount) / Double(wordsPerMinute)).rounded(.up)))
    }

    static func label(for text: String) -> String? {
        guard let minutes = minutes(wordCount: wordCount(in: text)) else { return nil }
        if minutes == 1 {
            return "1 min read"
        }
        return "\(minutes) min read"
    }
}
