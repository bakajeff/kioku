import Foundation
import OSLog

/// Loggers for the places where an error stops travelling up the stack: the app entry point,
/// the view models that turn errors into messages, and the adapters that replace one error with
/// another. Domain and application code only throw, so they don't log.
///
/// Read the logs in Console.app, or with:
/// `xcrun simctl spawn booted log stream --predicate 'subsystem == "probablyworks.Kioku"'`
nonisolated extension Logger {
    private static let subsystem = Bundle.main.bundleIdentifier ?? "Kioku"

    static let app = Logger(subsystem: subsystem, category: "app")
    static let decks = Logger(subsystem: subsystem, category: "decks")
    static let cards = Logger(subsystem: subsystem, category: "cards")
    static let study = Logger(subsystem: subsystem, category: "study")
    static let scheduling = Logger(subsystem: subsystem, category: "scheduling")
    static let speech = Logger(subsystem: subsystem, category: "speech")

    /// Logs a failed action. The error's type, domain and code are public so a log from someone's
    /// device is useful; its description stays private because it may contain card text or paths.
    func failure(_ action: String, _ error: any Error) {
        let nsError = error as NSError
        self.error(
            """
            \(action, privacy: .public) failed: \
            \(String(reflecting: type(of: error)), privacy: .public) \
            [\(nsError.domain, privacy: .public) \(nsError.code, privacy: .public)] \
            \(error, privacy: .private)
            """
        )
    }
}
