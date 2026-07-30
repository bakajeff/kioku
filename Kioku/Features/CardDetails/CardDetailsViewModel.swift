import Foundation
import Observation

@MainActor
@Observable
final class CardDetailsViewModel {
    private let cardID: UUID
    private let getCardDetails: GetCardDetails

    private(set) var details: CardDetails?
    private(set) var isLoading = false
    var errorMessage: String?

    init(cardID: UUID, getCardDetails: GetCardDetails) {
        self.cardID = cardID
        self.getCardDetails = getCardDetails
    }

    var hasReviewHistory: Bool {
        !(details?.reviewHistory.isEmpty ?? true)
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
            errorMessage = "Cartao nao encontrado."
        } catch DomainError.deckNotFound {
            details = nil
            errorMessage = "Baralho nao encontrado."
        } catch {
            details = nil
            errorMessage = "Nao foi possivel carregar os detalhes do cartao."
        }
    }
}

#if DEBUG
extension CardDetailsViewModel {
    static func preview(
        details: CardDetails? = nil,
        isLoading: Bool = false,
        errorMessage: String? = nil
    ) -> CardDetailsViewModel {
        let previewDetails = details ?? PreviewFixtures.shortCardDetails
        let viewModel = PreviewUseCaseFactory().makeCardDetailsViewModel(
            cardID: previewDetails.id
        )
        viewModel.details = previewDetails
        viewModel.isLoading = isLoading
        viewModel.errorMessage = errorMessage
        return viewModel
    }
}
#endif
