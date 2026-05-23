import Foundation
import Combine

/// Holds the active unlock request (if any) handed in via deep link from the shield action.
@MainActor
final class UnlockCoordinator: ObservableObject {
    @Published var pending: PendingUnlock?

    struct PendingUnlock: Identifiable, Equatable {
        let id = UUID()
        let storeName: String
        let tokenData: Data
    }

    func handle(url: URL) {
        guard let req = DeepLinks.parseUnlock(url),
              let tokenData = Data(base64Encoded: req.tokenBase64) else {
            return
        }
        pending = PendingUnlock(storeName: req.storeName, tokenData: tokenData)
    }

    func dismiss() { pending = nil }
}
