import Foundation

struct ParsedFeed: Equatable {
    var title: String?
    var siteURL: String?
    var items: [ParsedItem]
}

struct ParsedItem: Equatable {
    var title: String
    var link: String?
    var guid: String?
    var author: String?
    var summary: String
    var contentHTML: String
    var publishedAt: Date?
}

enum FeedParseError: Error, Equatable {
    case notAFeed
}

enum FeedParser {
    static func parse(data: Data) throws -> ParsedFeed {
        var payload = data
        if payload.starts(with: [0xEF, 0xBB, 0xBF]) {
            payload = payload.dropFirst(3)
        }
        let delegate = FeedXMLDelegate()
        let parser = XMLParser(data: payload)
        parser.shouldProcessNamespaces = true
        parser.delegate = delegate
        guard parser.parse(), delegate.sawFeedRoot else {
            throw FeedParseError.notAFeed
        }
        return delegate.makeFeed()
    }
}

private final class FeedXMLDelegate: NSObject, XMLParserDelegate {
    private var stack: [String] = []
    private var buffers: [String] = [""]
    private var attributes: [[String: String]] = []
    private var feedTitle = ""
    private var siteURL: String?
    private var alternateSiteURL: String?
    private var items: [PartialItem] = []
    private var current: PartialItem?
    fileprivate var sawFeedRoot = false

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?,
        attributes attributeDict: [String: String] = [:]
    ) {
        let name = elementName.lowercased()
        stack.append(name)
        buffers.append("")
        attributes.append(attributeDict)
        if name == "channel" || name == "feed" {
            sawFeedRoot = true
        }
        if name == "item" || name == "entry" {
            current = PartialItem()
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        guard !buffers.isEmpty else { return }
        buffers[buffers.count - 1] += string
    }

    func parser(_ parser: XMLParser, foundCDATA CDATABlock: Data) {
        guard let string = String(data: CDATABlock, encoding: .utf8), !buffers.isEmpty else { return }
        buffers[buffers.count - 1] += string
    }

    func parser(
        _ parser: XMLParser,
        didEndElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?
    ) {
        let raw = buffers.popLast() ?? ""
        if !buffers.isEmpty {
            buffers[buffers.count - 1] += raw
        }
        let name = (stack.popLast() ?? elementName).lowercased()
        let attrs = attributes.popLast() ?? [:]
        let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let parent = stack.last
        let inItem = stack.contains("item") || stack.contains("entry") || name == "item" || name == "entry"
        commit(name: name, value: value, parent: parent, attributes: attrs, inItem: inItem)
        if name == "item" || name == "entry" {
            if let item = current {
                items.append(item)
            }
            current = nil
        }
    }

    func makeFeed() -> ParsedFeed {
        let title = HTMLText.inline(feedTitle)
        return ParsedFeed(
            title: title.isEmpty ? nil : title,
            siteURL: alternateSiteURL ?? siteURL,
            items: items.map { $0.finalized() }
        )
    }

    private func commit(
        name: String,
        value: String,
        parent: String?,
        attributes: [String: String],
        inItem: Bool
    ) {
        if inItem, var item = current {
            switch name {
            case "title" where parent == "item" || parent == "entry":
                item.title = value
            case "link":
                item.link = Self.resolvedLink(current: item.link, value: value, attributes: attributes)
            case "guid", "id":
                if !value.isEmpty {
                    item.guid = value
                }
            case "description", "summary":
                if item.summaryHTML.isEmpty {
                    item.summaryHTML = value
                }
            case "encoded":
                if !value.isEmpty {
                    item.contentHTML = value
                }
            case "content":
                if item.contentHTML.isEmpty, !value.isEmpty {
                    item.contentHTML = value
                }
            case "pubdate", "published":
                if !value.isEmpty {
                    item.publishedRaw = value
                }
            case "updated", "date":
                if item.updatedRaw == nil, !value.isEmpty {
                    item.updatedRaw = value
                }
            case "name" where parent == "author":
                if !value.isEmpty {
                    item.author = value
                }
            case "creator":
                if !value.isEmpty {
                    item.author = value
                }
            case "author":
                if item.author == nil, !value.isEmpty {
                    item.author = Self.displayAuthor(value)
                }
            default:
                break
            }
            current = item
            return
        }

        switch name {
        case "title" where parent == "channel" || parent == "feed":
            if feedTitle.isEmpty {
                feedTitle = value
            }
        case "link" where parent == "channel" || parent == "feed":
            let href = attributes["href"]?.trimmingCharacters(in: .whitespacesAndNewlines)
            let chosen = (href?.isEmpty == false ? href : nil) ?? value
            guard !chosen.isEmpty else { return }
            let rel = attributes["rel"]?.lowercased()
            if rel == "alternate" {
                alternateSiteURL = chosen
            } else if (rel == nil || rel?.isEmpty == true) && siteURL == nil {
                siteURL = chosen
            }
        default:
            break
        }
    }

    private static func resolvedLink(current: String?, value: String, attributes: [String: String]) -> String? {
        let href = attributes["href"]?.trimmingCharacters(in: .whitespacesAndNewlines)
        let chosen = (href?.isEmpty == false ? href : nil) ?? (value.isEmpty ? nil : value)
        guard let chosen else { return current }
        let rel = attributes["rel"]?.lowercased()
        if rel == "alternate" || rel == nil || rel?.isEmpty == true {
            if rel == "alternate" || current == nil {
                return chosen
            }
        }
        return current
    }

    static func displayAuthor(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if let open = trimmed.lastIndex(of: "("),
           let close = trimmed.lastIndex(of: ")"),
           open < close {
            let name = trimmed[trimmed.index(after: open)..<close].trimmingCharacters(in: .whitespaces)
            if !name.isEmpty {
                return name
            }
        }
        return trimmed
    }
}

private struct PartialItem {
    var title = ""
    var link: String?
    var guid: String?
    var author: String?
    var summaryHTML = ""
    var contentHTML = ""
    var publishedRaw: String?
    var updatedRaw: String?

    func finalized() -> ParsedItem {
        let inlineTitle = HTMLText.inline(title)
        let body = contentHTML.isEmpty ? summaryHTML : contentHTML
        let summarySource = summaryHTML.isEmpty ? body : summaryHTML
        return ParsedItem(
            title: inlineTitle.isEmpty ? "Untitled" : inlineTitle,
            link: link,
            guid: Self.nonEmpty(guid),
            author: Self.nonEmpty(author.map(FeedXMLDelegate.displayAuthor)),
            summary: HTMLText.plainText(summarySource, limit: 240),
            contentHTML: body,
            publishedAt: FeedDateParser.parse(publishedRaw ?? updatedRaw)
        )
    }

    private static func nonEmpty(_ value: String?) -> String? {
        let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? nil : trimmed
    }
}
