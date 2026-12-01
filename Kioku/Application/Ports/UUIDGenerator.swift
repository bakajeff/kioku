import Foundation

nonisolated protocol UUIDGenerator: Sendable {
    func generate() -> UUID
}
