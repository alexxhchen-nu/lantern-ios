import XCTest
@testable import Lantern

final class FeedParserTests: XCTestCase {
    func testParsesRSSChannelItemsCDATAAndCreator() throws {
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <rss version="2.0" xmlns:content="http://purl.org/rss/1.0/modules/content/" xmlns:dc="http://purl.org/dc/elements/1.1/">
          <channel>
            <title>Example</title>
            <link>https://example.com</link>
            <item>
              <title>Hello &amp; welcome</title>
              <link>https://example.com/hello</link>
              <guid>urn:hello</guid>
              <pubDate>Tue, 10 Dec 2024 15:04:05 +0000</pubDate>
              <dc:creator>Ada</dc:creator>
              <description>Short &lt;b&gt;summary&lt;/b&gt;</description>
              <content:encoded><![CDATA[<p>Full body</p>]]></content:encoded>
            </item>
            <item>
              <title>Second</title>
              <link>https://example.com/second</link>
              <author>editor@example.com (Editor)</author>
              <pubDate>not-a-date</pubDate>
              <description>Only summary</description>
            </item>
          </channel>
        </rss>
        """

        let feed = try FeedParser.parse(data: Data(xml.utf8))
        XCTAssertEqual(feed.title, "Example")
        XCTAssertEqual(feed.siteURL, "https://example.com")
        XCTAssertEqual(feed.items.count, 2)

        let first = try XCTUnwrap(feed.items.first)
        XCTAssertEqual(first.title, "Hello & welcome")
        XCTAssertEqual(first.link, "https://example.com/hello")
        XCTAssertEqual(first.guid, "urn:hello")
        XCTAssertEqual(first.author, "Ada")
        XCTAssertEqual(first.summary, "Short summary")
        XCTAssertEqual(first.contentHTML, "<p>Full body</p>")
        let parts = calendarParts(try XCTUnwrap(first.publishedAt))
        XCTAssertEqual(parts.year, 2024)
        XCTAssertEqual(parts.month, 12)
        XCTAssertEqual(parts.day, 10)
        XCTAssertEqual(parts.hour, 15)
        XCTAssertEqual(parts.minute, 4)

        let second = feed.items[1]
        XCTAssertEqual(second.title, "Second")
        XCTAssertNil(second.guid)
        XCTAssertEqual(second.author, "Editor")
        XCTAssertNil(second.publishedAt)
        XCTAssertEqual(second.summary, "Only summary")
        XCTAssertEqual(second.contentHTML, "Only summary")
    }

    func testParsesAtomAlternateLinkAndEntry() throws {
        let xml = """
        <?xml version="1.0" encoding="utf-8"?>
        <feed xmlns="http://www.w3.org/2005/Atom">
          <title>Atom Notes</title>
          <link rel="self" href="https://example.com/feed.xml"/>
          <link rel="alternate" href="https://example.com/"/>
          <entry>
            <title>Entry one</title>
            <id>tag:example.com,2024:1</id>
            <link rel="self" href="https://example.com/1/self"/>
            <link rel="alternate" href="https://example.com/1"/>
            <published>2024-12-10T15:04:05Z</published>
            <updated>2024-12-11T00:00:00Z</updated>
            <author><name>Lin</name></author>
            <summary>Sum</summary>
            <content type="html">&lt;p&gt;Body&lt;/p&gt;</content>
          </entry>
        </feed>
        """

        let feed = try FeedParser.parse(data: Data(xml.utf8))
        XCTAssertEqual(feed.title, "Atom Notes")
        XCTAssertEqual(feed.siteURL, "https://example.com/")
        let entry = try XCTUnwrap(feed.items.first)
        XCTAssertEqual(entry.title, "Entry one")
        XCTAssertEqual(entry.guid, "tag:example.com,2024:1")
        XCTAssertEqual(entry.link, "https://example.com/1")
        XCTAssertEqual(entry.author, "Lin")
        XCTAssertEqual(entry.summary, "Sum")
        XCTAssertEqual(entry.contentHTML, "<p>Body</p>")
        let parts = calendarParts(try XCTUnwrap(entry.publishedAt))
        XCTAssertEqual(parts.day, 10)
        XCTAssertEqual(parts.hour, 15)
    }

    func testRejectsHTMLAndBrokenXML() {
        XCTAssertThrowsError(try FeedParser.parse(data: Data("<html><title>Nope</title></html>".utf8))) { error in
            XCTAssertEqual(error as? FeedParseError, .notAFeed)
        }
        XCTAssertThrowsError(try FeedParser.parse(data: Data("<rss><channel></rss>".utf8))) { error in
            XCTAssertEqual(error as? FeedParseError, .notAFeed)
        }
    }

    func testEmptyChannelIsAFeedWithNoArticles() throws {
        let xml = """
        <rss version="2.0"><channel><title>Quiet</title></channel></rss>
        """
        let feed = try FeedParser.parse(data: Data(xml.utf8))
        XCTAssertEqual(feed.title, "Quiet")
        XCTAssertTrue(feed.items.isEmpty)
    }

    func testStripsUTF8BOM() throws {
        var data = Data([0xEF, 0xBB, 0xBF])
        data.append(Data("<rss><channel><title>Bom</title></channel></rss>".utf8))
        let feed = try FeedParser.parse(data: data)
        XCTAssertEqual(feed.title, "Bom")
    }

    private func calendarParts(_ date: Date) -> DateComponents {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
    }
}
