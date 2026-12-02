import SwiftUI

struct StartupErrorView: View {
    var body: some View {
        ContentUnavailableView(
            "Unable to Open Kioku",
            systemImage: "exclamationmark.triangle",
            description: Text("Your decks could not be loaded. Close the app and open it again.")
        )
        .accessibilityIdentifier("startup.error")
    }
}

#Preview {
    StartupErrorView()
}
