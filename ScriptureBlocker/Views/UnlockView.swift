import SwiftUI

struct UnlockView: View {
    let pending: UnlockCoordinator.PendingUnlock
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var unlock: UnlockCoordinator
    @EnvironmentObject var verses: VerseStore
    @EnvironmentObject var schedules: ScheduleStore

    @State private var delayRemaining: Int = 0
    @State private var timer: Timer?
    @State private var mode: Mode = .undecided
    @State private var verse: Verse?
    @StateObject private var pedometer = PedometerService()
    @State private var typed = ""
    @State private var statusMessage: String?

    enum Mode { case undecided, typing, walking }

    private var policy: UnlockPolicy {
        if let s = schedules.schedules.first(where: { "schedule_\($0.id.uuidString)" == pending.storeName }) {
            return s.policy
        }
        if let q = QuickSessionStore.load(), pending.storeName == ShieldStoreNames.quickSession.rawValue {
            return q.policy
        }
        return .default
    }

    private var allowsTyping: Bool {
        switch policy.method {
        case .typing, .eitherTypingOrWalk: return true
        case .walk: return false
        }
    }

    private var allowsWalking: Bool {
        switch policy.method {
        case .walk, .eitherTypingOrWalk: return true
        case .typing: return false
        }
    }

    private var stepTarget: Int { policy.method.targetSteps ?? 100 }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    header
                    if mode == .undecided {
                        chooser
                    } else if mode == .typing {
                        typingArea
                    } else {
                        walkingArea
                    }
                    if let msg = statusMessage {
                        Text(msg).foregroundStyle(.red).font(.footnote)
                    }
                }
                .padding()
            }
            .navigationTitle("Unlock")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismissAll() }
                }
            }
            .onAppear(perform: setup)
            .onDisappear {
                timer?.invalidate()
                pedometer.stop()
            }
        }
    }

    // MARK: subviews

    private var header: some View {
        VStack(spacing: 8) {
            Image(systemName: "hand.raised.fill")
                .resizable().scaledToFit().frame(width: 48, height: 48)
                .foregroundStyle(.tint)
            Text("Pause before scrolling")
                .font(.title2.weight(.semibold))
                .multilineTextAlignment(.center)
            if let limit = policy.maxUnlocksPerDay {
                let used = UnlockTracker.currentLedger().counts[UnlockTracker.tokenKey(from: pending.tokenData), default: 0]
                Text("\(max(0, limit - used)) unlock\(limit - used == 1 ? "" : "s") left today")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
    }

    private var chooser: some View {
        VStack(spacing: 12) {
            if allowsTyping {
                Button {
                    mode = .typing
                    startDelay()
                } label: {
                    Label("Type a verse", systemImage: "keyboard")
                        .frame(maxWidth: .infinity).padding()
                }.buttonStyle(.borderedProminent)
            }
            if allowsWalking {
                Button {
                    mode = .walking
                    startDelay()
                    pedometer.start()
                } label: {
                    Label("Walk \(stepTarget) steps", systemImage: "figure.walk")
                        .frame(maxWidth: .infinity).padding()
                }.buttonStyle(.bordered)
            }
        }
    }

    private var typingArea: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let verse {
                VStack(alignment: .leading, spacing: 6) {
                    Text(verse.reference).font(.headline)
                    Text(verse.text).font(.body)
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.secondary.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            TextEditor(text: $typed)
                .frame(minHeight: 160)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(.secondary.opacity(0.3)))
            Button(action: tryUnlockTyping) {
                Text(delayRemaining > 0 ? "Wait \(delayRemaining)s" : "Unlock")
                    .frame(maxWidth: .infinity).padding()
            }
            .buttonStyle(.borderedProminent)
            .disabled(delayRemaining > 0 || typed.trimmingCharacters(in: .whitespaces).isEmpty)
        }
    }

    private var walkingArea: some View {
        VStack(spacing: 20) {
            if !pedometer.isAvailable {
                Text("Step counting isn't available on this device.")
                    .foregroundStyle(.red)
            }
            ZStack {
                Circle().stroke(Color.secondary.opacity(0.2), lineWidth: 16)
                Circle()
                    .trim(from: 0, to: min(1.0, CGFloat(pedometer.currentSteps) / CGFloat(stepTarget)))
                    .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut(duration: 0.3), value: pedometer.currentSteps)
                VStack {
                    Text("\(pedometer.currentSteps)").font(.system(size: 60, weight: .bold))
                    Text("/ \(stepTarget) steps").foregroundStyle(.secondary)
                }
            }
            .frame(width: 220, height: 220)
            Text("Keep the phone in your hand or pocket and walk.")
                .font(.footnote).foregroundStyle(.secondary)
            Button(action: tryUnlockWalk) {
                Text(delayRemaining > 0 ? "Wait \(delayRemaining)s" : "Unlock")
                    .frame(maxWidth: .infinity).padding()
            }
            .buttonStyle(.borderedProminent)
            .disabled(delayRemaining > 0 || pedometer.currentSteps < stepTarget)
        }
    }

    // MARK: actions

    private func setup() {
        verse = verses.random()
        let key = UnlockTracker.tokenKey(from: pending.tokenData)
        if !UnlockTracker.canUnlock(tokenKey: key, limit: policy.maxUnlocksPerDay) {
            statusMessage = "You've used your unlocks for today."
        }
        switch policy.method {
        case .typing:
            mode = .typing
            startDelay()
        case .walk:
            mode = .walking
            startDelay()
            pedometer.start()
        case .eitherTypingOrWalk:
            mode = .undecided
        }
    }

    private func startDelay() {
        delayRemaining = policy.delaySeconds
        timer?.invalidate()
        guard delayRemaining > 0 else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { t in
            DispatchQueue.main.async {
                if delayRemaining > 0 { delayRemaining -= 1 }
                if delayRemaining == 0 { t.invalidate() }
            }
        }
    }

    private func tryUnlockTyping() {
        guard let verse else { return }
        if VerseMatcher.matches(typed: typed, target: verse.text) {
            grantRelease()
        } else {
            let sim = Int(VerseMatcher.similarity(typed, verse.text) * 100)
            statusMessage = "Not quite — \(sim)% match. Keep going."
        }
    }

    private func tryUnlockWalk() {
        if pedometer.currentSteps >= stepTarget {
            grantRelease()
        }
    }

    private func grantRelease() {
        let key = UnlockTracker.tokenKey(from: pending.tokenData)
        guard UnlockTracker.canUnlock(tokenKey: key, limit: policy.maxUnlocksPerDay) else {
            statusMessage = "Daily limit reached."
            return
        }
        UnlockTracker.recordUnlock(tokenKey: key)
        BlockingManager.release(tokenData: pending.tokenData,
                                storeName: pending.storeName,
                                durationMinutes: policy.releaseWindowMinutes)
        dismissAll()
    }

    private func dismissAll() {
        timer?.invalidate()
        pedometer.stop()
        unlock.dismiss()
        dismiss()
    }
}
