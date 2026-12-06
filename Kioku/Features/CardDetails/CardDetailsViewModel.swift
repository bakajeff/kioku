import Foundation
import OSLog
import Observation

@MainActor
@Observable
final class CardDetailsViewModel {
    private let cardID: UUID
    private let getCardDetails: GetCardDetails
    private let updateCardUseCase: UpdateCard

    private(set) var details: CardDetails?
    private(set) var isLoading = false
    var errorMessage: LocalizedStringResource?

    init(cardID: UUID, getCardDetails: GetCardDetails, updateCard: UpdateCard) {
        self.cardID = cardID
        self.getCardDetails = getCardDetails
        updateCardUseCase = updateCard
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

    /// Saves new faces for the card, then reloads it so the details show what was saved.
    func updateCard(front: RichText, back: RichText) async -> Bool {
        do {
            _ = try await updateCardUseCase(id: cardID, front: front, back: back)
            await load()
            return true
        } catch DomainError.emptyCardFront {
            errorMessage = "Enter the card front."
        } catch DomainError.cardNotFound {
            errorMessage = "Card not found."
        } catch {
            Logger.cards.error("Update card failed: \(error.logSummary, privacy: .public) \(error, privacy: .private)")
            errorMessage = "Unable to update card."
        }

        return false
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
