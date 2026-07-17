import Foundation

struct SystemUUIDGenerator: UUIDGenerator {
    func generate() -> UUID {
        UUID()
    }
}
