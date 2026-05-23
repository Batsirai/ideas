import DeviceActivity
import Foundation
import ManagedSettings
import FamilyControls

final class DeviceActivityMonitorExtension: DeviceActivityMonitor {

    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        applyForActivity(activity)
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        clearForActivity(activity)
    }

    override func intervalWillStartWarning(for activity: DeviceActivityName) {
        super.intervalWillStartWarning(for: activity)
    }

    override func intervalWillEndWarning(for activity: DeviceActivityName) {
        super.intervalWillEndWarning(for: activity)
    }

    // MARK: - Apply / clear

    private func applyForActivity(_ activity: DeviceActivityName) {
        let raw = activity.rawValue
        if raw == "quick_session_end" {
            return
        }
        if raw.hasPrefix("release-") {
            // Mid-interval; nothing to apply. Wait for intervalDidEnd.
            return
        }
        guard raw.hasPrefix("schedule_"),
              let id = UUID(uuidString: String(raw.dropFirst("schedule_".count))),
              let schedule = ScheduleStore.loadRaw().first(where: { $0.id == id }),
              schedule.isEnabled else {
            return
        }
        // DeviceActivitySchedule repeats daily; honor the per-weekday selection here.
        let today = Calendar.current.component(.weekday, from: Date())
        guard schedule.weekdays.contains(today) else {
            let store = ManagedSettingsStore(named: ShieldStoreNames.schedule(schedule.id))
            store.shield.applications = nil
            store.shield.applicationCategories = nil
            store.shield.webDomains = nil
            return
        }
        let store = ManagedSettingsStore(named: ShieldStoreNames.schedule(schedule.id))
        applyShield(store: store, storeName: raw, base: schedule.decodedSelection())
    }

    private func clearForActivity(_ activity: DeviceActivityName) {
        let raw = activity.rawValue
        if raw == "quick_session_end" {
            let store = ManagedSettingsStore(named: ShieldStoreNames.quickSession)
            store.shield.applications = nil
            store.shield.applicationCategories = nil
            store.shield.webDomains = nil
            QuickSessionStore.save(nil)
            return
        }
        if raw.hasPrefix("release-") {
            // A temporary release expired. Re-evaluate every store; expired releases are
            // dropped when ReleaseStore reloads.
            recomputeAllStores()
            return
        }
        if raw.hasPrefix("schedule_"),
           let id = UUID(uuidString: String(raw.dropFirst("schedule_".count))) {
            let store = ManagedSettingsStore(named: ShieldStoreNames.schedule(id))
            store.shield.applications = nil
            store.shield.applicationCategories = nil
            store.shield.webDomains = nil
        }
    }

    private func recomputeAllStores() {
        let schedules = ScheduleStore.loadRaw().filter { $0.isEnabled }
        for sched in schedules {
            let store = ManagedSettingsStore(named: ShieldStoreNames.schedule(sched.id))
            applyShield(store: store,
                        storeName: "schedule_\(sched.id.uuidString)",
                        base: sched.decodedSelection())
        }
        if let qs = QuickSessionStore.load(), qs.endsAt > Date() {
            let store = ManagedSettingsStore(named: ShieldStoreNames.quickSession)
            applyShield(store: store,
                        storeName: ShieldStoreNames.quickSession.rawValue,
                        base: qs.decodedSelection())
        }
    }

    private func applyShield(store: ManagedSettingsStore,
                             storeName: String,
                             base: FamilyActivitySelection) {
        ReleaseStore.purgeExpired()
        let releases = ReleaseStore.activeFor(storeName: storeName)
        let releasedData = Set(releases.map { $0.tokenData })
        let allowed = base.applicationTokens.filter { token in
            guard let data = try? JSONEncoder().encode(token) else { return true }
            return !releasedData.contains(data)
        }
        store.shield.applications = allowed.isEmpty ? nil : allowed
        store.shield.applicationCategories = base.categoryTokens.isEmpty
            ? nil
            : .specific(base.categoryTokens)
        store.shield.webDomains = base.webDomainTokens.isEmpty ? nil : base.webDomainTokens
    }
}
