import XCTest
@testable import Lantern

final class FeedDateParserTests: XCTestCase {
    func testParsesRFC822AndISO8601() throws {
        let rfc = try XCTUnwrap(FeedDateParser.parse("Tue, 10 Dec 2024 15:04:05 +0000"))
        let iso = try XCTUnwrap(FeedDateParser.parse("2024-12-10T15:04:05Z"))
        XCTAssertEqual(rfc.timeIntervalSince1970, iso.timeIntervalSince1970, accuracy: 1)
    }

    func testRejectsBlankAndGarbage() {
        XCTAssertNil(FeedDateParser.parse(nil))
        XCTAssertNil(FeedDateParser.parse("   "))
        XCTAssertNil(FeedDateParser.parse("not-a-date"))
    }
}

final class ArticleIdentityTests: XCTestCase {
    func testIdentityIsStable64HexAndScopedByFeed() {
        let first = ArticleIdentity.make(feedID: "feed-a", guidOrLink: "urn:1")
        XCTAssertEqual(first, ArticleIdentity.make(feedID: "feed-a", guidOrLink: "urn:1"))
        XCTAssertEqual(first.count, 64)
        XCTAssertNotEqual(first, ArticleIdentity.make(feedID: "feed-b", guidOrLink: "urn:1"))
        XCTAssertNotEqual(first, ArticleIdentity.make(feedID: "feed-a", guidOrLink: "urn:2"))
    }
}

final class ArticleMergerTests: XCTestCase {
    func testKeepsReadStateUpdatesTitleAndAppendsNewUnread() {
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        let existingID = ArticleIdentity.make(feedID: "feed", guidOrLink: "urn:1")
        let existing = ArticleSnapshot(
            stableID: existingID,
            title: "Old",
            link: "https://example.com/1",
            author: nil,
            summary: "old",
            contentHTML: "old",
            publishedAt: now,
            isRead: true,
            isStarred: true,
            isArchived: true
        )
        let kept = ParsedItem(
            title: "New title",
            link: "https://example.com/1",
            guid: "urn:1",
            author: "Ada",
            summary: "new",
            contentHTML: "new body",
            publishedAt: now.addingTimeInterval(10)
        )
        let added = ParsedItem(
            title: "Fresh",
            link: "https://example.com/2",
            guid: "urn:2",
            author: nil,
            summary: "fresh",
            contentHTML: "fresh",
            publishedAt: now.addingTimeInterval(20)
        )
        let orphan = ArticleSnapshot(
            stableID: "orphan",
            title: "Kept",
            link: nil,
            author: nil,
            summary: "",
            contentHTML: "",
            publishedAt: now.addingTimeInterval(-100),
            isRead: false
        )

        let merged = ArticleMerger.merge(existing: [existing, orphan], parsed: [kept, added, kept], feedID: "feed", now: now)
        XCTAssertEqual(merged.count, 3)
        let updated = merged.first { $0.stableID == existingID }
        XCTAssertEqual(updated?.title, "New title")
        XCTAssertEqual(updated?.isRead, true)
        XCTAssertEqual(updated?.isStarred, true)
        XCTAssertEqual(updated?.isArchived, true)
        XCTAssertEqual(updated?.publishedAt, now.addingTimeInterval(10))
        let fresh = merged.first { $0.title == "Fresh" }
        XCTAssertEqual(fresh?.isRead, false)
        XCTAssertEqual(fresh?.isStarred, false)
        XCTAssertEqual(fresh?.isArchived, false)
        XCTAssertTrue(merged.contains { $0.stableID == "orphan" })
        XCTAssertEqual(merged.map(\.title), ["Fresh", "New title", "Kept"])
    }
}

final class FeedURLValidatorTests: XCTestCase {
    func testAcceptsHTTPAndNormalizesHostAndSlash() throws {
        let url = try FeedURLValidator.normalizedURL(from: "  HTTPS://Example.COM/feed/ ")
        XCTAssertEqual(url.absoluteString, "https://example.com/feed")
    }

    func testRejectsMissingSchemeHostAndOtherSchemes() {
        XCTAssertThrowsError(try FeedURLValidator.normalizedURL(from: "not a url"))
        XCTAssertThrowsError(try FeedURLValidator.normalizedURL(from: "rsshub://bilibili/user/video/1"))
        XCTAssertThrowsError(try FeedURLValidator.normalizedURL(from: "https://"))
        XCTAssertThrowsError(try FeedURLValidator.normalizedURL(from: "javascript:alert(1)"))
    }
}
