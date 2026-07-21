import SwiftData

enum ModelContainerFactory {
    static func make(isStoredInMemoryOnly: Bool = false) throws -> ModelContainer {
        let schema = Schema([
            DeckRecord.self,
            CardRecord.self,
            ReviewRecord.self
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: isStoredInMemoryOnly)

        return try ModelContainer(for: schema, configurations: [configuration])
    }
}
