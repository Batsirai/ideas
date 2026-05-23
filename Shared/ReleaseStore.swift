import Foundation

/// Persists which app tokens are temporarily released (post-unlock window) per store.
/// Used by main app and DeviceActivityMonitor extension via the shared App Group container.
enum ReleaseStore {
    static func load() -> [ReleaseRecord] {
        guard let data = try? Data(contentsOf: SharedStorage.releasesFileURL),
              let records = try? JSONDecoder().decode([ReleaseRecord].self, from: data) else {
            return []
        }
        return records.filter { $0.expiresAt > Date() }
    }

    static func save(_ records: [ReleaseRecord]) {
        let active = records.filter { $0.expiresAt > Date() }
        let data = (try? JSONEncoder().encode(active)) ?? Data()
        try? data.write(to: SharedStorage.releasesFileURL, options: .atomic)
    }

    static func add(_ record: ReleaseRecord) {
        var current = load()
        current.append(record)
        save(current)
    }

    static func activeFor(storeName: String) -> [ReleaseRecord] {
        load().filter { $0.storeName == storeName }
    }

    static func purgeExpired() {
        save(load())
    }
}
