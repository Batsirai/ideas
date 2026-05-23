import SwiftUI
import FamilyControls

struct OnboardingView: View {
    @Binding var authorized: Bool
    @State private var error: String?
    @State private var working = false

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "book.closed.fill")
                .resizable().scaledToFit().frame(width: 96, height: 96)
                .foregroundStyle(.tint)
            Text("ScriptureBlocker")
                .font(.largeTitle).bold()
            Text("Block distracting apps. Unlock with a verse or a walk.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal)
            Spacer()
            Button {
                Task { await authorize() }
            } label: {
                Text(working ? "Requesting…" : "Enable Screen Time access")
                    .frame(maxWidth: .infinity)
                    .padding()
            }
            .buttonStyle(.borderedProminent)
            .disabled(working)
            .padding(.horizontal)

            if let error {
                Text(error).foregroundStyle(.red).font(.footnote).padding(.horizontal)
            }
            Text("Required so the app can shield other apps on this device. Apple shows a consent prompt next.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            Spacer().frame(height: 24)
        }
    }

    private func authorize() async {
        working = true
        defer { working = false }
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            authorized = AuthorizationCenter.shared.authorizationStatus == .approved
            if !authorized { error = "Authorization not granted." }
        } catch {
            self.error = error.localizedDescription
        }
    }
}
