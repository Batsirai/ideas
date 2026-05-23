import SwiftUI

struct SchedulesView: View {
    @EnvironmentObject var store: ScheduleStore
    @State private var editing: Schedule?

    var body: some View {
        NavigationStack {
            List {
                if store.schedules.isEmpty {
                    Text("No schedules yet. Tap + to add one.")
                        .foregroundStyle(.secondary)
                }
                ForEach(store.schedules) { schedule in
                    Button {
                        editing = schedule
                    } label: {
                        ScheduleRow(schedule: schedule)
                    }
                    .buttonStyle(.plain)
                    .swipeActions {
                        Button(role: .destructive) {
                            store.delete(schedule)
                        } label: { Label("Delete", systemImage: "trash") }
                        Button {
                            store.toggle(schedule)
                        } label: {
                            Label(schedule.isEnabled ? "Disable" : "Enable",
                                  systemImage: schedule.isEnabled ? "pause" : "play")
                        }
                        .tint(.orange)
                    }
                }
            }
            .navigationTitle("Schedules")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        editing = newSchedule()
                    } label: { Image(systemName: "plus") }
                }
            }
            .sheet(item: $editing) { sched in
                ScheduleEditorView(schedule: sched)
            }
        }
    }

    private func newSchedule() -> Schedule {
        Schedule(
            name: "Focus Window",
            weekdays: [2,3,4,5,6],
            startHour: 9, startMinute: 0,
            endHour: 17, endMinute: 0,
            selectionData: Data(),
            policy: .default
        )
    }
}

struct ScheduleRow: View {
    let schedule: Schedule

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(schedule.name).font(.headline)
                Text("\(timeString(schedule.startHour, schedule.startMinute)) – \(timeString(schedule.endHour, schedule.endMinute))")
                    .font(.subheadline).foregroundStyle(.secondary)
                Text(daysString(schedule.weekdays))
                    .font(.caption).foregroundStyle(.tertiary)
            }
            Spacer()
            if schedule.isEnabled {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
            } else {
                Image(systemName: "pause.circle.fill").foregroundStyle(.orange)
            }
        }
    }

    private func timeString(_ h: Int, _ m: Int) -> String {
        String(format: "%02d:%02d", h, m)
    }

    private func daysString(_ days: Set<Int>) -> String {
        let names = ["Sun","Mon","Tue","Wed","Thu","Fri","Sat"]
        let sorted = days.sorted()
        return sorted.map { names[$0 - 1] }.joined(separator: " · ")
    }
}
