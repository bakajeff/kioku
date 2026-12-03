import XCTest

final class DeckListUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testShowsSeededDeckAndItsDueCards() {
        let app = XCUIApplication.launchKioku()
        XCTAssertTrue(app.spanishDeck.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["2 cards due"].exists)
    }

    @MainActor
    func testCreatingADeckAddsItToTheList() {
        let app = XCUIApplication.launchKioku()
        app.buttons["deckList.newDeck"].tap()

        let nameField = app.textFields["deckEditor.name"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 5))
        nameField.typeText("Japanese")
        app.buttons["deckEditor.save"].tap()

        XCTAssertTrue(app.buttons["Japanese"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testEditingADeckRenamesIt() {
        let app = XCUIApplication.launchKioku()
        XCTAssertTrue(app.spanishDeck.waitForExistence(timeout: 5))
        app.spanishDeck.press(forDuration: 1)
        app.buttons["Edit Deck"].tap()

        let nameField = app.textFields["deckEditor.name"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 5))
        nameField.replaceText(with: "Español")
        app.buttons["deckEditor.save"].tap()

        XCTAssertTrue(app.buttons["Español"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.spanishDeck.exists)
    }

    @MainActor
    func testSwipingToDeleteKeepsTheDeckUntilConfirmed() {
        let app = XCUIApplication.launchKioku()
        XCTAssertTrue(app.spanishDeck.waitForExistence(timeout: 5))
        app.spanishDeck.swipeLeft()
        app.buttons["Delete"].tap()

        let confirmButton = app.buttons["Delete Deck"].firstMatch
        XCTAssertTrue(confirmButton.waitForExistence(timeout: 5))
        XCTAssertTrue(app.spanishDeck.exists, "The deck must stay visible while the deletion is unconfirmed.")
        confirmButton.tap()

        XCTAssertTrue(app.element("deckList.empty").waitForExistence(timeout: 5))
    }

    @MainActor
    func testDeletingADeckAsksForConfirmationAndRemovesIt() {
        let app = XCUIApplication.launchKioku()
        XCTAssertTrue(app.spanishDeck.waitForExistence(timeout: 5))
        app.spanishDeck.press(forDuration: 1)
        app.buttons["Delete Deck"].tap()

        let confirmButton = app.buttons["Delete Deck"].firstMatch
        XCTAssertTrue(confirmButton.waitForExistence(timeout: 5))
        confirmButton.tap()

        XCTAssertTrue(app.element("deckList.empty").waitForExistence(timeout: 5))
        XCTAssertFalse(app.spanishDeck.exists)
    }
}
