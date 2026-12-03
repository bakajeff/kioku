import XCTest

final class DeckDetailUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func launchInSpanishDeck() -> XCUIApplication {
        let app = XCUIApplication.launchKioku()
        app.openSpanishDeck()
        return app
    }

    @MainActor
    func testShowsTheDecksCards() {
        let app = launchInSpanishDeck()
        XCTAssertTrue(app.row(startingWith: "Hola").waitForExistence(timeout: 5))
        XCTAssertTrue(app.row(startingWith: "Gracias").exists)
        XCTAssertTrue(app.staticTexts["2 cards · 2 due"].exists)
    }

    @MainActor
    func testAddingACardShowsItInTheDeck() {
        let app = launchInSpanishDeck()
        app.buttons["deckDetail.newCard"].tap()

        let frontField = app.textViews["cardEditor.front"].exists
            ? app.textViews["cardEditor.front"]
            : app.textFields["cardEditor.front"]
        XCTAssertTrue(frontField.waitForExistence(timeout: 5))
        frontField.typeText("Adiós")
        let backField = app.textViews["cardEditor.back"].exists
            ? app.textViews["cardEditor.back"]
            : app.textFields["cardEditor.back"]
        backField.tap()
        backField.typeText("Goodbye")
        app.buttons["cardEditor.save"].tap()

        XCTAssertTrue(app.row(startingWith: "Adiós").waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["3 cards · 3 due"].exists)
    }

    @MainActor
    func testOpeningACardShowsItsDetails() {
        let app = launchInSpanishDeck()
        let row = app.row(startingWith: "Hola")
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()

        let front = app.staticTexts["cardDetails.front"]
        XCTAssertTrue(front.waitForExistence(timeout: 5))
        XCTAssertEqual(front.label, "Hola")
        XCTAssertEqual(app.staticTexts["cardDetails.back"].label, "Hello")
    }
}
