import XCTest

final class LanternUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testSeededArticleOpensAndTogglesUnread() throws {
        let app = launch()

        let feed = waitFor("feed-row-Lantern Notes", in: app)
        XCTAssertTrue(feed.waitForExistence(timeout: 20))
        tap(feed)

        let article = waitFor("article-row-Frosted morning", in: app)
        XCTAssertTrue(article.waitForExistence(timeout: 8))
        let unread = NSPredicate(format: "label CONTAINS %@", "Unread")
        expectation(for: unread, evaluatedWith: article)
        waitForExpectations(timeout: 8)
        tap(article)

        let title = waitFor("article-title", in: app)
        XCTAssertTrue(title.waitForExistence(timeout: 8))
        XCTAssertEqual(title.label, "Frosted morning")
        let body = waitFor("article-body", in: app)
        XCTAssertTrue(body.label.contains("frosted glass"))

        let toggle = waitFor("toggle-read", in: app)
        expectation(for: NSPredicate(format: "label == %@", "Mark unread"), evaluatedWith: toggle)
        waitForExpectations(timeout: 8)
        tap(toggle)
        expectation(for: NSPredicate(format: "label == %@", "Mark read"), evaluatedWith: toggle)
        waitForExpectations(timeout: 8)

        let back = app.navigationBars.buttons["Lantern Notes"]
        if back.waitForExistence(timeout: 3) {
            back.tap()
        } else {
            app.navigationBars.buttons.element(boundBy: 0).tap()
        }

        let row = waitFor("article-row-Frosted morning", in: app)
        expectation(for: unread, evaluatedWith: row)
        waitForExpectations(timeout: 8)
    }

    func testAddSheetRejectsANonURL() throws {
        let app = launch()
        let add = waitFor("add-feed", in: app)
        XCTAssertTrue(add.waitForExistence(timeout: 20))
        tap(add)

        let field = app.textFields["feed-url-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 8))
        tap(field)
        field.typeText("not a url")
        let go = app.keyboards.buttons["Go"]
        if go.waitForExistence(timeout: 2) {
            tap(go)
        } else {
            tap(waitFor("add-feed-confirm", in: app))
        }

        let error = waitFor("add-feed-error", in: app)
        XCTAssertTrue(error.waitForExistence(timeout: 8))
        XCTAssertTrue(error.label.contains("http://"))
    }

    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing"]
        app.launch()
        return app
    }

    private func waitFor(_ identifier: String, in app: XCUIApplication, timeout: TimeInterval = 8) -> XCUIElement {
        let candidates = [
            app.buttons[identifier],
            app.textFields[identifier],
            app.cells[identifier],
            app.staticTexts[identifier],
            app.descendants(matching: .any)[identifier]
        ]
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if let match = candidates.first(where: \.exists) {
                return match
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        }
        return app.descendants(matching: .any)[identifier]
    }

    private func tap(_ element: XCUIElement) {
        if element.isHittable {
            element.tap()
        } else {
            element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }
    }
}
