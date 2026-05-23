import Foundation

enum UnlockTracker {
    static func currentLedger() -> UnlockLedger {
        let today = UnlockLedger.today()
        if let data = SharedStorage.defaults.data(forKey: SharedStorage.unlockLedgerKey),
           let ledger = try? JSONDecoder().decode(UnlockLedger.self, from: data),
           ledger.day == today {
            return ledger
        }
        return UnlockLedger(day: today, counts: [:])
    }

    static func save(_ ledger: UnlockLedger) {
        if let data = try? JSONEncoder().encode(ledger) {
            SharedStorage.defaults.set(data, forKey: SharedStorage.unlockLedgerKey)
        }
    }

    static func canUnlock(tokenKey: String, limit: Int?) -> Bool {
        guard let limit else { return true }
        return currentLedger().counts[tokenKey, default: 0] < limit
    }

    static func recordUnlock(tokenKey: String) {
        var ledger = currentLedger()
        ledger.counts[tokenKey, default: 0] += 1
        save(ledger)
    }

    static func tokenKey(from data: Data) -> String {
        data.base64EncodedString()
    }
}
