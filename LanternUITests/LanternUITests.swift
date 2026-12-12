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

        let list = waitFor("article-list", in: app)
        XCTAssertTrue(list.waitForExistence(timeout: 8))
        XCTAssertTrue(rowLabelContains("Unread", identifier: "article-row-Frosted morning", in: app, timeout: 12))
    }

    func testStarArchiveAndStarredTab() throws {
        let app = launch()
        openSeedArticle(app)

        let star = waitFor("star-article", in: app)
        XCTAssertTrue(star.waitForExistence(timeout: 8))
        expectation(for: NSPredicate(format: "label == %@", "Star"), evaluatedWith: star)
        waitForExpectations(timeout: 8)
        tap(star)

        let unstar = waitFor("star-article", in: app)
        expectation(for: NSPredicate(format: "label == %@", "Unstar"), evaluatedWith: unstar)
        waitForExpectations(timeout: 8)

        tap(waitFor("archive-article", in: app))

        let list = waitFor("article-list", in: app)
        XCTAssertTrue(list.waitForExistence(timeout: 8))
        let gone = app.descendants(matching: .any)["article-row-Frosted morning"]
        XCTAssertFalse(gone.waitForExistence(timeout: 3))

        goBack(app, title: "Feeds")
        openTab("Starred", in: app)

        XCTAssertTrue(rowLabelContains("Starred", identifier: "article-row-Frosted morning", in: app, timeout: 12))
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
        let star = waitFor("star-article", in: app)
        XCTAssertTrue(star.waitForExistence(timeout: 8))
        let archive = waitFor("archive-article", in: app)
        XCTAssertTrue(archive.waitForExistence(timeout: 8))
        capture("03-reader")
        tap(star)
        let unstar = waitFor("star-article", in: app)
        expectation(for: NSPredicate(format: "label == %@", "Unstar"), evaluatedWith: unstar)
        waitForExpectations(timeout: 8)

        goBack(app, title: "Lantern Notes")
        goBack(app, title: "Feeds")

        let add = waitFor("add-feed", in: app)
        XCTAssertTrue(add.waitForExistence(timeout: 8))
        tap(add)
        let field = app.textFields["feed-url-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 8))
        capture("04-add-feed")
        tap(waitFor("add-feed-cancel", in: app))

        openTab("Starred", in: app)
        let starred = waitFor("article-row-Frosted morning", in: app)
        XCTAssertTrue(starred.waitForExistence(timeout: 8))
        capture("05-starred")

        openTab("Search", in: app)
        let search = searchField(in: app)
        XCTAssertTrue(search.waitForExistence(timeout: 8))
        tap(search)
        search.typeText("Frosted")
        let submit = app.keyboards.buttons["Search"]
        if submit.waitForExistence(timeout: 2) {
            tap(submit)
        }
        let result = waitFor("article-row-Frosted morning", in: app)
        XCTAssertTrue(result.waitForExistence(timeout: 8))
        RunLoop.current.run(until: Date().addingTimeInterval(0.8))
        capture("06-search")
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

    private func openSeedArticle(_ app: XCUIApplication) {
        let feed = waitFor("feed-row-Lantern Notes", in: app)
        XCTAssertTrue(feed.waitForExistence(timeout: 20))
        tap(feed)
        let article = waitFor("article-row-Frosted morning", in: app)
        XCTAssertTrue(article.waitForExistence(timeout: 8))
        tap(article)
        XCTAssertTrue(waitFor("article-title", in: app).waitForExistence(timeout: 8))
    }

    private func openTab(_ name: String, in app: XCUIApplication) {
        let inBar = app.tabBars.buttons[name]
        if inBar.waitForExistence(timeout: 4) {
            tap(inBar)
            return
        }
        let button = app.buttons[name]
        XCTAssertTrue(button.waitForExistence(timeout: 4))
        tap(button)
    }

    private func searchField(in app: XCUIApplication) -> XCUIElement {
        let deadline = Date().addingTimeInterval(8)
        while Date() < deadline {
            let candidates = [
                app.searchFields["Titles and excerpts"],
                app.searchFields["Search"],
                app.textFields["Titles and excerpts"],
                app.searchFields.firstMatch
            ]
            if let match = candidates.first(where: { $0.exists && $0.isHittable }) {
                return match
            }
            if let match = candidates.first(where: \.exists) {
                return match
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        }
        return app.searchFields.firstMatch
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
        let body = app.staticTexts["article-body"]
        if body.waitForExistence(timeout: 2) {
            body.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.35)).tap()
        }
        let deadline = Date().addingTimeInterval(3)
        while Date() < deadline && (app.buttons["Mark read"].exists || app.buttons["Mark unread"].exists) {
            if body.exists {
                body.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.7)).tap()
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.3))
        }
    }

    private func rowLabelContains(_ needle: String, identifier: String, in app: XCUIApplication, timeout: TimeInterval) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            let row = app.descendants(matching: .any)[identifier]
            if row.exists, row.label.contains(needle) {
                return true
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.3))
        }
        return false
    }

    private func goBack(_ app: XCUIApplication, title: String) {
        let custom = app.buttons["reader-back"]
        if custom.exists, custom.isHittable {
            tap(custom)
            if app.buttons["Mark read"].exists || app.buttons["Mark unread"].exists {
                RunLoop.current.run(until: Date().addingTimeInterval(0.3))
                if custom.isHittable {
                    tap(custom)
                }
            }
            return
        }
        let matches = app.navigationBars.buttons.matching(NSPredicate(format: "label == %@", title))
        if matches.firstMatch.waitForExistence(timeout: 2) {
            let count = matches.count
            let hittable = (0..<count).map { matches.element(boundBy: $0) }.first(where: \.isHittable)
            tap(hittable ?? matches.firstMatch)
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
