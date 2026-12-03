#if DEBUG
import Foundation
import SwiftData

/// Launch arguments understood by debug builds. `KiokuUITests` passes them when it starts the app.
enum UITestLaunchArgument {
    /// Starts the app with an in-memory store holding `UITestSeed`, and shows onboarding again.
    static let uiTesting = "-ui-testing"
}

/// The data every UI test starts from. Both cards are already due.
enum UITestSeed {
    static let deckName = "Spanish"
    static let cards = [("Hola", "Hello"), ("Gracias", "Thank you")]
}

extension AppContainer {
    static var isUITesting: Bool {
        ProcessInfo.processInfo.arguments.contains(UITestLaunchArgument.uiTesting)
    }

    /// True while the app is only hosting `KiokuTests`. XCTest sets this variable in the host
    /// process before the app launches.
    static var isHostingUnitTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }

    /// An empty in-memory store for the unit-test host, so running the tests never opens, and
    /// never migrates, the data saved on the simulator.
    static func makeForUnitTestHost() throws -> AppContainer {
        try AppContainer(modelContainer: ModelContainerFactory.make(isStoredInMemoryOnly: true))
    }

    /// An in-memory store seeded with `UITestSeed`, so each UI test starts from the same state
    /// and never touches the data saved on the simulator.
    static func makeForUITesting() throws -> AppContainer {
        UserDefaults.standard.removeObject(forKey: "onboarding.hasCompleted")

        let modelContainer = try ModelContainerFactory.make(isStoredInMemoryOnly: true)
        let context = ModelContext(modelContainer)
        let now = Date.now
        let deck = Deck(
            id: UUID(),
            name: UITestSeed.deckName,
            speechLanguage: .spanishSpain,
            createdAt: now,
            updatedAt: now,
            isArchived: false
        )
        context.insert(DeckMapper.toRecord(deck))

        for (front, back) in UITestSeed.cards {
            let createdAt = now.addingTimeInterval(-60)
            let card = Card(
                id: UUID(),
                deckID: deck.id,
                front: front,
                back: back,
                createdAt: createdAt,
                updatedAt: createdAt
            )
            context.insert(CardMapper.toRecord(card))
        }
        try context.save()

        return try AppContainer(modelContainer: modelContainer)
    }
}
#endif
