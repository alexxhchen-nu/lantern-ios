import XCTest
@testable import Lantern

final class FeedFetcherTests: XCTestCase {
    func testMapsHTTPStatusAndByteLimit() async throws {
        StubURLProtocol.status = 404
        StubURLProtocol.body = Data("missing".utf8)
        let session = makeSession()
        let fetcher = URLSessionFeedFetcher(session: session, maxBytes: 20)
        do {
            _ = try await fetcher.fetch(url: URL(string: "https://example.com/feed.xml")!)
            XCTFail("Expected a status error")
        } catch let error as FeedFetchError {
            XCTAssertEqual(error, .badStatus(404))
        }

        StubURLProtocol.status = 200
        StubURLProtocol.body = Data(repeating: 0x61, count: 32)
        do {
            _ = try await fetcher.fetch(url: URL(string: "https://example.com/feed.xml")!)
            XCTFail("Expected a size error")
        } catch let error as FeedFetchError {
            XCTAssertEqual(error, .tooLarge)
        }
    }

    private func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return URLSession(configuration: configuration)
    }
}

private final class StubURLProtocol: URLProtocol {
    static var status = 200
    static var body = Data()

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let url = request.url ?? URL(string: "https://example.com")!
        let response = HTTPURLResponse(url: url, statusCode: Self.status, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Self.body)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
