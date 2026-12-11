import Foundation

protocol FeedFetching {
    func fetch(url: URL) async throws -> Data
}

enum FeedFetchError: Error, Equatable {
    case badStatus(Int)
    case tooLarge
    case empty
}

struct URLSessionFeedFetcher: FeedFetching {
    var session: URLSession = .shared
    var maxBytes: Int = 2_000_000

    func fetch(url: URL) async throws -> Data {
        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        request.setValue("Lantern/1.0 (iOS)", forHTTPHeaderField: "User-Agent")
        request.setValue(
            "application/rss+xml, application/atom+xml, application/xml, text/xml;q=0.9, */*;q=0.1",
            forHTTPHeaderField: "Accept"
        )
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw FeedFetchError.badStatus(-1)
        }
        guard (200..<300).contains(http.statusCode) else {
            throw FeedFetchError.badStatus(http.statusCode)
        }
        guard data.count <= maxBytes else {
            throw FeedFetchError.tooLarge
        }
        guard !data.isEmpty else {
            throw FeedFetchError.empty
        }
        return data
    }
}
