import Foundation
import OSLog
import Observation

@MainActor
@Observable
final class CardDetailsViewModel {
    private let cardID: UUID
    private let getCardDetails: GetCardDetails

    private(set) var details: CardDetails?
    private(set) var isLoading = false
    var errorMessage: LocalizedStringResource?

    init(cardID: UUID, getCardDetails: GetCardDetails) {
        self.cardID = cardID
        self.getCardDetails = getCardDetails
    }

    var hasReviewHistory: Bool {
        !(details?.reviews.isEmpty ?? true)
    }

    func load() async {
        guard !isLoading else {
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            details = try await getCardDetails(cardID: cardID)
            errorMessage = nil
        } catch DomainError.cardNotFound {
            details = nil
            errorMessage = "Card not found."
        } catch DomainError.deckNotFound {
            details = nil
            errorMessage = "Deck not found."
        } catch {
            Logger.cards.error("Load card details failed: \(error.logSummary, privacy: .public) \(error, privacy: .private)")
            details = nil
            errorMessage = "Unable to load card details."
        }
    }

}

#if DEBUG
extension CardDetailsViewModel {
    static func preview(
        details: CardDetails? = nil,
        isLoading: Bool = false,
        errorMessage: LocalizedStringResource? = nil
    ) -> CardDetailsViewModel {
        let previewDetails = details ?? PreviewFixtures.shortCardDetails
        let viewModel = ViewModelFactory.preview().makeCardDetailsViewModel(
            cardID: previewDetails.card.id
        )
        viewModel.details = previewDetails
        viewModel.isLoading = isLoading
        viewModel.errorMessage = errorMessage
        return viewModel
    }
}
#endif
