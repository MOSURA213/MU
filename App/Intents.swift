import AppIntents

/// "Go dumb" for Shortcuts, e.g. an NFC automation on your key or a bedtime automation.
/// There is deliberately no shortcut to switch dumb mode off: that takes a key.
struct GoDumbIntent: AppIntent {
    static var title: LocalizedStringResource = "Go dumb"
    static var description = IntentDescription("Turns on Mu's dumb mode.")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let store = MuStore.shared
        guard !store.saved.keys.isEmpty else {
            return .result(dialog: "Pair a key in Mu first.")
        }
        store.lock()
        return .result(dialog: "Dumb mode is on.")
    }
}

struct MuShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: GoDumbIntent(), phrases: ["Go dumb with \(.applicationName)"], shortTitle: "Go dumb", systemImageName: "moon")
    }
}
