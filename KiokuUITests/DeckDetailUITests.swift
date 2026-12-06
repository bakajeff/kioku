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

        let frontField = app.textViews["cardEditor.front"]
        XCTAssertTrue(frontField.waitForExistence(timeout: 5))
        frontField.typeText("Adiós")
        let backField = app.textViews["cardEditor.back"]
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

    @MainActor
    func testRenamingTheDeckFromInsideIt() {
        let app = launchInSpanishDeck()
        app.openMoreMenu()
        app.buttons["Edit Deck"].tap()

        let nameField = app.textFields["deckEditor.name"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 5))
        nameField.replaceText(with: "Español")
        app.buttons["deckEditor.save"].tap()

        XCTAssertTrue(app.navigationBars["Español"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testDeletingTheDeckFromInsideItReturnsToTheList() {
        let app = launchInSpanishDeck()
        app.openMoreMenu()
        app.buttons["Delete Deck"].tap()

        let confirm = app.buttons["Delete Deck"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()

        XCTAssertTrue(app.navigationBars["Decks"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.spanishDeck.exists)
    }

    @MainActor
    func testEditingACardFromItsDetails() {
        let app = launchInSpanishDeck()
        let row = app.row(startingWith: "Hola")
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()

        let editButton = app.buttons["cardDetails.edit"]
        XCTAssertTrue(editButton.waitForExistence(timeout: 5))
        editButton.tap()

        let backField = app.textViews["cardEditor.back"]
        XCTAssertTrue(backField.waitForExistence(timeout: 5))
        // Where the tap leaves the insertion point doesn't matter: only that the new text is saved.
        backField.tap()
        backField.typeText("Hi")
        app.buttons["cardEditor.save"].tap()

        let back = app.staticTexts["cardDetails.back"]
        XCTAssertTrue(back.waitForExistence(timeout: 5))
        XCTAssertTrue(back.label.contains("Hi"))
        XCTAssertTrue(back.label.contains("Hello"))
    }

    @MainActor
    func testAddingSeveralCardsInARow() {
        let app = launchInSpanishDeck()
        app.buttons["deckDetail.newCard"].tap()

        let frontField = app.textViews["cardEditor.front"]
        let backField = app.textViews["cardEditor.back"]
        XCTAssertTrue(frontField.waitForExistence(timeout: 5))

        for (front, back) in [("Uno", "One"), ("Dos", "Two")] {
            frontField.tap()
            frontField.typeText(front)
            backField.tap()
            backField.typeText(back)
            app.buttons["cardEditor.saveAndAddAnother"].tap()
            XCTAssertTrue(app.descendants(matching: .any)["cardEditor.addedNotice"].waitForExistence(timeout: 5))
        }

        frontField.tap()
        frontField.typeText("Tres")
        app.buttons["cardEditor.save"].tap()

        XCTAssertTrue(app.row(startingWith: "Tres").waitForExistence(timeout: 5))
        XCTAssertTrue(app.row(startingWith: "Uno").exists)
        XCTAssertTrue(app.row(startingWith: "Dos").exists)
        XCTAssertTrue(app.staticTexts["5 cards · 5 due"].exists)
    }

    @MainActor
    func testCancellingAsksBeforeDiscardingTheCard() {
        let app = launchInSpanishDeck()
        app.buttons["deckDetail.newCard"].tap()

        let frontField = app.textViews["cardEditor.front"]
        XCTAssertTrue(frontField.waitForExistence(timeout: 5))
        frontField.typeText("Adiós")
        app.buttons["cardEditor.cancel"].tap()

        let discard = app.buttons["cardEditor.discard"].firstMatch
        XCTAssertTrue(discard.waitForExistence(timeout: 5))
        discard.tap()

        XCTAssertTrue(app.row(startingWith: "Hola").waitForExistence(timeout: 5))
        XCTAssertFalse(app.row(startingWith: "Adiós").exists)
        XCTAssertTrue(app.staticTexts["2 cards · 2 due"].exists)
    }

    @MainActor
    func testPreviewingTheCardBeforeSaving() {
        let app = launchInSpanishDeck()
        app.buttons["deckDetail.newCard"].tap()

        let frontField = app.textViews["cardEditor.front"]
        XCTAssertTrue(frontField.waitForExistence(timeout: 5))
        frontField.typeText("Adiós")
        app.buttons["cardEditor.preview"].tap()

        let front = app.staticTexts["study.card.front"]
        XCTAssertTrue(front.waitForExistence(timeout: 5))
        XCTAssertEqual(front.label, "Adiós")
        app.buttons["cardPreview.done"].tap()

        XCTAssertTrue(frontField.waitForExistence(timeout: 5))
    }
}
