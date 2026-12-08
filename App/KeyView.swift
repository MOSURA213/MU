import SwiftUI

/// Unlocking: tap the NFC key, scan the QR card, or wait out the emergency timer.
struct KeyView: View {
    @EnvironmentObject var store: MuStore
    @State private var reader = NFCReader()
    @State private var scanning = false
    @State private var message: String?

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            Screen(title: headline, trailing: "Key") {
                Text(message ?? subline(context.date))
                    .font(Face.text(18))
                    .foregroundStyle(Ink.mute)
                    .fixedSize(horizontal: false, vertical: true)

                if store.isOn, let at = store.saved.unlockAt {
                    Text(Countdown.text(from: context.date, to: at))
                        .font(Face.digits(96))
                        .foregroundStyle(Ink.ink)
                    Button("Cancel and stay dumb") { store.cancelWait(); message = nil }
                        .font(Face.label(13))
                        .foregroundStyle(Ink.mute)
                }

                Spacer()

                if store.isOn {
                    VStack(spacing: 12) {
                        if NFCReader.available && store.saved.keys.contains(where: { $0.kind == .nfc }) {
                            BigButton(title: "Tap NFC key", filled: true) { tapNFC() }
                        }
                        if store.saved.keys.contains(where: { $0.kind == .qr }) {
                            BigButton(title: "Scan QR key", filled: !NFCReader.available) { scanning = true }
                        }
                        if store.saved.unlockAt == nil {
                            Button { store.startEmergency(); message = nil } label: {
                                Caps("Lost your key? Wait \(MuStore.emergencyMinutes):00", color: Ink.mute)
                                    .frame(maxWidth: .infinity)
                                    .padding(16)
                            }
                        }
                    }
                } else {
                    BigButton(title: "Go dumb", filled: true) { store.lock() }
                }
            }
            .onChange(of: context.date) { _, now in store.checkWait(now: now) }
        }
        .buttonStyle(.plain)
        .onAppear {
            if let m = store.keyMessage { message = m; store.keyMessage = nil }
        }
        .sheet(isPresented: $scanning) {
            ZStack(alignment: .bottom) {
                QRScanner { code in
                    scanning = false
                    use(QRKey.secret(from: code))
                }
                .ignoresSafeArea()
                Caps("Point at your Mu card", color: Ink.paper, size: 14).padding(32)
            }
        }
    }

    private var headline: String {
        store.isOn ? (store.saved.unlockAt == nil ? "Dumb mode is on" : "Unlocking") : "Smart phone, for now"
    }

    private func subline(_ now: Date) -> String {
        guard store.isOn else { return "Everything is unlocked. Go dumb again whenever you like." }
        if store.saved.unlockAt != nil { return "Your full phone comes back when this reaches zero. Keep the app open or come back later." }
        if let since = store.saved.since {
            return "On since \(since.formatted(date: .omitted, time: .shortened)). Use your key to get your full phone back."
        }
        return "Use your key to get your full phone back."
    }

    private func tapNFC() {
        reader.scan(prompt: "Hold your Mu key to the top of the phone.") { serial in
            guard let serial else { return }
            use(serial)
        }
    }

    private func use(_ secret: String?) {
        guard let secret else { message = "That code isn't a Mu key."; return }
        switch store.useKey(secret: secret) {
        case .unlocked: message = nil
        case .waiting(let at): message = "Key accepted. Strict mode: your phone unlocks at \(at.formatted(date: .omitted, time: .shortened))."
        case .wrongKey: message = "That isn't one of your keys."
        case .notYet(let text): message = text
        }
    }
}

enum QRKey {
    /// Accepts "mu://key/SECRET" or a bare secret.
    static func secret(from code: String) -> String? {
        if let url = URL(string: code), url.scheme == "mu", url.host == "key" {
            return url.pathComponents.filter { $0 != "/" }.first
        }
        let trimmed = code.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}

struct BigButton: View {
    let title: String
    var filled = false
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title).font(Face.head(22))
                .foregroundStyle(filled ? Ink.paper : Ink.ink)
                .frame(maxWidth: .infinity, minHeight: 60)
                .background(filled ? Ink.ink : Color.clear)
                .overlay(Rectangle().stroke(Ink.ink, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
    }
}
