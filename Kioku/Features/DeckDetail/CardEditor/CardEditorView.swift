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
    let save: (RichText, RichText) async -> Bool

    init(
        title: LocalizedStringResource,
        front: RichText,
        back: RichText,
        save: @escaping (RichText, RichText) async -> Bool
    ) {
        self.title = title
        _model = State(initialValue: CardEditorModel(front: front, back: back))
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
                }
                .padding()
            }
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
    CardEditorView(title: "New Card", front: .empty, back: .empty) { _, _ in true }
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
