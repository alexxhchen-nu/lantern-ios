import Foundation

/// Which articles belong on the feed, starred, and search lists.
@MainActor
enum ArticleQuery {
    static func inFeed(_ articles: [Article], unreadOnly: Bool) -> [Article] {
        articles
            .filter { article in
                guard !article.isArchived else { return false }
                return unreadOnly ? !article.isRead : true
            }
            .sorted(by: newerFirst)
    }

    static func starred(_ articles: [Article]) -> [Article] {
        articles
            .filter(\.isStarred)
            .sorted(by: newerFirst)
    }

    static func matching(_ articles: [Article], query: String) -> [Article] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !needle.isEmpty else { return [] }
        return articles
            .filter { article in
                guard !article.isArchived else { return false }
                return article.title.localizedStandardContains(needle)
                    || article.summary.localizedStandardContains(needle)
            }
            .sorted(by: newerFirst)
    }

    private static func newerFirst(_ lhs: Article, _ rhs: Article) -> Bool {
        if lhs.publishedAt != rhs.publishedAt {
            return lhs.publishedAt > rhs.publishedAt
        }
        return lhs.title < rhs.title
    }
}
