# Kioku

Kioku is a native iPhone flashcard app built around spaced repetition. It is a portfolio project focused on clean architecture, reliable local persistence, Swift concurrency, automated testing, and an interface inspired by Apple apps.

## Features

- Create, edit, and delete decks and cards, from the lists or from inside a deck or card.
- Format card text with bold, italic, underline, strikethrough, text sizes and headings, predefined text colors, and a highlighter, from a bar above the keyboard.
- Add several cards in a row, preview a card as it will look when studying, and confirm before discarding unsaved changes.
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

- **Domain** contains entities, value objects, and business rules without framework dependencies or main-actor isolation.
- **Application** contains use cases, ports, read models, and study-session orchestration.
- **Infrastructure** implements persistence, FSRS scheduling, and text-to-speech adapters.
- **Features** contains SwiftUI views and observable view models.
- **App** defines `AppDependencies`, the adapter behind every port, picks the adapters at launch, and holds the app's loggers.
- **Support** holds in-memory adapters and fixtures shared by SwiftUI previews and tests.

Dependencies point toward the domain and application layers. Framework-specific code remains behind protocols defined by the application layer.

## Technical Notes

- FSRS is isolated behind `SchedulingEngine`, keeping the scheduling library out of the UI and domain layers.
- `ReviewTransaction` updates a card and creates its review history entry atomically, with rollback on failure.
- Deleting a card or deck also removes its related review history to prevent orphaned records.
- `StudySession` is an actor that owns the session's queues, and turns away a second answer while the first is still being saved.
- The app target uses main-actor isolation by default; domain types and ports are `nonisolated` so actors can use them freely.
- Deck summaries count cards in SQLite with `fetchCount` instead of loading them, and are only recounted when cards may have changed.
- Card text is stored as `RichText`, a domain value made of styled runs. The editor converts it to and from `AttributedString`, and a custom `AttributedTextFormattingDefinition` limits the rich `TextEditor` to the formatting the app can store.
- Time and UUID generation are injected where deterministic behavior is required.
- SwiftUI previews and tests share the same in-memory dependencies instead of accessing SwiftData directly.
- Screens receive a `ViewModelFactory` through their initializer. It builds every use case from an `AppDependencies` value: the app passes the SwiftData, FSRS and AVFoundation adapters, and previews pass in-memory ones. Navigation pushes `DeckRoute` and `CardRoute` values, so a screen's view model is created only when it is shown.
- The SwiftData models are versioned with `VersionedSchema` and opened through `KiokuMigrationPlan`, so stores written by earlier releases migrate instead of failing to open. See [Changing the Data Model](#changing-the-data-model).
- If local storage cannot be opened, the app shows an error screen instead of crashing and logs the cause as a fault.
- Unexpected errors are logged with `os.Logger` where they stop propagating; error types and codes are public, descriptions stay private.

## Tech Stack

- Swift 6
- SwiftUI
- Observation
- Swift Concurrency
- SwiftData
- AVFoundation
- Swift Testing
- XCTest UI testing
- [swift-fsrs](https://github.com/open-spaced-repetition/swift-fsrs)

## Testing

The unit test suite contains 251 tests across 41 suites, written with Swift Testing. It covers domain rules, use cases, persistence behavior, scheduling integration, study-session state, presentation logic, and schema migration. When the app only hosts the unit tests, debug builds give it an empty in-memory store, so running the tests never opens or migrates the data on the simulator.

`KiokuUITests` adds 19 XCUITest UI tests that drive the real app through onboarding, deck and card management, the card editor, card details, and study sessions. They launch the app with `-ui-testing`, which only debug builds understand: the app then uses an in-memory store seeded with a known deck, so tests never depend on, or change, the data on the simulator. UI tests find elements by accessibility identifier where the app can set one, and launch in English for the few system-built controls, such as the navigation bar's More menu, that only expose a label.

Run the tests from Xcode with `Product > Test`, or from the command line:

```bash
xcodebuild test \
  -project Kioku.xcodeproj \
  -scheme Kioku \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2'
```

## Changing the Data Model

Every model shipped in a release is frozen inside its schema version: the versions are declared in `Infrastructure/Persistence/Schema`, and their models live in `Infrastructure/Persistence/Models`, one file per model and version (`KiokuSchemaV2+CardRecord.swift`). Changing a frozen model would make SwiftData treat existing stores as an unknown schema.

| Version | Change |
|---------|--------|
| V1 | Decks, cards and review history |
| V2 | Optional `frontRuns` and `backRuns` on cards: their formatting as JSON-encoded `RichText`, next to the plain text in `front` and `back` (lightweight migration) |

To change the data model:

1. Add `KiokuSchemaV3` with a copy of every model, and make the changes there.
2. Point `CurrentSchema` at `KiokuSchemaV3`. The rest of the app uses the `DeckRecord`, `CardRecord` and `ReviewRecord` aliases, so it follows automatically.
3. Append `KiokuSchemaV3` to `KiokuMigrationPlan.schemas` and add a stage from V2 to V3: `.lightweight` for changes SwiftData can infer (adding a property with a default value, or renaming one with `@Attribute(originalName:)`), `.custom` when existing data must be transformed.
4. Keep every fixture in `KiokuTests/Fixtures` and its tests: they must still pass, proving `KiokuV1.store` and `KiokuV2.store` migrate without losing data. Add a fixture written by the new version, so the next one is tested against all of them.

New formatting attributes don't need a schema version: `RichText` leaves default values out of its JSON and fills in missing keys when decoding.

Renaming a property without `originalName` migrates without errors but silently drops its values; the fixture tests catch that.

## Run Locally

Requirements:

- Xcode 27.2 or later
- iOS 27.2 iPhone simulator or device

Steps:

1. Clone the repository.
2. Open `Kioku.xcodeproj` in Xcode.
3. Select an iOS simulator or device.
4. Build and run the `Kioku` scheme.

No account, backend, or API key is required.

## Project Structure

```text
Kioku/
├── App/               # App entry point, dependencies, and loggers
├── Domain/            # Entities and business rules
├── Application/       # Use cases, ports, read models, and session logic
├── Infrastructure/    # SwiftData, FSRS, and TTS adapters
├── Features/          # SwiftUI screens and view models
├── Resources/         # Asset catalog and string catalog
└── Support/
    ├── InMemory/      # In-memory adapters shared by previews and tests
    └── Previews/      # Preview fixtures and factories

KiokuTests/
├── DomainTests/
├── ApplicationTests/
├── InfrastructureTests/
├── FeatureTests/
└── TestSupport/       # Domain factories for tests

KiokuUITests/          # XCUITest flows, one file per screen
└── Support/           # Launch helper and element queries
```

## Scope

Kioku is designed as a portfolio project rather than an App Store release. Authentication, cloud synchronization, collaboration, analytics, and remote services are intentionally outside its scope.
