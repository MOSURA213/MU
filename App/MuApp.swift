import SwiftUI

@main
struct MuApp: App {
    @StateObject private var store = MuStore.shared
    @StateObject private var blocker = Blocker.shared
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(blocker)
                .onOpenURL { store.handle($0) }
                .onChange(of: phase) { _, new in
                    if new == .active { store.checkWait() }
                }
                .preferredColorScheme(.light)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var store: MuStore

    var body: some View {
        NavigationStack(path: $store.path) {
            HomeView()
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .tool(.phone): PhoneView()
                    case .tool(.notes): NotesView()
                    case .tool(.camera): CameraView()
                    case .tool(.alarm): AlarmView()
                    case .tool: HomeView()
                    case .key: KeyView()
                    case .setup: SetupView()
                    }
                }
        }
        .tint(Ink.ink)
    }
}

/// The paper ground and the BACK row every inner screen uses.
struct Screen<Content: View>: View {
    let title: String
    var trailing: String? = nil
    @ViewBuilder var content: Content
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            HStack {
                Button { dismiss() } label: { Caps("← Back").padding(.vertical, 12) }
                Spacer()
                if let trailing { Caps(trailing) }
            }
            Text(title)
                .font(Face.head(52))
                .tracking(-1.5)
                .foregroundStyle(Ink.ink)
            content
        }
        .padding(.horizontal, 28)
        .padding(.top, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Ink.paper.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }
}
