import XCTest

@MainActor
extension XCUIApplication {
    /// Launches Kioku against an in-memory store seeded with the "Spanish" deck and two due cards.
    ///
    /// The `-ui-testing` argument mirrors `UITestLaunchArgument.uiTesting` in the app. UI tests run
    /// in their own process and can't import the app, so the string is repeated here.
    static func launchKioku(showingOnboarding: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        if !showingOnboarding {
            app.launchArguments += ["-onboarding.hasCompleted", "YES"]
        }
        app.launch()
        return app
    }

    /// The seeded deck's row in the deck list.
    var spanishDeck: XCUIElement {
        buttons["Spanish"]
    }

    /// A list row whose accessibility label starts with `text`, such as a card's front.
    func row(startingWith text: String) -> XCUIElement {
        buttons.matching(NSPredicate(format: "label BEGINSWITH %@", text)).firstMatch
    }

    /// Any element with this accessibility identifier, whatever its type. Views such as
    /// `ContentUnavailableView` don't expose a stable element type.
    func element(_ identifier: String) -> XCUIElement {
        descendants(matching: .any)[identifier].firstMatch
    }

    /// Opens the seeded deck from the deck list.
    func openSpanishDeck() {
        XCTAssertTrue(spanishDeck.waitForExistence(timeout: 5))
        spanishDeck.tap()
    }

    /// Opens the navigation bar's More menu, which the system builds from secondary actions.
    func openMoreMenu() {
        let more = navigationBars.buttons["More"]
        XCTAssertTrue(more.waitForExistence(timeout: 5))
        more.tap()
    }
}

@MainActor
extension XCUIElement {
    /// Replaces the text field's contents with `text`.
    func replaceText(with text: String) {
        tap()
        let currentText = value as? String ?? ""
        typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: currentText.count))
        typeText(text)
    }
}
