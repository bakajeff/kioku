import Foundation
@testable import Kioku

struct FixedUUIDGenerator: UUIDGenerator {
    let uuid: UUID

    func generate() -> UUID {
        uuid
    }
}
