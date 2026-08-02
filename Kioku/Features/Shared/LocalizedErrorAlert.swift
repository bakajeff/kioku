import SwiftUI

extension View {
    func localizedErrorAlert(
        _ message: LocalizedStringResource?,
        onDismiss: @escaping () -> Void
    ) -> some View {
        alert(
            "Error",
            isPresented: Binding(
                get: { message != nil },
                set: { isPresented in
                    if !isPresented {
                        onDismiss()
                    }
                }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            if let message {
                Text(message)
            }
        }
    }
}
