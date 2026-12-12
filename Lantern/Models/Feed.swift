import Foundation
import SwiftData

@Model
final class Feed {
    var id: UUID
    var url: String
    var title: String
    var siteURL: String?
    var lastFetchedAt: Date?
    @Relationship(deleteRule: .cascade, inverse: \Article.feed)
    var articles: [Article]

    init(
        id: UUID = UUID(),
        url: String,
        title: String,
        siteURL: String? = nil,
        lastFetchedAt: Date? = nil
    ) {
        self.id = id
        self.url = url
        self.title = title
        self.siteURL = siteURL
        self.lastFetchedAt = lastFetchedAt
        self.articles = []
    }

    var unreadCount: Int {
        articles.reduce(0) { count, article in
            count + (article.isRead || article.isArchived ? 0 : 1)
        }
    }
}
