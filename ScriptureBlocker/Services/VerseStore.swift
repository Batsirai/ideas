import Foundation
import Combine

@MainActor
final class VerseStore: ObservableObject {
    @Published var verses: [Verse] = []

    init() {
        loadOrSeed()
    }

    private func loadOrSeed() {
        if let data = try? Data(contentsOf: SharedStorage.versesFileURL),
           let saved = try? JSONDecoder().decode([Verse].self, from: data),
           !saved.isEmpty {
            self.verses = saved
        } else {
            self.verses = Self.loadBundled()
            persist()
        }
    }

    nonisolated static func loadBundled() -> [Verse] {
        if let url = Bundle.main.url(forResource: "default-verses", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let parsed = try? JSONDecoder().decode([Verse].self, from: data) {
            return parsed
        }
        return []
    }

    /// Used by extensions that can't load via the main bundle reliably.
    nonisolated static func loadAnywhere() -> [Verse] {
        if let data = try? Data(contentsOf: SharedStorage.versesFileURL),
           let saved = try? JSONDecoder().decode([Verse].self, from: data),
           !saved.isEmpty {
            return saved
        }
        return loadBundled()
    }

    private func persist() {
        let data = (try? JSONEncoder().encode(verses)) ?? Data()
        try? data.write(to: SharedStorage.versesFileURL, options: .atomic)
    }

    func add(reference: String, text: String) {
        verses.append(Verse(reference: reference, text: text, source: .user))
        persist()
    }

    func update(_ verse: Verse) {
        guard let idx = verses.firstIndex(where: { $0.id == verse.id }) else { return }
        verses[idx] = verse
        persist()
    }

    func delete(_ verse: Verse) {
        verses.removeAll { $0.id == verse.id }
        persist()
    }

    func random() -> Verse? { verses.randomElement() }
}
