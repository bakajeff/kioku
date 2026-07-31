import SwiftUI

struct CardEditorView: View {
    @Environment(\.dismiss) private var dismiss

    let title: LocalizedStringResource
    @State private var front: String
    @State private var back: String
    let save: (String, String) async -> Bool

    private var canSave: Bool {
        !front.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    init(
        title: LocalizedStringResource,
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
                Section {
                    TextField("Front", text: $front, axis: .vertical)
                        .lineLimit(3, reservesSpace: true)
                    TextField("Back", text: $back, axis: .vertical)
                        .lineLimit(3, reservesSpace: true)
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Label("Cancel", systemImage: "xmark")
                            .labelStyle(.iconOnly)
                    }
                    .foregroundStyle(.secondary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        Task {
                            if await save(front, back) {
                                dismiss()
                            }
                        }
                    } label: {
                        Label("Save", systemImage: "checkmark")
                            .labelStyle(.iconOnly)
                    }
                    .disabled(!canSave)
                    .foregroundStyle(.tint)
                }
            }
        }
    }
}
