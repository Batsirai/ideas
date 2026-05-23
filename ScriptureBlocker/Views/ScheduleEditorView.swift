import SwiftUI
import FamilyControls

struct ScheduleEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var store: ScheduleStore

    @State var schedule: Schedule
    @State private var selection: FamilyActivitySelection
    @State private var showPicker = false
    @State private var startDate: Date
    @State private var endDate: Date

    init(schedule: Schedule) {
        _schedule = State(initialValue: schedule)
        _selection = State(initialValue: schedule.decodedSelection())
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        _startDate = State(initialValue: cal.date(byAdding: .minute,
            value: schedule.startHour * 60 + schedule.startMinute, to: today) ?? today)
        _endDate = State(initialValue: cal.date(byAdding: .minute,
            value: schedule.endHour * 60 + schedule.endMinute, to: today) ?? today)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("Name", text: $schedule.name)
                }
                Section("Window") {
                    DatePicker("Start", selection: $startDate, displayedComponents: .hourAndMinute)
                    DatePicker("End", selection: $endDate, displayedComponents: .hourAndMinute)
                    WeekdayPicker(selection: $schedule.weekdays)
                }
                Section("Apps") {
                    Button(selection.applicationTokens.isEmpty ? "Choose apps to block" :
                            "\(selection.applicationTokens.count) app(s) · \(selection.categoryTokens.count) categor\(selection.categoryTokens.count == 1 ? "y" : "ies")") {
                        showPicker = true
                    }
                }
                Section("Unlock policy") {
                    UnlockPolicyEditor(policy: $schedule.policy)
                }
                Section("Enabled") {
                    Toggle("Enforce this schedule", isOn: $schedule.isEnabled)
                }
            }
            .navigationTitle("Schedule")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).disabled(!canSave)
                }
            }
            .familyActivityPicker(isPresented: $showPicker, selection: $selection)
        }
    }

    private var canSave: Bool {
        !schedule.name.trimmingCharacters(in: .whitespaces).isEmpty
            && !schedule.weekdays.isEmpty
            && (!selection.applicationTokens.isEmpty || !selection.categoryTokens.isEmpty)
    }

    private func save() {
        let cal = Calendar.current
        let s = cal.dateComponents([.hour, .minute], from: startDate)
        let e = cal.dateComponents([.hour, .minute], from: endDate)
        schedule.startHour = s.hour ?? 9
        schedule.startMinute = s.minute ?? 0
        schedule.endHour = e.hour ?? 17
        schedule.endMinute = e.minute ?? 0
        schedule.selectionData = (try? JSONEncoder().encode(selection)) ?? Data()
        store.upsert(schedule)
        dismiss()
    }
}

struct WeekdayPicker: View {
    @Binding var selection: Set<Int>
    private let labels = ["S","M","T","W","T","F","S"]

    var body: some View {
        HStack {
            ForEach(1...7, id: \.self) { day in
                let on = selection.contains(day)
                Button {
                    if on { selection.remove(day) } else { selection.insert(day) }
                } label: {
                    Text(labels[day - 1])
                        .font(.subheadline.weight(.semibold))
                        .frame(width: 36, height: 36)
                        .background(on ? Color.accentColor : Color.gray.opacity(0.2))
                        .foregroundStyle(on ? .white : .primary)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct UnlockPolicyEditor: View {
    @Binding var policy: UnlockPolicy
    @State private var methodKind: MethodKind
    @State private var stepTarget: Int

    enum MethodKind: String, CaseIterable, Identifiable {
        case typing, walk, both
        var id: String { rawValue }
        var label: String {
            switch self {
            case .typing: return "Type verse"
            case .walk: return "Walk"
            case .both: return "Either"
            }
        }
    }

    init(policy: Binding<UnlockPolicy>) {
        _policy = policy
        switch policy.wrappedValue.method {
        case .typing:
            _methodKind = State(initialValue: .typing)
            _stepTarget = State(initialValue: 100)
        case .walk(let n):
            _methodKind = State(initialValue: .walk)
            _stepTarget = State(initialValue: n)
        case .eitherTypingOrWalk(let n):
            _methodKind = State(initialValue: .both)
            _stepTarget = State(initialValue: n)
        }
    }

    var body: some View {
        Picker("Friction", selection: $methodKind) {
            ForEach(MethodKind.allCases) { Text($0.label).tag($0) }
        }
        .onChange(of: methodKind) { _, _ in syncMethod() }

        if methodKind != .typing {
            Stepper("Walk \(stepTarget) steps", value: $stepTarget, in: 25...2000, step: 25)
                .onChange(of: stepTarget) { _, _ in syncMethod() }
        }

        Picker("Delay before unlock", selection: $policy.delaySeconds) {
            Text("None").tag(0)
            Text("15s").tag(15)
            Text("30s").tag(30)
            Text("60s").tag(60)
        }

        Picker("Release for", selection: $policy.releaseWindowMinutes) {
            Text("1 min").tag(1)
            Text("5 min").tag(5)
            Text("10 min").tag(10)
            Text("30 min").tag(30)
        }

        Picker("Max unlocks per day", selection: Binding(
            get: { policy.maxUnlocksPerDay ?? -1 },
            set: { policy.maxUnlocksPerDay = ($0 == -1) ? nil : $0 }
        )) {
            Text("Unlimited").tag(-1)
            Text("1").tag(1)
            Text("3").tag(3)
            Text("5").tag(5)
            Text("10").tag(10)
        }
    }

    private func syncMethod() {
        switch methodKind {
        case .typing: policy.method = .typing
        case .walk: policy.method = .walk(targetSteps: stepTarget)
        case .both: policy.method = .eitherTypingOrWalk(targetSteps: stepTarget)
        }
    }
}
