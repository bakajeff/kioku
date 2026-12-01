import Foundation
@testable import Kioku

nonisolated struct FixedUUIDGenerator: UUIDGenerator {
    let uuid: UUID

    func generate() -> UUID {
        uuid
    }
}
