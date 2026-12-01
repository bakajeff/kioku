import Foundation

nonisolated struct SystemUUIDGenerator: UUIDGenerator {
    func generate() -> UUID {
        UUID()
    }
}
