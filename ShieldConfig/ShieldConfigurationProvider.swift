import ManagedSettings
import ManagedSettingsUI
import UIKit

final class ShieldConfigurationProvider: ShieldConfigurationDataSource {

    override func configuration(shielding application: Application) -> ShieldConfiguration {
        baseConfiguration(appName: application.localizedDisplayName)
    }

    override func configuration(shielding application: Application,
                                in category: ActivityCategory) -> ShieldConfiguration {
        baseConfiguration(appName: application.localizedDisplayName ?? category.localizedDisplayName)
    }

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        baseConfiguration(appName: webDomain.domain)
    }

    override func configuration(shielding webDomain: WebDomain,
                                in category: ActivityCategory) -> ShieldConfiguration {
        baseConfiguration(appName: webDomain.domain ?? category.localizedDisplayName)
    }

    // MARK: - Helpers

    private func baseConfiguration(appName: String?) -> ShieldConfiguration {
        let preview = randomVersePreview() ?? "Take a breath. Open ScriptureBlocker to unlock."
        let title = ShieldConfiguration.Label(
            text: appName.map { "\($0) is paused." } ?? "App paused.",
            color: .white
        )
        let subtitle = ShieldConfiguration.Label(
            text: preview,
            color: UIColor(white: 1.0, alpha: 0.85)
        )
        let primary = ShieldConfiguration.Label(text: "Unlock with a verse", color: .white)
        let secondary = ShieldConfiguration.Label(text: "Not now",
                                                  color: UIColor(white: 1.0, alpha: 0.7))
        return ShieldConfiguration(
            backgroundBlurStyle: .systemMaterialDark,
            backgroundColor: UIColor(red: 0.06, green: 0.09, blue: 0.18, alpha: 1.0),
            icon: nil,
            title: title,
            subtitle: subtitle,
            primaryButtonLabel: primary,
            primaryButtonBackgroundColor: UIColor.systemBlue,
            secondaryButtonLabel: secondary
        )
    }

    private func randomVersePreview() -> String? {
        let verses = VerseStore.loadAnywhere()
        guard let v = verses.randomElement() else { return nil }
        let trimmed = v.text.count > 140 ? String(v.text.prefix(137)) + "…" : v.text
        return "\"\(trimmed)\" — \(v.reference)"
    }
}
