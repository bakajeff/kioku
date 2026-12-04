import Foundation
import SwiftData
import Testing
@testable import Kioku

/// `Fixtures/KiokuV1.store` is a real store written by the app before the schema was versioned, and
/// `Fixtures/KiokuV2.store` one written with formatted cards. Both must keep opening, with all their
/// data, through every future schema version.
@MainActor
struct SchemaMigrationTests {
    @Test func opensAStoreWrittenBeforeVersioningWithoutLosingData() async throws {
        let container = try ModelContainerFactory.make(url: try copyOfFixture(named: "KiokuV1"))
        let context = ModelContext(container)

        let decks = try await SwiftDataDeckRepository(modelContext: context).allDecks()
        let deck = try #require(decks.first)
        #expect(decks.count == 1)
        #expect(deck.name == "Japanese")
        #expect(deck.speechLanguage == .japaneseJapan)

        let cards = try await SwiftDataCardRepository(modelContext: context).cards(deckID: deck.id)
        #expect(Set(cards.map(\.front)) == ["猫", "犬"])
        let cat = try #require(cards.first { $0.front == "猫" })
        #expect(cat.back == "Cat")
        #expect(cat.scheduling.dueDate == Date(timeIntervalSince1970: 50_000))

        let reviews = try await SwiftDataReviewHistoryRepository(modelContext: context).reviews(cardID: cat.id)
        #expect(reviews.count == 1)
    }

    @Test func migratesCardsFromBeforeFormattingAsUnformattedText() async throws {
        let context = ModelContext(try ModelContainerFactory.make(url: try copyOfFixture(named: "KiokuV1")))
        let deck = try #require(try await SwiftDataDeckRepository(modelContext: context).allDecks().first)

        let cards = try await SwiftDataCardRepository(modelContext: context).cards(deckID: deck.id)

        #expect(cards.count == 2)
        #expect(cards.allSatisfy { $0.front.isUnformatted && $0.back.isUnformatted })
    }

    @Test func opensAStoreWithFormattedCardsWithoutLosingData() async throws {
        let context = ModelContext(try ModelContainerFactory.make(url: try copyOfFixture(named: "KiokuV2")))

        let deck = try #require(try await SwiftDataDeckRepository(modelContext: context).allDecks().first)
        #expect(deck.name == "Japanese")

        let cards = try await SwiftDataCardRepository(modelContext: context).cards(deckID: deck.id)
        #expect(Set(cards.map(\.front.plainText)) == ["猫", "犬"])
        let cat = try #require(cards.first { $0.front.plainText == "猫" })
        #expect(cat.front.runs == [.init("猫", formatting: TextFormatting(style: [.bold, .underline], size: .title, color: .red))])
        #expect(cat.back.runs == [.init("A "), .init("cat", formatting: TextFormatting(style: .italic, highlight: .yellow))])
        #expect(cat.scheduling.dueDate == Date(timeIntervalSince1970: 50_000))
        let dog = try #require(cards.first { $0.front.plainText == "犬" })
        #expect(dog.back == "Dog")

        let reviews = try await SwiftDataReviewHistoryRepository(modelContext: context).reviews(cardID: cat.id)
        #expect(reviews.count == 1)
    }

    @Test func keepsWritingToAStoreWrittenBeforeVersioning() async throws {
        let url = try copyOfFixture(named: "KiokuV1")
        let deckRepository = SwiftDataDeckRepository(modelContext: ModelContext(try ModelContainerFactory.make(url: url)))
        try await deckRepository.save(makeDeck(idValue: 99, name: "Spanish"))

        let reopened = SwiftDataDeckRepository(modelContext: ModelContext(try ModelContainerFactory.make(url: url)))
        #expect(try await reopened.allDecks().map(\.name).sorted() == ["Japanese", "Spanish"])
    }

    @Test func migrationPlanEndsAtTheCurrentSchema() throws {
        let lastSchema = try #require(KiokuMigrationPlan.schemas.last)
        #expect(ObjectIdentifier(lastSchema) == ObjectIdentifier(CurrentSchema.self))
    }

    @Test func schemaVersionsAreInAscendingOrder() {
        let versions = KiokuMigrationPlan.schemas.map { schema in
            [schema.versionIdentifier.major, schema.versionIdentifier.minor, schema.versionIdentifier.patch]
        }
        #expect(versions == versions.sorted { $0.lexicographicallyPrecedes($1) })
    }

    /// Opens a copy so tests never change the fixture in the test bundle.
    private func copyOfFixture(named name: String) throws -> URL {
        let fixture = try #require(Bundle(for: FixtureBundleToken.self).url(forResource: name, withExtension: "store"))
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let copy = directory.appending(path: "Kioku.store")
        try FileManager.default.copyItem(at: fixture, to: copy)
        return copy
    }
}

private final class FixtureBundleToken {}
