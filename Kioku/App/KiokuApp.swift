import OSLog
import SwiftUI

@main
struct KiokuApp: App {
    private let container: Result<AppContainer, any Error>

    init() {
        #if DEBUG
        container = Result {
            if AppContainer.isUITesting {
                try AppContainer.makeForUITesting()
            } else if AppContainer.isHostingUnitTests {
                try AppContainer.makeForUnitTestHost()
            } else {
                try AppContainer()
            }
        }
        #else
        container = Result { try AppContainer() }
        #endif

        if case .failure(let error) = container {
            // The app can't work without its store, so this is logged as a fault.
            Logger.app.fault("Opening local storage failed: \(error.logSummary, privacy: .public) \(error, privacy: .private)")
        }
    }

    var body: some Scene {
        WindowGroup {
            switch container {
            case .success(let container):
                AppRootView(container: container)
            case .failure:
                StartupErrorView()
            }
        }
    }
}

private struct AppRootView: View {
    let container: AppContainer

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
        DeckListView(viewModel: container.makeDeckListViewModel(), factory: container)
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
