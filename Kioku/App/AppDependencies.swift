import Foundation
import SwiftData

/// The adapter behind every port the use cases need. The app runs on SwiftData, FSRS and
/// AVFoundation; previews use the in-memory adapters in `Support`.
@MainActor
struct AppDependencies {
    let deckRepository: any DeckRepository
    let cardRepository: any CardRepository
    let reviewHistoryRepository: any ReviewHistoryRepository
    let reviewTransaction: any ReviewTransaction
    let schedulingEngine: any SchedulingEngine
    let speechSynthesizer: any SpeechSynthesizer
    let voiceCatalog: any VoiceCatalog
    let clock: any Clock
    let uuidGenerator: any UUIDGenerator
}

extension AppDependencies {
    /// The real adapters. The repositories and the review transaction share one context, so a
    /// review and the card it changes are saved together.
    static func live(modelContainer: ModelContainer) throws -> AppDependencies {
        let modelContext = ModelContext(modelContainer)

        return AppDependencies(
            deckRepository: SwiftDataDeckRepository(modelContext: modelContext),
            cardRepository: SwiftDataCardRepository(modelContext: modelContext),
            reviewHistoryRepository: SwiftDataReviewHistoryRepository(modelContext: modelContext),
            reviewTransaction: SwiftDataReviewTransaction(modelContext: modelContext),
            schedulingEngine: FSRSSchedulingEngine(configuration: try SchedulerConfiguration()),
            speechSynthesizer: AppleSpeechSynthesizer(),
            voiceCatalog: SystemVoiceCatalog(),
            clock: SystemClock(),
            uuidGenerator: SystemUUIDGenerator()
        )
    }
}
