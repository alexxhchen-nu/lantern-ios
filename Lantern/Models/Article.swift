import Foundation
import SwiftData

@Model
final class Article {
    var stableID: String
    var title: String
    var link: String?
    var author: String?
    var summary: String
    var contentHTML: String
    var publishedAt: Date
    var isRead: Bool
    var feed: Feed?

    init(
        stableID: String,
        title: String,
        link: String? = nil,
        author: String? = nil,
        summary: String,
        contentHTML: String,
        publishedAt: Date,
        isRead: Bool = false
    ) {
        self.stableID = stableID
        self.title = title
        self.link = link
        self.author = author
        self.summary = summary
        self.contentHTML = contentHTML
        self.publishedAt = publishedAt
        self.isRead = isRead
    }
}
