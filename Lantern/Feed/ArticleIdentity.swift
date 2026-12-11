import CryptoKit
import Foundation

enum ArticleIdentity {
    static func make(feedID: String, guidOrLink: String) -> String {
        let digest = SHA256.hash(data: Data("\(feedID)\u{0}\(guidOrLink)".utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }
}
