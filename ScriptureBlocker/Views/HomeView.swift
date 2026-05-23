import SwiftUI

struct HomeView: View {
    @EnvironmentObject var unlock: UnlockCoordinator

    var body: some View {
        TabView {
            SchedulesView()
                .tabItem { Label("Schedules", systemImage: "calendar") }
            QuickSessionView()
                .tabItem { Label("Focus", systemImage: "timer") }
            VersesView()
                .tabItem { Label("Verses", systemImage: "book") }
            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .sheet(item: $unlock.pending) { pending in
            UnlockView(pending: pending)
        }
    }
}
