import SwiftUI

struct CardEditorView: View {
    @Environment(\.dismiss) private var dismiss

    let title: LocalizedStringResource
    @State private var front: String
    @State private var back: String
    @State private var isSaving = false
    @FocusState private var isFrontFocused: Bool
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
                        .accessibilityIdentifier("cardEditor.front")
                        .lineLimit(3, reservesSpace: true)
                        .focused($isFrontFocused)
                    TextField("Back", text: $back, axis: .vertical)
                        .accessibilityIdentifier("cardEditor.back")
                        .lineLimit(3, reservesSpace: true)
                }
            }
            .disabled(isSaving)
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
                    .disabled(isSaving)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        Task {
                            await saveAndDismiss()
                        }
                    } label: {
                        Label("Save", systemImage: "checkmark")
                            .labelStyle(.iconOnly)
                    }
                    .disabled(!canSave || isSaving)
                    .foregroundStyle(.tint)
                    .accessibilityIdentifier("cardEditor.save")
                }
            }
            .onAppear {
                if front.isEmpty {
                    isFrontFocused = true
                }
            }
        }
    }

    private func saveAndDismiss() async {
        guard !isSaving else {
            return
        }

        isSaving = true
        defer { isSaving = false }

        if await save(front, back) {
            dismiss()
        }
    }
}

#if DEBUG
#Preview("Card Editor - Create Empty") {
    CardEditorView(title: "New Card", front: "", back: "") { _, _ in true }
        .presentationDetents([.medium])
}

#Preview("Card Editor - Edit Long Content") {
    CardEditorView(
        title: "Edit Card",
        front: PreviewFixtures.longCard.front.plainText,
        back: PreviewFixtures.longCard.back.plainText
    ) { _, _ in true }
    .presentationDetents([.medium])
}
#endif
