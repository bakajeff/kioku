import Foundation

/// Builds the view model for each screen, so screens never assemble use cases themselves.
///
/// The app passes `AppContainer`, and previews pass `PreviewUseCaseFactory`. Screens receive it
/// through their initializer rather than the environment: the compiler then guarantees it exists,
/// with no placeholder default to fall back on by mistake.
@MainActor
protocol ViewModelFactory {
    func makeDeckListViewModel() -> DeckListViewModel
    func makeDeckDetailViewModel(deckID: UUID) -> DeckDetailViewModel
    func makeCardDetailsViewModel(cardID: UUID) -> CardDetailsViewModel
    /// A nil deck studies the due cards of every deck.
    func makeStudyViewModel(deckID: UUID?) -> StudyViewModel
}
