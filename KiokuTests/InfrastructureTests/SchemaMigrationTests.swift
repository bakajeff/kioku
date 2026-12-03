import Foundation
import SwiftData
import Testing
@testable import Kioku

/// `Fixtures/KiokuV1.store` is a real store written by the app before the schema was versioned.
/// It must keep opening, with all its data, through every future schema version.
@MainActor
struct SchemaMigrationTests {
    @Test func opensAStoreWrittenBeforeVersioningWithoutLosingData() async throws {
        let container = try ModelContainerFactory.make(url: try copyOfV1Fixture())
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

    @Test func keepsWritingToAStoreWrittenBeforeVersioning() async throws {
        let url = try copyOfV1Fixture()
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
    private func copyOfV1Fixture() throws -> URL {
        let fixture = try #require(Bundle(for: FixtureBundleToken.self).url(forResource: "KiokuV1", withExtension: "store"))
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let copy = directory.appending(path: "Kioku.store")
        try FileManager.default.copyItem(at: fixture, to: copy)
        return copy
    }
}

private final class FixtureBundleToken {}
