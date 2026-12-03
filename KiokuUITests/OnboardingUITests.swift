import XCTest

final class OnboardingUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testContinueDismissesOnboardingAndShowsDecks() {
        let app = XCUIApplication.launchKioku(showingOnboarding: true)

        let continueButton = app.buttons["onboarding.continue"]
        XCTAssertTrue(continueButton.waitForExistence(timeout: 5))
        continueButton.tap()

        XCTAssertTrue(app.spanishDeck.waitForExistence(timeout: 5))
        XCTAssertFalse(continueButton.exists)
    }
}
