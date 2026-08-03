import Foundation

protocol Clock: Sendable {
    nonisolated var now: Date { get }
}
