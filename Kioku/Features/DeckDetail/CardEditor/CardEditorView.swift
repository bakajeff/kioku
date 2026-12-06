import SwiftUI

struct CardEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.fontResolutionContext) private var fontContext

    let title: LocalizedStringResource
    @State private var model: CardEditorModel
    @State private var isSaving = false
    @FocusState private var focusedFace: CardEditorModel.Face?
    /// The face the formatting bar acts on: the focused one, or the last one focused while the
    /// color palette is open.
    @State private var activeFace = CardEditorModel.Face.front
    @State private var isShowingColors = false
    @State private var isConfirmingDiscard = false
    @State private var previewCard: Card?
    @State private var isShowingAddedNotice = false
    @State private var scrollPosition = ScrollPosition(edge: .top)
    /// Whether the editor offers "Save and Add Another", which only makes sense for new cards.
    let addsAnother: Bool
    let save: (RichText, RichText) async -> Bool

    init(
        title: LocalizedStringResource,
        front: RichText,
        back: RichText,
        addsAnother: Bool = false,
        save: @escaping (RichText, RichText) async -> Bool
    ) {
        self.title = title
        _model = State(initialValue: CardEditorModel(front: front, back: back))
        self.addsAnother = addsAnother
        self.save = save
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    CardFaceEditor(
                        title: "Front",
                        prompt: "Question, word or concept",
                        text: $model.front,
                        selection: $model.frontSelection,
                        textStyle: CardEditorModel.Face.front.textStyle,
                        minHeight: 96,
                        face: .front,
                        focusedFace: $focusedFace
                    )

                    CardFaceEditor(
                        title: "Back",
                        prompt: "Answer",
                        text: $model.back,
                        selection: $model.backSelection,
                        textStyle: CardEditorModel.Face.back.textStyle,
                        minHeight: 160,
                        face: .back,
                        focusedFace: $focusedFace
                    )

                    actions
                }
                .padding()
            }
            .scrollPosition($scrollPosition)
            .scrollDismissesKeyboard(.interactively)
            .background(Color(uiColor: .systemGroupedBackground))
            .safeAreaInset(edge: .bottom) {
                if focusedFace != nil || isShowingColors {
                    formattingBar
                }
            }
            .onChange(of: focusedFace) { _, face in
                if let face {
                    activeFace = face
                }
            }
            .overlay(alignment: .top) {
                if isShowingAddedNotice {
                    addedNotice
                }
            }
            .sensoryFeedback(.success, trigger: model.addedCount)
            .task(id: model.addedCount) {
                guard isShowingAddedNotice else {
                    return
                }

                try? await Task.sleep(for: .seconds(2))
                withAnimation {
                    isShowingAddedNotice = false
                }
            }
            .sheet(item: $previewCard) { card in
                CardPreview(card: card)
            }
            .interactiveDismissDisabled(model.hasChanges)
            .attributedTextFormattingDefinition(CardTextFormattingDefinition())
            .disabled(isSaving)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
            .onAppear {
                if model.isEmpty(.front) {
                    focusedFace = .front
                }
            }
        }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button {
                if model.hasChanges {
                    isConfirmingDiscard = true
                } else {
                    dismiss()
                }
            } label: {
                Label("Cancel", systemImage: "xmark")
                    .labelStyle(.iconOnly)
            }
            .foregroundStyle(.secondary)
            .disabled(isSaving)
            .accessibilityIdentifier("cardEditor.cancel")
            .confirmationDialog("Discard this card?", isPresented: $isConfirmingDiscard) {
                Button("Discard Changes", role: .destructive) {
                    dismiss()
                }
                .accessibilityIdentifier("cardEditor.discard")
                Button("Keep Editing", role: .cancel) {}
            }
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
            .disabled(!model.canSave || isSaving)
            .foregroundStyle(.tint)
            .accessibilityIdentifier("cardEditor.save")
        }
    }

    private var actions: some View {
        VStack(spacing: 12) {
            if addsAnother {
                Button {
                    Task {
                        await saveAndStartNext()
                    }
                } label: {
                    Label("Save and Add Another", systemImage: "plus")
                        .frame(maxWidth: .infinity)
                }
                .disabled(!model.canSave || isSaving)
                .accessibilityIdentifier("cardEditor.saveAndAddAnother")
            }

            Button {
                focusedFace = nil
                previewCard = model.previewCard(fontContext: fontContext)
            } label: {
                Label("Preview", systemImage: "eye")
                    .frame(maxWidth: .infinity)
            }
            .disabled(!model.canSave)
            .accessibilityIdentifier("cardEditor.preview")
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
    }

    private var addedNotice: some View {
        Label {
            if model.addedCount == 1 {
                Text("Card Added")
            } else {
                Text("\(model.addedCount) Cards Added")
            }
        } icon: {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
        }
        .font(.subheadline.weight(.semibold))
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .glassEffect(.regular, in: .capsule)
        .padding(.top, 8)
        .transition(.move(edge: .top).combined(with: .opacity))
        .accessibilityIdentifier("cardEditor.addedNotice")
    }

    private var formattingBar: some View {
        FormattingBar(
            formatting: model.formatting(of: activeFace, fontContext: fontContext),
            toggle: { style in
                model.toggle(style, in: activeFace, fontContext: fontContext)
            },
            setSize: { size in
                model.setSize(size, in: activeFace, fontContext: fontContext)
            },
            setColor: { color in
                model.setColor(color, in: activeFace, fontContext: fontContext)
            },
            setHighlight: { highlight in
                model.setHighlight(highlight, in: activeFace, fontContext: fontContext)
            },
            clear: {
                model.clearFormatting(in: activeFace, fontContext: fontContext)
            },
            isShowingColors: $isShowingColors
        )
    }

    private func saveAndStartNext() async {
        guard !isSaving else {
            return
        }

        isSaving = true
        let content = model.content(fontContext: fontContext)
        let isSaved = await save(content.front, content.back)
        isSaving = false
        guard isSaved else {
            return
        }

        model.startNextCard()
        withAnimation {
            scrollPosition.scrollTo(edge: .top)
        }
        focusedFace = .front
        AccessibilityNotification.Announcement(String(localized: "Card Added")).post()
        withAnimation {
            isShowingAddedNotice = true
        }
    }

    private func saveAndDismiss() async {
        guard !isSaving else {
            return
        }

        isSaving = true
        defer { isSaving = false }

        let content = model.content(fontContext: fontContext)
        if await save(content.front, content.back) {
            dismiss()
        }
    }
}

/// The card as it will be studied, tappable to reveal the answer.
private struct CardPreview: View {
    @Environment(\.dismiss) private var dismiss
    let card: Card
    @State private var isAnswerRevealed = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                FlashcardView(card: card, isAnswerRevealed: isAnswerRevealed) {
                    withAnimation {
                        isAnswerRevealed = true
                    }
                }

                Text(isAnswerRevealed ? "This is how the card looks when studying." : "Tap the card to show the answer.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding()
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Preview")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Label("Done", systemImage: "checkmark")
                            .labelStyle(.iconOnly)
                    }
                    .accessibilityIdentifier("cardPreview.done")
                }
            }
        }
    }
}

/// One face of the card: a permanent label above a text editor drawn like the card itself.
private struct CardFaceEditor: View {
    let title: LocalizedStringResource
    let prompt: LocalizedStringResource
    @Binding var text: AttributedString
    @Binding var selection: AttributedTextSelection
    let textStyle: Font.TextStyle
    let minHeight: CGFloat
    let face: CardEditorModel.Face
    var focusedFace: FocusState<CardEditorModel.Face?>.Binding

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 4)
                .accessibilityHidden(true)

            TextEditor(text: $text, selection: $selection)
                .font(.system(textStyle))
                .scrollDisabled(true)
                .scrollContentBackground(.hidden)
                .frame(minHeight: minHeight, alignment: .topLeading)
                .overlay(alignment: .topLeading) {
                    if text.characters.isEmpty {
                        Text(prompt)
                            .font(.system(textStyle))
                            .foregroundStyle(.tertiary)
                            .padding(.top, 8)
                            .padding(.leading, 5)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
                .padding(12)
                .background(
                    Color(uiColor: .secondarySystemGroupedBackground),
                    in: .rect(cornerRadius: 24, style: .continuous)
                )
                .focused(focusedFace, equals: face)
                .accessibilityLabel(Text(title))
                .accessibilityIdentifier(face == .front ? "cardEditor.front" : "cardEditor.back")
        }
    }
}

#if DEBUG
#Preview("Card Editor - Create Empty") {
    CardEditorView(title: "New Card", front: .empty, back: .empty, addsAnother: true) { _, _ in true }
}

#Preview("Card Editor - Edit Formatted") {
    CardEditorView(
        title: "Edit Card",
        front: PreviewFixtures.formattedCard.front,
        back: PreviewFixtures.formattedCard.back
    ) { _, _ in true }
}

#Preview("Card Editor - Edit Long Content") {
    CardEditorView(
        title: "Edit Card",
        front: PreviewFixtures.longCard.front,
        back: PreviewFixtures.longCard.back
    ) { _, _ in true }
}
#endif
