import SwiftUI

struct CardEditorView: View {
    @Environment(\.dismiss) private var dismiss

    let title: String
    @State private var front: String
    @State private var back: String
    let save: (String, String) async -> Bool

    init(
        title: String,
        front: String,
        back: String,
        save: @escaping (String, String) async -> Bool
    ) {
        self.title = title
        _front = State(initialValue: front)
        _back = State(initialValue: back)
        self.save = save
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Frente", text: $front, axis: .vertical)
                    .lineLimit(3, reservesSpace: true)
                TextField("Verso", text: $back, axis: .vertical)
                    .lineLimit(3, reservesSpace: true)
            }
            .navigationTitle(title)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar") {
                        Task {
                            if await save(front, back) {
                                dismiss()
                            }
                        }
                    }
                }
            }
        }
    }
}
