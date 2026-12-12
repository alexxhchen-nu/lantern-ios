import Foundation

struct ArticleSnapshot: Equatable {
    var stableID: String
    var title: String
    var link: String?
    var author: String?
    var summary: String
    var contentHTML: String
    var publishedAt: Date
    var isRead: Bool
    var isStarred: Bool = false
    var isArchived: Bool = false
}

enum ArticleMerger {
    static func merge(
        existing: [ArticleSnapshot],
        parsed: [ParsedItem],
        feedID: String,
        now: Date
    ) -> [ArticleSnapshot] {
        var byID = Dictionary(uniqueKeysWithValues: existing.map { ($0.stableID, $0) })
        var seen = Set<String>()

        for item in parsed {
            let key = item.guid?.nilIfEmpty
                ?? item.link?.nilIfEmpty
                ?? "\(item.title)|\(item.publishedAt?.timeIntervalSince1970 ?? now.timeIntervalSince1970)"
            let stableID = ArticleIdentity.make(feedID: feedID, guidOrLink: key)
            if seen.contains(stableID) {
                continue
            }
            seen.insert(stableID)

            if var current = byID[stableID] {
                current.title = item.title
                current.link = item.link
                current.author = item.author
                current.summary = item.summary
                current.contentHTML = item.contentHTML
                if let publishedAt = item.publishedAt {
                    current.publishedAt = publishedAt
                }
                byID[stableID] = current
            } else {
                byID[stableID] = ArticleSnapshot(
                    stableID: stableID,
                    title: item.title,
                    link: item.link,
                    author: item.author,
                    summary: item.summary,
                    contentHTML: item.contentHTML,
                    publishedAt: item.publishedAt ?? now,
                    isRead: false,
                    isStarred: false,
                    isArchived: false
                )
            }
        }

        return byID.values.sorted { lhs, rhs in
            if lhs.publishedAt != rhs.publishedAt {
                return lhs.publishedAt > rhs.publishedAt
            }
            return lhs.title < rhs.title
        }
    }
}

private extension String {
    var nilIfEmpty: String? {
        isEmpty ? nil : self
    }
}
