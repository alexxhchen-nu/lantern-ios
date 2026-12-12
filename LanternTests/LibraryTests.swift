import SwiftData
import XCTest
@testable import Lantern

@MainActor
final class LibraryTests: XCTestCase {
    override func setUp() async throws {
        let context = try XCTUnwrap(LanternDatabase.container).mainContext
        for article in try context.fetch(FetchDescriptor<Article>()) {
            context.delete(article)
        }
        for feed in try context.fetch(FetchDescriptor<Feed>()) {
            context.delete(feed)
        }
        try context.save()
    }

    private var context: ModelContext {
        LanternDatabase.container.mainContext
    }

    func testSubscribePersistsFeedAndRefreshKeepsReadArticles() async throws {
        let context = self.context
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        let fetcher = SequenceFetcher(payloads: [Fixtures.rss, Fixtures.rssUpdated])

        let feed = try await Library.subscribe(
            rawURL: "https://example.com/feed.xml",
            context: context,
            fetcher: fetcher,
            now: now
        )
        XCTAssertEqual(feed.title, "Example")
        let stored = try context.fetch(FetchDescriptor<Article>())
        XCTAssertEqual(stored.count, 1)
        stored[0].isRead = true
        stored[0].isStarred = true
        stored[0].isArchived = true
        try context.save()

        try await Library.refresh(feed: feed, context: context, fetcher: fetcher, now: now.addingTimeInterval(60))
        let articles = try context.fetch(FetchDescriptor<Article>())
        XCTAssertEqual(articles.count, 2)
        let original = try XCTUnwrap(articles.first { $0.title == "Hello again" })
        XCTAssertTrue(original.isRead)
        XCTAssertTrue(original.isStarred)
        XCTAssertTrue(original.isArchived)
        let added = try XCTUnwrap(articles.first { $0.title == "Second story" })
        XCTAssertFalse(added.isRead)
        XCTAssertFalse(added.isStarred)
        XCTAssertFalse(added.isArchived)
    }

    func testDuplicateURLIsRejected() async throws {
        let context = self.context
        let fetcher = SequenceFetcher(payloads: [Fixtures.rss, Fixtures.rss])
        _ = try await Library.subscribe(rawURL: "https://example.com/feed/", context: context, fetcher: fetcher)
        do {
            _ = try await Library.subscribe(rawURL: "https://EXAMPLE.com/feed", context: context, fetcher: fetcher)
            XCTFail("Expected a duplicate")
        } catch let error as LibraryError {
            XCTAssertEqual(error, .duplicate)
        }
    }

    func testInvalidPageBecomesNotAFeed() async throws {
        let context = self.context
        let fetcher = SequenceFetcher(payloads: [Data("<html></html>".utf8)])
        do {
            _ = try await Library.subscribe(rawURL: "https://example.com/page", context: context, fetcher: fetcher)
            XCTFail("Expected not a feed")
        } catch let error as LibraryError {
            XCTAssertEqual(error, .notAFeed)
        }
    }

    func testMarkAllReadAndDelete() async throws {
        let context = self.context
        let feed = try await Library.subscribe(
            rawURL: "https://example.com/feed.xml",
            context: context,
            fetcher: SequenceFetcher(payloads: [Fixtures.rss])
        )
        try Library.markAllRead(feed, context: context)
        XCTAssertEqual(feed.articles.count, 1)
        XCTAssertTrue(feed.articles.allSatisfy(\.isRead))
        try Library.delete(feed, context: context)
        XCTAssertTrue(try context.fetch(FetchDescriptor<Feed>()).isEmpty)
        XCTAssertTrue(try context.fetch(FetchDescriptor<Article>()).isEmpty)
    }

}

private final class SequenceFetcher: FeedFetching {
    var payloads: [Data]
    private var index = 0

    init(payloads: [Data]) {
        self.payloads = payloads
    }

    func fetch(url: URL) async throws -> Data {
        guard index < payloads.count else {
            throw FeedFetchError.empty
        }
        let data = payloads[index]
        index += 1
        return data
    }
}

private enum Fixtures {
    static let rss = Data("""
    <rss version="2.0"><channel><title>Example</title><link>https://example.com</link>
    <item><title>Hello</title><guid>urn:1</guid><link>https://example.com/1</link><description>One</description></item>
    </channel></rss>
    """.utf8)

    static let rssUpdated = Data("""
    <rss version="2.0"><channel><title>Example</title><link>https://example.com</link>
    <item><title>Hello again</title><guid>urn:1</guid><link>https://example.com/1</link><description>One</description></item>
    <item><title>Second story</title><guid>urn:2</guid><link>https://example.com/2</link><description>Two</description></item>
    </channel></rss>
    """.utf8)
}
