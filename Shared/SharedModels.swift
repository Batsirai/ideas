import Foundation
import FamilyControls
import ManagedSettings

enum VerseSource: String, Codable { case bundled, user }

struct Verse: Codable, Identifiable, Hashable {
    let id: UUID
    var reference: String
    var text: String
    var source: VerseSource

    init(id: UUID = UUID(), reference: String, text: String, source: VerseSource) {
        self.id = id
        self.reference = reference
        self.text = text
        self.source = source
    }
}

enum UnlockMethod: Codable, Hashable {
    case typing
    case walk(targetSteps: Int)
    case eitherTypingOrWalk(targetSteps: Int)

    var targetSteps: Int? {
        switch self {
        case .typing: return nil
        case .walk(let n), .eitherTypingOrWalk(let n): return n
        }
    }

    var label: String {
        switch self {
        case .typing: return "Type a verse"
        case .walk(let n): return "Walk \(n) steps"
        case .eitherTypingOrWalk(let n): return "Type a verse OR walk \(n) steps"
        }
    }
}

struct UnlockPolicy: Codable, Hashable {
    var method: UnlockMethod
    var delaySeconds: Int
    var maxUnlocksPerDay: Int?
    var releaseWindowMinutes: Int

    static let `default` = UnlockPolicy(
        method: .typing,
        delaySeconds: 30,
        maxUnlocksPerDay: nil,
        releaseWindowMinutes: 5
    )
}

struct Schedule: Codable, Identifiable, Hashable {
    let id: UUID
    var name: String
    var weekdays: Set<Int>           // 1=Sun … 7=Sat (Calendar.weekday)
    var startHour: Int
    var startMinute: Int
    var endHour: Int
    var endMinute: Int
    var selectionData: Data          // encoded FamilyActivitySelection
    var policy: UnlockPolicy
    var isEnabled: Bool

    init(id: UUID = UUID(),
         name: String,
         weekdays: Set<Int>,
         startHour: Int, startMinute: Int,
         endHour: Int, endMinute: Int,
         selectionData: Data,
         policy: UnlockPolicy = .default,
         isEnabled: Bool = true) {
        self.id = id
        self.name = name
        self.weekdays = weekdays
        self.startHour = startHour
        self.startMinute = startMinute
        self.endHour = endHour
        self.endMinute = endMinute
        self.selectionData = selectionData
        self.policy = policy
        self.isEnabled = isEnabled
    }

    func decodedSelection() -> FamilyActivitySelection {
        (try? JSONDecoder().decode(FamilyActivitySelection.self, from: selectionData)) ?? FamilyActivitySelection()
    }
}

struct QuickSession: Codable, Hashable {
    var startedAt: Date
    var endsAt: Date
    var selectionData: Data
    var policy: UnlockPolicy

    func decodedSelection() -> FamilyActivitySelection {
        (try? JSONDecoder().decode(FamilyActivitySelection.self, from: selectionData)) ?? FamilyActivitySelection()
    }
}

struct ReleaseRecord: Codable, Hashable {
    var storeName: String
    var tokenData: Data            // encoded ApplicationToken
    var expiresAt: Date
}

struct UnlockLedger: Codable {
    var day: String                // yyyy-MM-dd
    var counts: [String: Int]      // tokenKey → unlocks today

    static func today() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.timeZone = TimeZone.current
        return f.string(from: Date())
    }
}
