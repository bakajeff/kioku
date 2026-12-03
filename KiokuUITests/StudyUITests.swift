import XCTest

final class StudyUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testStudyingEveryDueCardCompletesTheSession() {
        let app = XCUIApplication.launchKioku()
        startStudyingAll(in: app)

        answerCurrentCard(with: "easy", in: app)
        answerCurrentCard(with: "easy", in: app)

        XCTAssertTrue(app.element("study.finished").waitForExistence(timeout: 5))
        app.buttons["Done"].tap()
        XCTAssertTrue(app.staticTexts["All caught up"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testRevealingShowsTheBackOfTheCard() {
        let app = XCUIApplication.launchKioku()
        startStudyingAll(in: app)

        XCTAssertFalse(app.staticTexts["study.card.back"].exists)
        app.buttons["study.revealAnswer"].tap()

        XCTAssertTrue(app.staticTexts["study.card.back"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["study.rating.good"].exists)
    }

    @MainActor
    func testMissedCardsComeBackAfterABreak() {
        let app = XCUIApplication.launchKioku()
        startStudyingAll(in: app)

        answerCurrentCard(with: "again", in: app)
        answerCurrentCard(with: "easy", in: app)

        XCTAssertTrue(app.element("study.waiting").waitForExistence(timeout: 5))
    }

    @MainActor
    func testClosingTheSessionKeepsUnreviewedCardsDue() {
        let app = XCUIApplication.launchKioku()
        startStudyingAll(in: app)

        app.buttons["study.close"].tap()

        XCTAssertTrue(app.staticTexts["2 cards due"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func startStudyingAll(in app: XCUIApplication) {
        let studyAll = app.buttons["deckList.studyAll"]
        XCTAssertTrue(studyAll.waitForExistence(timeout: 5))
        studyAll.tap()
        XCTAssertTrue(app.buttons["study.revealAnswer"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func answerCurrentCard(with rating: String, in app: XCUIApplication) {
        let reveal = app.buttons["study.revealAnswer"]
        XCTAssertTrue(reveal.waitForExistence(timeout: 5))
        reveal.tap()
        let ratingButton = app.buttons["study.rating.\(rating)"]
        XCTAssertTrue(ratingButton.waitForExistence(timeout: 5))
        ratingButton.tap()
    }
}
