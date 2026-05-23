import SwiftUI
import FamilyControls

struct QuickSessionView: View {
    @State private var selection = FamilyActivitySelection()
    @State private var showPicker = false
    @State private var durationMinutes = 30
    @State private var policy = UnlockPolicy.default
    @State private var active: QuickSession?

    init() {
        if let s = QuickSessionStore.load(), s.endsAt > Date() {
            _active = State(initialValue: s)
            _selection = State(initialValue: s.decodedSelection())
            _policy = State(initialValue: s.policy)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                if let active {
                    Section("Active session") {
                        Text("Ends \(active.endsAt.formatted(date: .omitted, time: .shortened))")
                        Button("End now", role: .destructive) { end() }
                    }
                } else {
                    Section("Apps to block") {
                        Button(selection.applicationTokens.isEmpty ? "Choose apps" :
                            "\(selection.applicationTokens.count) selected") {
                            showPicker = true
                        }
                    }
                    Section("Duration") {
                        Picker("Length", selection: $durationMinutes) {
                            Text("15 min").tag(15)
                            Text("30 min").tag(30)
                            Text("1 hour").tag(60)
                            Text("2 hours").tag(120)
                            Text("4 hours").tag(240)
                        }
                    }
                    Section("Unlock policy") {
                        UnlockPolicyEditor(policy: $policy)
                    }
                    Section {
                        Button("Start focus session") { start() }
                            .disabled(selection.applicationTokens.isEmpty && selection.categoryTokens.isEmpty)
                    }
                }
            }
            .navigationTitle("Focus")
            .familyActivityPicker(isPresented: $showPicker, selection: $selection)
        }
    }

    private func start() {
        let now = Date()
        let session = QuickSession(
            startedAt: now,
            endsAt: now.addingTimeInterval(TimeInterval(durationMinutes) * 60),
            selectionData: (try? JSONEncoder().encode(selection)) ?? Data(),
            policy: policy
        )
        QuickSessionStore.save(session)
        BlockingManager.applyQuickSession(session)
        BlockingManager.scheduleQuickSessionEnd(session)
        active = session
    }

    private func end() {
        BlockingManager.clearQuickSession()
        QuickSessionStore.save(nil)
        active = nil
    }
}
