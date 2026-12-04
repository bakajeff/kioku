import OSLog
import SwiftUI

@main
struct KiokuApp: App {
    private let factory: Result<ViewModelFactory, any Error>

    init() {
        factory = Result { ViewModelFactory(dependencies: try Self.makeDependencies()) }

        if case .failure(let error) = factory {
            // The app can't work without its store, so this is logged as a fault.
            Logger.app.fault("Opening local storage failed: \(error.logSummary, privacy: .public) \(error, privacy: .private)")
        }
    }

    private static func makeDependencies() throws -> AppDependencies {
        #if DEBUG
        if AppDependencies.isUITesting {
            return try .forUITesting()
        }
        if AppDependencies.isHostingUnitTests {
            return try .forUnitTestHost()
        }
        #endif
        return try .live(modelContainer: ModelContainerFactory.make())
    }

    var body: some Scene {
        WindowGroup {
            switch factory {
            case .success(let factory):
                AppRootView(factory: factory)
            case .failure:
                StartupErrorView()
            }
        }
    }
}

private struct AppRootView: View {
    let factory: ViewModelFactory

    @AppStorage("onboarding.hasCompleted") private var hasCompletedOnboarding = false

    var body: some View {
        deckList
            .sheet(isPresented: isPresentingOnboarding) {
                OnboardingView {
                    hasCompletedOnboarding = true
                }
                .interactiveDismissDisabled()
            }
    }

    private var deckList: some View {
        DeckListView(viewModel: factory.makeDeckListViewModel(), factory: factory)
    }

    private var isPresentingOnboarding: Binding<Bool> {
        Binding(
            get: { !hasCompletedOnboarding },
            set: { isPresented in
                if !isPresented {
                    hasCompletedOnboarding = true
                }
            }
        )
    }
}
