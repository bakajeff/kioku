import Foundation
import OSLog

/// Loggers for the places where an error stops travelling up the stack: the app entry point,
/// the view models that turn errors into messages, and the adapters that replace one error with
/// another. Domain and application code only throw, so they don't log.
///
/// Call the logger directly at each site, so the console's source location points at the code
/// that failed. Keep the action as literal text, and pass the error as below:
///
///     Logger.decks.error("Load decks failed: \(error.logSummary, privacy: .public) \(error, privacy: .private)")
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
}

nonisolated extension Error {
    /// The error's type, domain and code: safe to log publicly, unlike its description, which may
    /// contain card text or file paths.
    var logSummary: String {
        let nsError = self as NSError
        return "\(String(reflecting: type(of: self))) [\(nsError.domain) \(nsError.code)]"
    }
}
