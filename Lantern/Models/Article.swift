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
    /// Defaults keep an existing on-disk library on SwiftData's lightweight migration path.
    var isStarred: Bool = false
    var isArchived: Bool = false
    var feed: Feed?

    init(
        stableID: String,
        title: String,
        link: String? = nil,
        author: String? = nil,
        summary: String,
        contentHTML: String,
        publishedAt: Date,
        isRead: Bool = false,
        isStarred: Bool = false,
        isArchived: Bool = false
    ) {
        self.stableID = stableID
        self.title = title
        self.link = link
        self.author = author
        self.summary = summary
        self.contentHTML = contentHTML
        self.publishedAt = publishedAt
        self.isRead = isRead
        self.isStarred = isStarred
        self.isArchived = isArchived
    }

    var rowLabel: String {
        var parts = [title, isRead ? "Read" : "Unread"]
        if isStarred {
            parts.append("Starred")
        }
        if isArchived {
            parts.append("Archived")
        }
        return parts.joined(separator: ", ")
    }
}
