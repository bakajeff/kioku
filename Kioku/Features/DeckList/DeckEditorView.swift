import SwiftUI

struct DeckEditorView: View {
    @Environment(\.dismiss) private var dismiss

    let title: LocalizedStringResource
    @State private var name: String
    @State private var speechLanguage: SpeechLanguage
    let save: (String, SpeechLanguage) async -> Bool

    init(
        title: LocalizedStringResource,
        name: String,
        speechLanguage: SpeechLanguage = .defaultLanguage,
        save: @escaping (String, SpeechLanguage) async -> Bool
    ) {
        self.title = title
        _name = State(initialValue: name)
        _speechLanguage = State(initialValue: speechLanguage)
        self.save = save
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $name)
                        .textInputAutocapitalization(.sentences)
                        .submitLabel(.done)
                        .onSubmit {
                            Task {
                                await saveAndDismiss()
                            }
                        }
                }

                Section {
                    Picker("Reading Language", selection: $speechLanguage) {
                        ForEach(SpeechLanguage.allCases, id: \.self) { language in
                            Text(language.localizedName)
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                                .truncationMode(.tail)
                                .tag(language)
                        }
                    }
                } footer: {
                    Text("Used to read the front of cards in this deck.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color(uiColor: .systemGroupedBackground))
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
                            await saveAndDismiss()
                        }
                    } label: {
                        Label("Save", systemImage: "checkmark")
                            .labelStyle(.iconOnly)
                    }
                    .foregroundStyle(.tint)
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func saveAndDismiss() async {
        if await save(name, speechLanguage) {
            dismiss()
        }
    }
}

private extension SpeechLanguage {
    var localizedName: LocalizedStringResource {
        switch self {
        case .portugueseBrazil:
            "Portuguese (Brazil)"
        case .englishUnitedStates:
            "English (US)"
        case .spanishSpain:
            "Spanish (Spain)"
        case .frenchFrance:
            "French (France)"
        case .germanGermany:
            "German"
        case .italianItaly:
            "Italian"
        case .japaneseJapan:
            "Japanese"
        case .koreanSouthKorea:
            "Korean"
        case .chineseChina:
            "Simplified Chinese"
        }
    }
}

#if DEBUG
#Preview("Deck Editor - New") {
    DeckEditorView(title: "New Deck", name: "") { _, _ in true }
}

#Preview("Deck Editor - Rename") {
    DeckEditorView(
        title: "Rename Deck",
        name: PreviewFixtures.languageDeck.name,
        speechLanguage: PreviewFixtures.languageDeck.speechLanguage
    ) { _, _ in true }
}
#endif
