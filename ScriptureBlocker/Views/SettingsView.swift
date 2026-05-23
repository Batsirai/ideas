import SwiftUI
import FamilyControls

struct SettingsView: View {
    @AppStorage(SharedStorage.familyAuthorizedKey, store: SharedStorage.defaults)
    private var authorized = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Screen Time") {
                    let status = AuthorizationCenter.shared.authorizationStatus
                    HStack {
                        Text("Authorization")
                        Spacer()
                        Text(label(for: status)).foregroundStyle(.secondary)
                    }
                    if status != .approved {
                        Button("Re-request") {
                            Task {
                                try? await AuthorizationCenter.shared.requestAuthorization(for: .individual)
                                authorized = AuthorizationCenter.shared.authorizationStatus == .approved
                            }
                        }
                    }
                }
                Section("About") {
                    Text("ScriptureBlocker uses Apple's Family Controls to shield apps you choose. Unlock by typing a verse or by walking.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
        }
    }

    private func label(for status: AuthorizationStatus) -> String {
        switch status {
        case .approved: return "Approved"
        case .denied: return "Denied"
        case .notDetermined: return "Not set"
        @unknown default: return "Unknown"
        }
    }
}
