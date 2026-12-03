import SwiftUI

struct DeckEditorView: View {
    @Environment(\.dismiss) private var dismiss
    /// Read in `body` so the voice hint refreshes after a voice is downloaded in Settings.
    @Environment(\.scenePhase) private var scenePhase

    let title: LocalizedStringResource
    @State private var name: String
    @State private var speechLanguage: SpeechLanguage
    @FocusState private var isNameFocused: Bool
    let hasNaturalVoice: (SpeechLanguage) -> Bool
    let save: (String, SpeechLanguage) async -> Bool

    init(
        title: LocalizedStringResource,
        name: String,
        speechLanguage: SpeechLanguage = .defaultLanguage,
        hasNaturalVoice: @escaping (SpeechLanguage) -> Bool = { _ in true },
        save: @escaping (String, SpeechLanguage) async -> Bool
    ) {
        self.title = title
        _name = State(initialValue: name)
        _speechLanguage = State(initialValue: speechLanguage)
        self.hasNaturalVoice = hasNaturalVoice
        self.save = save
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $name)
                        .focused($isNameFocused)
                        .accessibilityIdentifier("deckEditor.name")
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
                                .tag(language)
                        }
                    }
                } footer: {
                    readingLanguageFooter
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                if name.isEmpty {
                    isNameFocused = true
                }
            }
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
                    .accessibilityIdentifier("deckEditor.save")
                }
            }
        }
    }

    @ViewBuilder
    private var readingLanguageFooter: some View {
        let _ = scenePhase

        if hasNaturalVoice(speechLanguage) {
            Text("Used to read the front of cards in this deck.")
        } else {
            Text("Used to read the front of cards in this deck. For a more natural voice, download an Enhanced or Premium voice in Settings › Accessibility › Spoken Content › Voices.")
                .accessibilityIdentifier("deckEditor.voiceHint")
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

#Preview("Deck Editor - Basic Voice Only") {
    DeckEditorView(title: "New Deck", name: "", hasNaturalVoice: { _ in false }) { _, _ in true }
}

#Preview("Deck Editor - Edit") {
    DeckEditorView(
        title: "Edit Deck",
        name: PreviewFixtures.languageDeck.name,
        speechLanguage: PreviewFixtures.languageDeck.speechLanguage
    ) { _, _ in true }
}
#endif
