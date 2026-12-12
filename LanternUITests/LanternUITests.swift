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

        let toggle = openReadToggle(in: app)
        expectation(for: NSPredicate(format: "label == %@", "Mark unread"), evaluatedWith: toggle)
        waitForExpectations(timeout: 8)
        tap(toggle)

        let marked = openReadToggle(in: app)
        expectation(for: NSPredicate(format: "label == %@", "Mark read"), evaluatedWith: marked)
        waitForExpectations(timeout: 8)
        dismissReaderMenu(in: app)
        goBack(app, title: "Lantern Notes")

        let row = waitFor("article-row-Frosted morning", in: app)
        expectation(for: unread, evaluatedWith: row)
        waitForExpectations(timeout: 8)
    }

    func testCapturesMainScreens() throws {
        let app = launch()

        let feed = waitFor("feed-row-Lantern Notes", in: app)
        XCTAssertTrue(feed.waitForExistence(timeout: 20))
        capture("01-feed-list")

        tap(feed)
        let article = waitFor("article-row-Frosted morning", in: app)
        XCTAssertTrue(article.waitForExistence(timeout: 8))
        capture("02-article-list")

        tap(article)
        let title = waitFor("article-title", in: app)
        XCTAssertTrue(title.waitForExistence(timeout: 8))
        XCTAssertEqual(title.label, "Frosted morning")
        capture("03-reader")

        goBack(app, title: "Lantern Notes")
        goBack(app, title: "Lantern")

        let add = waitFor("add-feed", in: app)
        XCTAssertTrue(add.waitForExistence(timeout: 8))
        tap(add)
        let field = app.textFields["feed-url-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 8))
        capture("04-add-feed")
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

    private func capture(_ name: String) {
        RunLoop.current.run(until: Date().addingTimeInterval(0.6))
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func openReadToggle(in app: XCUIApplication) -> XCUIElement {
        let more = waitFor("reader-more", in: app)
        XCTAssertTrue(more.waitForExistence(timeout: 8))
        tap(more)
        let deadline = Date().addingTimeInterval(8)
        while Date() < deadline {
            let candidates = [
                app.buttons["toggle-read"],
                app.menuItems["toggle-read"],
                app.buttons["Mark unread"],
                app.menuItems["Mark unread"],
                app.buttons["Mark read"],
                app.menuItems["Mark read"],
                app.descendants(matching: .any)["toggle-read"]
            ]
            if let match = candidates.first(where: \.exists) {
                return match
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        }
        return app.descendants(matching: .any)["toggle-read"]
    }

    private func dismissReaderMenu(in app: XCUIApplication) {
        let title = app.staticTexts["article-title"]
        if title.exists {
            title.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.5)).tap()
        }
    }

    private func goBack(_ app: XCUIApplication, title: String) {
        let titled = app.navigationBars.buttons[title]
        if titled.waitForExistence(timeout: 2) {
            tap(titled)
            return
        }
        let custom = app.buttons["reader-back"]
        if custom.waitForExistence(timeout: 2) {
            tap(custom)
            return
        }
        let back = app.navigationBars.buttons.element(boundBy: 0)
        XCTAssertTrue(back.waitForExistence(timeout: 4))
        tap(back)
    }

    private func tap(_ element: XCUIElement) {
        if element.isHittable {
            element.tap()
        } else {
            element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }
    }
}
