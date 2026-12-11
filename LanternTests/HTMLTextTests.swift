import XCTest
@testable import Lantern

final class HTMLTextTests: XCTestCase {
    func testStripsTagsAndDropsScriptContents() {
        let text = HTMLText.plainText("<script>alert(1)</script><p>Hello</p><p>there</p>")
        XCTAssertEqual(text, "Hello\nthere")
        XCTAssertFalse(text.contains("alert"))
    }

    func testDecodesNamedAndNumericEntities() {
        XCTAssertEqual(HTMLText.inline("A &amp; B &#39; C &#x26; D"), "A & B ' C & D")
    }

    func testSummaryLimitAddsEllipsis() {
        let text = HTMLText.plainText(String(repeating: "a", count: 20), limit: 10)
        XCTAssertEqual(text.count, 11)
        XCTAssertTrue(text.hasSuffix("…"))
    }
}
