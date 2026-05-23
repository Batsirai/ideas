import Foundation
import ManagedSettings

enum ShieldStoreNames {
    static func schedule(_ id: UUID) -> ManagedSettingsStore.Name {
        ManagedSettingsStore.Name(rawValue: "schedule_\(id.uuidString)")
    }

    static let quickSession = ManagedSettingsStore.Name(rawValue: "quick_session")

    static func parse(_ name: String) -> UUID? {
        guard name.hasPrefix("schedule_") else { return nil }
        return UUID(uuidString: String(name.dropFirst("schedule_".count)))
    }
}
