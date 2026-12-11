import Foundation

enum HTMLText {
    static func plainText(_ html: String, limit: Int? = nil) -> String {
        var text = html.replacingOccurrences(of: "\r\n", with: "\n")
        text = replacing(text, pattern: "(?is)<script\\b[^>]*>.*?</script>", with: " ")
        text = replacing(text, pattern: "(?is)<style\\b[^>]*>.*?</style>", with: " ")
        text = replacing(text, pattern: "(?i)<br\\s*/?>", with: "\n")
        text = replacing(text, pattern: "(?i)</(p|div|h[1-6]|li|tr|blockquote)>", with: "\n")
        text = replacing(text, pattern: "(?i)<[^>]+>", with: "")
        text = decodeEntities(text)

        let lines = text
            .components(separatedBy: .newlines)
            .map { line in
                line.replacingOccurrences(
                    of: "[\\t ]+",
                    with: " ",
                    options: .regularExpression
                )
                .trimmingCharacters(in: .whitespaces)
            }
            .filter { !$0.isEmpty }

        var joined = lines.joined(separator: "\n")
        if let limit, joined.count > limit {
            let end = joined.index(joined.startIndex, offsetBy: limit)
            joined = joined[..<end].trimmingCharacters(in: .whitespacesAndNewlines) + "…"
        }
        return joined
    }

    static func inline(_ html: String) -> String {
        plainText(html)
            .replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: "[ ]+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func replacing(_ text: String, pattern: String, with template: String) -> String {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return text }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        return regex.stringByReplacingMatches(in: text, range: range, withTemplate: template)
    }

    private static func decodeEntities(_ text: String) -> String {
        var result = text
        if let regex = try? NSRegularExpression(pattern: "&#x([0-9a-fA-F]+);") {
            result = replaceNumeric(result, regex: regex, radix: 16)
        }
        if let regex = try? NSRegularExpression(pattern: "&#([0-9]+);") {
            result = replaceNumeric(result, regex: regex, radix: 10)
        }
        let named = [
            "&nbsp;": " ",
            "&quot;": "\"",
            "&apos;": "'",
            "&#39;": "'",
            "&lt;": "<",
            "&gt;": ">",
            "&amp;": "&"
        ]
        for (entity, value) in named {
            result = result.replacingOccurrences(of: entity, with: value)
        }
        return result
    }

    private static func replaceNumeric(_ text: String, regex: NSRegularExpression, radix: Int) -> String {
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        let matches = regex.matches(in: text, range: range).reversed()
        var result = text
        for match in matches {
            guard match.numberOfRanges > 1,
                  let codeRange = Range(match.range(at: 1), in: result),
                  let fullRange = Range(match.range, in: result),
                  let scalarValue = UInt32(result[codeRange], radix: radix),
                  let scalar = UnicodeScalar(scalarValue)
            else { continue }
            result.replaceSubrange(fullRange, with: String(Character(scalar)))
        }
        return result
    }
}
