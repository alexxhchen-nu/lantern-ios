import SwiftData
import XCTest
@testable import Lantern

@MainActor
final class ArticleQueryTests: XCTestCase {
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

    func testNewArticleDefaultsToUnstarredAndUnarchived() throws {
        let article = makeArticle(title: "Plain", publishedAt: date(0), feed: makeFeed())
        XCTAssertFalse(article.isRead)
        XCTAssertFalse(article.isStarred)
        XCTAssertFalse(article.isArchived)
    }

    func testMarkReadOnOpenStaysReadAndToggleReopens() throws {
        let article = makeArticle(title: "One", publishedAt: date(0), feed: makeFeed())
        try Library.markReadOnOpen(article, context: context)
        XCTAssertTrue(article.isRead)
        try Library.markReadOnOpen(article, context: context)
        XCTAssertTrue(article.isRead)
        try Library.toggleRead(article, context: context)
        XCTAssertFalse(article.isRead)
        XCTAssertFalse(article.isStarred)
    }

    func testStarAndArchiveStayIndependentOfRead() throws {
        let article = makeArticle(title: "One", publishedAt: date(0), feed: makeFeed())
        try Library.toggleStar(article, context: context)
        XCTAssertTrue(article.isStarred)
        XCTAssertFalse(article.isRead)
        XCTAssertFalse(article.isArchived)

        try Library.archive(article, context: context)
        XCTAssertTrue(article.isArchived)
        XCTAssertTrue(article.isStarred)
        XCTAssertFalse(article.isRead)

        let stored = try context.fetch(FetchDescriptor<Article>())
        XCTAssertEqual(stored.count, 1)
        XCTAssertTrue(stored[0].isStarred)
        XCTAssertTrue(stored[0].isArchived)

        try Library.toggleStar(article, context: context)
        XCTAssertFalse(article.isStarred)
        XCTAssertTrue(article.isArchived)
    }

    func testMarkAllReadSkipsArchivedArticles() throws {
        let feed = makeFeed()
        let visible = makeArticle(title: "Visible", publishedAt: date(1), feed: feed)
        let archived = makeArticle(title: "Gone", publishedAt: date(2), isArchived: true, feed: feed)
        try Library.markAllRead(feed, context: context)
        XCTAssertTrue(visible.isRead)
        XCTAssertFalse(archived.isRead)
        XCTAssertTrue(archived.isArchived)
    }

    func testFeedListHidesArchivedAndUnreadFilterHidesRead() throws {
        let feed = makeFeed()
        _ = makeArticle(title: "Unread", publishedAt: date(10), feed: feed)
        _ = makeArticle(title: "Read", publishedAt: date(20), isRead: true, feed: feed)
        _ = makeArticle(title: "Archived", publishedAt: date(30), isArchived: true, feed: feed)
        try context.save()

        XCTAssertEqual(ArticleQuery.inFeed(feed.articles, unreadOnly: false).map(\.title), ["Read", "Unread"])
        XCTAssertEqual(ArticleQuery.inFeed(feed.articles, unreadOnly: true).map(\.title), ["Unread"])
        XCTAssertEqual(feed.unreadCount, 1)
    }

    func testStarredKeepsArchivedStarsAndSortsNewestFirst() throws {
        let first = makeFeed(title: "First")
        let second = makeFeed(title: "Second")
        _ = makeArticle(title: "Older", publishedAt: date(1), isStarred: true, feed: first)
        _ = makeArticle(title: "Newer", publishedAt: date(5), isStarred: true, isArchived: true, feed: second)
        _ = makeArticle(title: "Plain", publishedAt: date(9), feed: first)
        _ = makeArticle(title: "Beta", publishedAt: date(5), isStarred: true, feed: second)
        _ = makeArticle(title: "Alpha", publishedAt: date(5), isStarred: true, feed: second)
        try context.save()

        let all = try context.fetch(FetchDescriptor<Article>())
        XCTAssertEqual(ArticleQuery.starred(all).map(\.title), ["Alpha", "Beta", "Newer", "Older"])
    }

    func testSearchMatchesTitleAndExcerptAndSkipsArchived() throws {
        let feed = makeFeed()
        _ = makeArticle(
            title: "Frosted morning",
            summary: "A quiet note",
            contentHTML: "<p>The desk stayed empty.</p>",
            publishedAt: date(2),
            feed: feed
        )
        _ = makeArticle(title: "Other", summary: "Nothing here", publishedAt: date(1), feed: feed)
        _ = makeArticle(title: "Hidden frost", summary: "secret excerpt", publishedAt: date(3), isArchived: true, feed: feed)
        try context.save()

        let all = try context.fetch(FetchDescriptor<Article>())
        XCTAssertTrue(ArticleQuery.matching(all, query: "").isEmpty)
        XCTAssertTrue(ArticleQuery.matching(all, query: "   ").isEmpty)
        XCTAssertEqual(ArticleQuery.matching(all, query: "frosted").map(\.title), ["Frosted morning"])
        XCTAssertEqual(ArticleQuery.matching(all, query: "QUIET").map(\.title), ["Frosted morning"])
        XCTAssertTrue(ArticleQuery.matching(all, query: "desk").isEmpty)
        XCTAssertTrue(ArticleQuery.matching(all, query: "secret").isEmpty)
        XCTAssertTrue(ArticleQuery.matching(all, query: "hidden").isEmpty)
    }

    private func date(_ offset: TimeInterval) -> Date {
        Date(timeIntervalSince1970: 1_700_000_000 + offset)
    }

    private func makeFeed(title: String = "Feed") -> Feed {
        let feed = Feed(url: "https://example.com/\(UUID().uuidString).xml", title: title)
        context.insert(feed)
        return feed
    }

    private func makeArticle(
        title: String,
        summary: String = "",
        contentHTML: String = "",
        publishedAt: Date,
        isRead: Bool = false,
        isStarred: Bool = false,
        isArchived: Bool = false,
        feed: Feed
    ) -> Article {
        let article = Article(
            stableID: UUID().uuidString,
            title: title,
            summary: summary,
            contentHTML: contentHTML,
            publishedAt: publishedAt,
            isRead: isRead,
            isStarred: isStarred,
            isArchived: isArchived
        )
        article.feed = feed
        context.insert(article)
        return article
    }
}
