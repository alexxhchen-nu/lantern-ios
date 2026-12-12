import Foundation
import SwiftData

enum LaunchArguments {
    static let uiTesting = "-ui-testing"
}

enum SeedLibrary {
    static let feedTitle = "Lantern Notes"
    static let articleTitle = "Frosted morning"
    static let articleBody = "A quiet note about reading under frosted glass."
    static let articleHTML = """
    <p>The morning light sat on the page like frosted glass, and the first line held still long enough to read.</p>
    <p>Nothing else on the desk asked for attention.</p>
    """

    @MainActor
    static func insert(into context: ModelContext) {
        let feed = Feed(url: "https://example.com/feed.xml", title: feedTitle, siteURL: "https://example.com")
        let article = Article(
            stableID: "seed-frosted-morning",
            title: articleTitle,
            link: "https://example.com/frosted-morning",
            author: "Lantern",
            summary: articleBody,
            contentHTML: articleHTML,
            publishedAt: Date(timeIntervalSince1970: 1_700_000_000),
            isRead: false
        )
        article.feed = feed
        context.insert(feed)
        context.insert(article)
        try? context.save()
    }
}
