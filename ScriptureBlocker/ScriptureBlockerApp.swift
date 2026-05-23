import SwiftUI
import FamilyControls

@main
struct ScriptureBlockerApp: App {
    @StateObject private var verseStore = VerseStore()
    @StateObject private var scheduleStore = ScheduleStore()
    @StateObject private var unlockCoordinator = UnlockCoordinator()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(verseStore)
                .environmentObject(scheduleStore)
                .environmentObject(unlockCoordinator)
                .onOpenURL { url in
                    unlockCoordinator.handle(url: url)
                }
        }
    }
}

struct RootView: View {
    @AppStorage(SharedStorage.familyAuthorizedKey, store: SharedStorage.defaults)
    private var authorized = false

    var body: some View {
        if authorized {
            HomeView()
        } else {
            OnboardingView(authorized: $authorized)
        }
    }
}
