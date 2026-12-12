import Foundation
import SwiftData

enum LibraryError: LocalizedError, Equatable {
    case invalidURL
    case duplicate
    case notAFeed
    case network
    case tooLarge
    case badStatus(Int)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Enter a full address, starting with http:// or https://."
        case .duplicate:
            return "You already follow this feed."
        case .notAFeed:
            return "That page isn't an RSS or Atom feed."
        case .network:
            return "That address didn't respond."
        case .tooLarge:
            return "That feed is too large to download."
        case .badStatus(let code):
            return "The server returned an error (\(code))."
        }
    }
}

@MainActor
enum Library {
    @discardableResult
    static func subscribe(
        rawURL: String,
        context: ModelContext,
        fetcher: FeedFetching = URLSessionFeedFetcher(),
        now: Date = Date()
    ) async throws -> Feed {
        let url = try FeedURLValidator.normalizedURL(from: rawURL)
        let normalized = url.absoluteString
        if try feed(withURL: normalized, context: context) != nil {
            throw LibraryError.duplicate
        }

        let parsed = try await load(url: url, fetcher: fetcher)
        let feed = Feed(
            url: normalized,
            title: parsed.title ?? url.host ?? "Untitled feed",
            siteURL: parsed.siteURL
        )
        context.insert(feed)
        apply(parsedItems: parsed.items, to: feed, context: context, now: now)
        feed.lastFetchedAt = now
        try context.save()
        return feed
    }

    static func refresh(
        feed: Feed,
        context: ModelContext,
        fetcher: FeedFetching = URLSessionFeedFetcher(),
        now: Date = Date()
    ) async throws {
        guard let url = URL(string: feed.url) else {
            throw LibraryError.invalidURL
        }
        let parsed = try await load(url: url, fetcher: fetcher)
        if let title = parsed.title, !title.isEmpty {
            feed.title = title
        }
        if let siteURL = parsed.siteURL {
            feed.siteURL = siteURL
        }
        apply(parsedItems: parsed.items, to: feed, context: context, now: now)
        feed.lastFetchedAt = now
        try context.save()
    }

    static func markAllRead(_ feed: Feed, context: ModelContext) throws {
        for article in feed.articles where !article.isRead && !article.isArchived {
            article.isRead = true
        }
        try context.save()
    }

    static func markReadOnOpen(_ article: Article, context: ModelContext) throws {
        guard !article.isRead else { return }
        article.isRead = true
        try context.save()
    }

    static func toggleRead(_ article: Article, context: ModelContext) throws {
        article.isRead.toggle()
        try context.save()
    }

    static func toggleStar(_ article: Article, context: ModelContext) throws {
        article.isStarred.toggle()
        try context.save()
    }

    static func archive(_ article: Article, context: ModelContext) throws {
        article.isArchived = true
        try context.save()
    }

    static func delete(_ feed: Feed, context: ModelContext) throws {
        context.delete(feed)
        try context.save()
    }

    private static func load(url: URL, fetcher: FeedFetching) async throws -> ParsedFeed {
        let data: Data
        do {
            data = try await fetcher.fetch(url: url)
        } catch let error as FeedFetchError {
            switch error {
            case .badStatus(let code):
                throw LibraryError.badStatus(code)
            case .tooLarge:
                throw LibraryError.tooLarge
            case .empty:
                throw LibraryError.notAFeed
            }
        } catch let error as LibraryError {
            throw error
        } catch {
            throw LibraryError.network
        }

        do {
            return try FeedParser.parse(data: data)
        } catch {
            throw LibraryError.notAFeed
        }
    }

    private static func apply(parsedItems: [ParsedItem], to feed: Feed, context: ModelContext, now: Date) {
        let existing = feed.articles.map { article in
            ArticleSnapshot(
                stableID: article.stableID,
                title: article.title,
                link: article.link,
                author: article.author,
                summary: article.summary,
                contentHTML: article.contentHTML,
                publishedAt: article.publishedAt,
                isRead: article.isRead,
                isStarred: article.isStarred,
                isArchived: article.isArchived
            )
        }
        let merged = ArticleMerger.merge(
            existing: existing,
            parsed: parsedItems,
            feedID: feed.id.uuidString,
            now: now
        )
        let current = Dictionary(uniqueKeysWithValues: feed.articles.map { ($0.stableID, $0) })
        for snapshot in merged {
            if let article = current[snapshot.stableID] {
                article.title = snapshot.title
                article.link = snapshot.link
                article.author = snapshot.author
                article.summary = snapshot.summary
                article.contentHTML = snapshot.contentHTML
                article.publishedAt = snapshot.publishedAt
                article.isRead = snapshot.isRead
                article.isStarred = snapshot.isStarred
                article.isArchived = snapshot.isArchived
            } else {
                let article = Article(
                    stableID: snapshot.stableID,
                    title: snapshot.title,
                    link: snapshot.link,
                    author: snapshot.author,
                    summary: snapshot.summary,
                    contentHTML: snapshot.contentHTML,
                    publishedAt: snapshot.publishedAt,
                    isRead: snapshot.isRead,
                    isStarred: snapshot.isStarred,
                    isArchived: snapshot.isArchived
                )
                article.feed = feed
                context.insert(article)
            }
        }
    }

    private static func feed(withURL url: String, context: ModelContext) throws -> Feed? {
        let descriptor = FetchDescriptor<Feed>()
        return try context.fetch(descriptor).first { $0.url == url }
    }
}
