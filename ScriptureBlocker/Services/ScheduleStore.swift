import Foundation
import Combine

@MainActor
final class ScheduleStore: ObservableObject {
    @Published var schedules: [Schedule] = []

    init() {
        schedules = Self.loadRaw()
    }

    nonisolated static func loadRaw() -> [Schedule] {
        guard let data = SharedStorage.defaults.data(forKey: SharedStorage.schedulesKey),
              let decoded = try? JSONDecoder().decode([Schedule].self, from: data) else {
            return []
        }
        return decoded
    }

    private func persist() {
        let data = (try? JSONEncoder().encode(schedules)) ?? Data()
        SharedStorage.defaults.set(data, forKey: SharedStorage.schedulesKey)
    }

    func upsert(_ schedule: Schedule) {
        if let idx = schedules.firstIndex(where: { $0.id == schedule.id }) {
            BlockingManager.stopMonitoring(schedules[idx])
            schedules[idx] = schedule
        } else {
            schedules.append(schedule)
        }
        persist()
        if schedule.isEnabled {
            BlockingManager.startMonitoring(schedule)
        }
    }

    func delete(_ schedule: Schedule) {
        BlockingManager.stopMonitoring(schedule)
        BlockingManager.clearShield(for: schedule)
        schedules.removeAll { $0.id == schedule.id }
        persist()
    }

    func toggle(_ schedule: Schedule) {
        var copy = schedule
        copy.isEnabled.toggle()
        upsert(copy)
        if !copy.isEnabled {
            BlockingManager.clearShield(for: copy)
        }
    }
}

enum QuickSessionStore {
    static func load() -> QuickSession? {
        guard let data = SharedStorage.defaults.data(forKey: SharedStorage.quickSessionKey) else {
            return nil
        }
        return try? JSONDecoder().decode(QuickSession.self, from: data)
    }

    static func save(_ session: QuickSession?) {
        if let session, let data = try? JSONEncoder().encode(session) {
            SharedStorage.defaults.set(data, forKey: SharedStorage.quickSessionKey)
        } else {
            SharedStorage.defaults.removeObject(forKey: SharedStorage.quickSessionKey)
        }
    }
}
