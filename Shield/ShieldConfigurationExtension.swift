import ManagedSettings
import ManagedSettingsUI
import UIKit

/// The "Not now." screen iOS shows over a blocked app.
class ShieldConfigurationExtension: ShieldConfigurationDataSource {
    private let ink = UIColor(red: 0x3A/255, green: 0x38/255, blue: 0x35/255, alpha: 1)
    private let paper = UIColor(red: 0xF2/255, green: 0xEF/255, blue: 0xE8/255, alpha: 1)
    private let pale = UIColor(red: 0xBD/255, green: 0xB8/255, blue: 0xAD/255, alpha: 1)

    private func shield(_ name: String?) -> ShieldConfiguration {
        ShieldConfiguration(
            backgroundBlurStyle: nil,
            backgroundColor: ink,
            icon: nil,
            title: ShieldConfiguration.Label(text: "Not now.", color: paper),
            subtitle: ShieldConfiguration.Label(text: "\(name ?? "This app") is resting until you use your Mu key.", color: pale),
            primaryButtonLabel: ShieldConfiguration.Label(text: "Close", color: ink),
            primaryButtonBackgroundColor: paper,
            secondaryButtonLabel: nil
        )
    }

    override func configuration(shielding application: Application) -> ShieldConfiguration {
        shield(application.localizedDisplayName)
    }

    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        shield(application.localizedDisplayName)
    }

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        shield(webDomain.domain)
    }

    override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration {
        shield(webDomain.domain)
    }
}
