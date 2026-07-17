import Foundation

protocol UUIDGenerator: Sendable {
    func generate() -> UUID
}
