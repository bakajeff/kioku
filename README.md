# Kioku

Kioku is a native iOS flashcard app built around spaced repetition. It is a portfolio project focused on clean architecture, reliable local persistence, Swift concurrency, automated testing, and an interface inspired by Apple apps.

## Features

- Create, edit, and delete decks and cards.
- Review cards with Again, Hard, Good, and Easy ratings.
- Schedule reviews with the FSRS algorithm.
- Reintroduce failed cards during the same study session.
- Show the next interval before a rating is selected.
- Track review history and scheduling details.
- Read card fronts aloud with deck-specific TTS languages.
- Store all data locally with SwiftData.
- Support English and Brazilian Portuguese.
- Present a native onboarding experience on first launch.

## Architecture

The project follows a layered architecture with dependency inversion:

- **Domain** contains entities, value objects, and business rules without framework dependencies.
- **Application** contains use cases, ports, read models, and study-session orchestration.
- **Infrastructure** implements persistence, FSRS scheduling, and text-to-speech adapters.
- **Features** contains SwiftUI views and observable view models.
- **App** provides dependency composition through `AppContainer`.

Dependencies point toward the domain and application layers. Framework-specific code remains behind protocols defined by the application layer.

## Technical Notes

- FSRS is isolated behind `SchedulingEngine`, keeping the scheduling library out of the UI and domain layers.
- `ReviewTransaction` updates a card and creates its review history entry atomically, with rollback on failure.
- Deleting a card or deck also removes its related review history to prevent orphaned records.
- `StudySession` and `ReviewInProgressTracker` use actors to protect mutable state across concurrency boundaries.
- Time and UUID generation are injected where deterministic behavior is required.
- SwiftUI previews use in-memory dependencies instead of accessing SwiftData directly.

## Tech Stack

- SwiftUI
- Observation
- Swift Concurrency
- SwiftData
- AVFoundation
- Swift Testing
- [swift-fsrs](https://github.com/open-spaced-repetition/swift-fsrs)

## Testing

The test suite contains 186 tests across 34 suites. It covers domain rules, use cases, persistence behavior, scheduling integration, study-session state, and presentation logic.

Run the tests from Xcode with `Product > Test`, or from the command line:

```bash
xcodebuild test \
  -project Kioku.xcodeproj \
  -scheme Kioku \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```

## Run Locally

Requirements:

- Xcode 26.6 or later
- iOS 26.5 simulator or device

Steps:

1. Clone the repository.
2. Open `Kioku.xcodeproj` in Xcode.
3. Select an iOS simulator or device.
4. Build and run the `Kioku` scheme.

No account, backend, or API key is required.

## Project Structure

```text
Kioku/
├── App/               # App entry point and dependency composition
├── Domain/            # Entities and business rules
├── Application/       # Use cases, ports, read models, and session logic
├── Infrastructure/    # SwiftData, FSRS, and TTS adapters
├── Features/          # SwiftUI screens and view models
└── Support/Previews/  # Preview fixtures and in-memory dependencies

KiokuTests/
├── DomainTests/
├── ApplicationTests/
├── InfrastructureTests/
├── FeatureTests/
└── TestSupport/
```

## Scope

Kioku is designed as a portfolio project rather than an App Store release. Authentication, cloud synchronization, collaboration, analytics, and remote services are intentionally outside its scope.
