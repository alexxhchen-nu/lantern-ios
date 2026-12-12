import XCTest
@testable import Lantern

final class ReadingTimeTests: XCTestCase {
    func testEmptyTextHasNoEstimate() {
        XCTAssertNil(ReadingTime.label(for: " \n\t "))
        XCTAssertNil(ReadingTime.minutes(wordCount: 0))
    }

    func testRoundsUpAtTwoHundredThirtyWords() {
        XCTAssertEqual(ReadingTime.minutes(wordCount: 1), 1)
        XCTAssertEqual(ReadingTime.minutes(wordCount: 230), 1)
        XCTAssertEqual(ReadingTime.minutes(wordCount: 231), 2)
        XCTAssertEqual(ReadingTime.label(for: "Hello"), "1 min read")
        let twoMinutes = Array(repeating: "word", count: 460).joined(separator: " ")
        XCTAssertEqual(ReadingTime.label(for: twoMinutes), "2 min read")
    }
}
