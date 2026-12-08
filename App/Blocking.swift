import SwiftUI
import FamilyControls
import ManagedSettings

/// App blocking through Apple's Screen Time API.
/// It only works once Apple has approved the Family Controls permission for Mu;
/// until then, asking for access fails and Mu says so in Setup.
@MainActor
final class Blocker: ObservableObject {
    static let shared = Blocker()

    @Published var authorized = AuthorizationCenter.shared.authorizationStatus == .approved
    @Published var problem: String?

    private static let store = ManagedSettingsStore(named: ManagedSettingsStore.Name("mu"))

    func requestAccess() async {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            authorized = AuthorizationCenter.shared.authorizationStatus == .approved
            problem = authorized ? nil : "Screen Time access was not granted."
        } catch {
            authorized = false
            problem = "App blocking isn't available in this build yet. It needs Apple's approval of the Family Controls permission."
        }
    }

    /// Shields the chosen apps, categories and websites while dumb mode is on.
    static func apply(on: Bool, selection: FamilyActivitySelection) {
        guard AuthorizationCenter.shared.authorizationStatus == .approved else { return }
        if on {
            store.shield.applications = selection.applicationTokens.isEmpty ? nil : selection.applicationTokens
            store.shield.applicationCategories = selection.categoryTokens.isEmpty ? nil : .specific(selection.categoryTokens)
            store.shield.webDomains = selection.webDomainTokens.isEmpty ? nil : selection.webDomainTokens
            store.shield.webDomainCategories = selection.categoryTokens.isEmpty ? nil : .specific(selection.categoryTokens)
        } else {
            store.clearAllSettings()
        }
    }
}
