import SwiftUI

extension View {
    /// Shows `message` as the alert's title, which already says what went wrong, the way system
    /// alerts do, instead of a generic "Error" title above it.
    func localizedErrorAlert(
        _ message: LocalizedStringResource?,
        onDismiss: @escaping () -> Void
    ) -> some View {
        alert(
            message.map { Text($0) } ?? Text(verbatim: ""),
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
        }
    }
}
