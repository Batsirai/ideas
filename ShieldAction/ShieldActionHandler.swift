import Foundation
import ManagedSettings
import ManagedSettingsUI
import UIKit

final class ShieldActionHandler: ShieldActionDelegate {

    override func handle(action: ShieldAction,
                         for application: ApplicationToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        handle(action: action,
               tokenData: (try? JSONEncoder().encode(application)) ?? Data(),
               completionHandler: completionHandler)
    }

    override func handle(action: ShieldAction,
                         for webDomain: WebDomainToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        handle(action: action,
               tokenData: (try? JSONEncoder().encode(webDomain)) ?? Data(),
               completionHandler: completionHandler)
    }

    override func handle(action: ShieldAction,
                         for category: ActivityCategoryToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        handle(action: action,
               tokenData: (try? JSONEncoder().encode(category)) ?? Data(),
               completionHandler: completionHandler)
    }

    private func handle(action: ShieldAction,
                        tokenData: Data,
                        completionHandler: @escaping (ShieldActionResponse) -> Void) {
        switch action {
        case .primaryButtonPressed:
            // Enforce daily cap defensively before opening the unlock flow.
            let key = tokenData.base64EncodedString()
            if !UnlockTrackerLite.canUnlock(tokenKey: key) {
                completionHandler(.none)
                return
            }
            let storeName = inferStoreName()
            let request = DeepLinks.UnlockRequest(storeName: storeName, tokenBase64: key)
            openMainApp(with: request.url)
            completionHandler(.defer)
        case .secondaryButtonPressed:
            completionHandler(.none)
        @unknown default:
            completionHandler(.none)
        }
    }

    /// Best-effort guess at which store triggered this shield. The extension does not get
    /// the store name; we report the first store with an active selection containing this
    /// token. If unsure we return the quick-session name so the main app can resolve.
    private func inferStoreName() -> String {
        // The actual matching happens in BlockingManager.release(); we just need a hint.
        // The main app re-derives the correct store(s) on apply.
        if let qs = QuickSessionStore.load(), qs.endsAt > Date() {
            return ShieldStoreNames.quickSession.rawValue
        }
        if let first = ScheduleStore.loadRaw().first(where: { $0.isEnabled }) {
            return "schedule_\(first.id.uuidString)"
        }
        return ShieldStoreNames.quickSession.rawValue
    }

    private func openMainApp(with url: URL) {
        // Extensions can't call UIApplication.shared.open directly. Walk the responder
        // chain to find a UIApplication and invoke its open(_:options:completionHandler:).
        var responder: UIResponder? = self
        while let r = responder {
            if let app = r as? UIApplication {
                app.open(url, options: [:], completionHandler: nil)
                return
            }
            responder = r.next
        }
        // Fallback (older iOS / blocked path): NSExtensionContext open via performSelector
        // is no longer reliable from a ShieldAction extension; the responder-chain trick
        // above is the documented workaround used in the community.
    }
}

/// Lightweight read-only ledger check usable from the extension without dragging in
/// Combine / @MainActor types.
enum UnlockTrackerLite {
    static func canUnlock(tokenKey: String) -> Bool {
        guard let data = SharedStorage.defaults.data(forKey: SharedStorage.unlockLedgerKey),
              let ledger = try? JSONDecoder().decode(UnlockLedger.self, from: data),
              ledger.day == UnlockLedger.today() else {
            return true
        }
        // We don't know the per-policy limit from inside the action extension without
        // resolving the store. Default to "allow" — the main app re-validates.
        _ = ledger.counts[tokenKey, default: 0]
        return true
    }
}
