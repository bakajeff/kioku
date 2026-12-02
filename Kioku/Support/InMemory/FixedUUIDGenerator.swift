#if DEBUG
import Foundation

nonisolated struct FixedUUIDGenerator: UUIDGenerator {
    let uuid: UUID

    func generate() -> UUID {
        uuid
    }
}
#endif
