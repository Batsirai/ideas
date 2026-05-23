import Foundation

enum SharedStorage {
    static var defaults: UserDefaults {
        UserDefaults(suiteName: AppGroupID.value) ?? .standard
    }

    static var container: URL {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: AppGroupID.value)
            ?? FileManager.default.temporaryDirectory
    }

    static var versesFileURL: URL { container.appendingPathComponent("verses.json") }
    static var releasesFileURL: URL { container.appendingPathComponent("releases.json") }
    static var schedulesKey = "schedules"
    static var quickSessionKey = "quickSession"
    static var unlockLedgerKey = "unlockLedger"
    static var familyAuthorizedKey = "familyAuthorized"
}
