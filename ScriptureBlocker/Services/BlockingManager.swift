import Foundation
import FamilyControls
import ManagedSettings
import DeviceActivity

/// Wraps ManagedSettings. The only place that writes shield state.
enum BlockingManager {

    // MARK: - Shield application

    static func applyShield(for schedule: Schedule) {
        let store = ManagedSettingsStore(named: ShieldStoreNames.schedule(schedule.id))
        recompute(store: store,
                  storeName: "schedule_\(schedule.id.uuidString)",
                  baseSelection: schedule.decodedSelection())
    }

    static func clearShield(for schedule: Schedule) {
        let store = ManagedSettingsStore(named: ShieldStoreNames.schedule(schedule.id))
        store.shield.applications = nil
        store.shield.applicationCategories = nil
        store.shield.webDomains = nil
    }

    static func applyQuickSession(_ session: QuickSession) {
        let store = ManagedSettingsStore(named: ShieldStoreNames.quickSession)
        recompute(store: store,
                  storeName: ShieldStoreNames.quickSession.rawValue,
                  baseSelection: session.decodedSelection())
    }

    static func clearQuickSession() {
        let store = ManagedSettingsStore(named: ShieldStoreNames.quickSession)
        store.shield.applications = nil
        store.shield.applicationCategories = nil
        store.shield.webDomains = nil
    }

    /// Re-evaluate shield = base selection minus any active releases.
    static func recompute(store: ManagedSettingsStore,
                          storeName: String,
                          baseSelection: FamilyActivitySelection) {
        ReleaseStore.purgeExpired()
        let releases = ReleaseStore.activeFor(storeName: storeName)
        let releasedTokenData = Set(releases.map { $0.tokenData })

        let allowedApps = baseSelection.applicationTokens.filter { token in
            guard let data = try? JSONEncoder().encode(token) else { return true }
            return !releasedTokenData.contains(data)
        }
        store.shield.applications = allowedApps.isEmpty ? nil : allowedApps
        store.shield.applicationCategories = baseSelection.categoryTokens.isEmpty
            ? nil
            : .specific(baseSelection.categoryTokens)
        store.shield.webDomains = baseSelection.webDomainTokens.isEmpty ? nil : baseSelection.webDomainTokens
    }

    // MARK: - Releases

    /// Temporarily release a token from a store. Caller is responsible for
    /// scheduling a recompute when the release expires (via DeviceActivity).
    static func release(tokenData: Data,
                        storeName: String,
                        durationMinutes: Int) {
        let expires = Date().addingTimeInterval(TimeInterval(durationMinutes) * 60)
        ReleaseStore.add(.init(storeName: storeName, tokenData: tokenData, expiresAt: expires))

        // Recompute immediately for the relevant store.
        recomputeAll()

        // Schedule a one-shot DeviceActivity that fires at the expiry so the
        // shield re-applies even if the main app isn't running.
        scheduleReleaseExpiry(storeName: storeName, at: expires)
    }

    static func recomputeAll() {
        let schedules = ScheduleStore.loadRaw()
        for schedule in schedules where schedule.isEnabled {
            applyShield(for: schedule)
        }
        if let session = QuickSessionStore.load(), session.endsAt > Date() {
            applyQuickSession(session)
        }
    }

    // MARK: - DeviceActivity scheduling

    static let center = DeviceActivityCenter()

    static func startMonitoring(_ schedule: Schedule) {
        let activity = DeviceActivityName(rawValue: "schedule_\(schedule.id.uuidString)")
        let start = DateComponents(hour: schedule.startHour, minute: schedule.startMinute)
        let end = DateComponents(hour: schedule.endHour, minute: schedule.endMinute)
        let activitySchedule = DeviceActivitySchedule(
            intervalStart: start,
            intervalEnd: end,
            repeats: true
        )
        do {
            try center.startMonitoring(activity, during: activitySchedule)
        } catch {
            print("[BlockingManager] startMonitoring failed: \(error)")
        }
    }

    static func stopMonitoring(_ schedule: Schedule) {
        let activity = DeviceActivityName(rawValue: "schedule_\(schedule.id.uuidString)")
        center.stopMonitoring([activity])
    }

    static func scheduleQuickSessionEnd(_ session: QuickSession) {
        let activity = DeviceActivityName(rawValue: "quick_session_end")
        let now = Calendar.current.dateComponents([.hour, .minute, .second], from: Date())
        let end = Calendar.current.dateComponents([.hour, .minute, .second], from: session.endsAt)
        let activitySchedule = DeviceActivitySchedule(
            intervalStart: now,
            intervalEnd: end,
            repeats: false
        )
        do {
            try center.startMonitoring(activity, during: activitySchedule)
        } catch {
            print("[BlockingManager] quick session monitor failed: \(error)")
        }
    }

    static func scheduleReleaseExpiry(storeName: String, at expiresAt: Date) {
        let safeName = storeName.replacingOccurrences(of: "_", with: "-")
        let activity = DeviceActivityName(
            rawValue: "release-\(safeName)-\(Int(expiresAt.timeIntervalSince1970))"
        )
        let now = Date()
        guard expiresAt > now.addingTimeInterval(60) else { return }
        let nowComps = Calendar.current.dateComponents([.hour, .minute, .second], from: now)
        let endComps = Calendar.current.dateComponents([.hour, .minute, .second], from: expiresAt)
        let schedule = DeviceActivitySchedule(
            intervalStart: nowComps,
            intervalEnd: endComps,
            repeats: false
        )
        do {
            try center.startMonitoring(activity, during: schedule)
        } catch {
            print("[BlockingManager] release expiry monitor failed: \(error)")
        }
    }
}
