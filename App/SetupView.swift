import SwiftUI
import FamilyControls

/// Only reachable while dumb mode is off, so it can't be used to cheat.
struct SetupView: View {
    @EnvironmentObject var store: MuStore
    @EnvironmentObject var blocker: Blocker
    @State private var picking = false
    @State private var reader = NFCReader()
    @State private var card: MuKey?
    @State private var note: String?

    var body: some View {
        Screen(title: "Setup") {
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    keysSection
                    blockSection
                    strictSection
                    musicSection
                    homeSection
                }
                .padding(.bottom, 40)
            }
            .scrollIndicators(.hidden)
        }
        .buttonStyle(.plain)
        .foregroundStyle(Ink.ink)
        .familyActivityPicker(isPresented: $picking, selection: $store.saved.blocked)
        .sheet(item: $card) { key in KeyCardSheet(key: key) }
    }

    // MARK: Keys

    private var keysSection: some View {
        Block(title: "Keys") {
            ForEach($store.saved.keys) { $key in
                KeyRow(key: $key) { card = key } onDelete: {
                    store.saved.keys.removeAll { $0.id == key.id }
                }
            }
            if store.saved.keys.isEmpty {
                Text("Pair at least one key before going dumb. A key is the only way back to your full phone, apart from a \(MuStore.emergencyMinutes)-minute wait.")
                    .font(Face.text(16)).foregroundStyle(Ink.mute)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let note {
                Text(note).font(Face.text(16)).foregroundStyle(Ink.mute)
            }
            HStack(spacing: 12) {
                if NFCReader.available {
                    BigButton(title: "+ NFC tag") { pairNFC() }
                }
                BigButton(title: "+ QR card") {
                    let key = MuKey(name: "Card \(store.saved.keys.count + 1)", kind: .qr, secret: MuKey.newSecret())
                    store.saved.keys.append(key)
                    card = key
                }
            }
        }
    }

    private func pairNFC() {
        reader.scan(prompt: "Hold a blank NFC tag to the top of the phone.") { serial in
            guard let serial else { return }
            if store.saved.keys.contains(where: { $0.secret == serial }) {
                note = "That tag is already one of your keys."
                return
            }
            store.saved.keys.append(MuKey(name: "Tag \(store.saved.keys.count + 1)", kind: .nfc, secret: serial))
            note = "Tag paired."
        }
    }

    // MARK: Blocking

    private var blockSection: some View {
        Block(title: "Blocked in dumb mode") {
            if blocker.authorized {
                let s = store.saved.blocked
                Text("\(s.applicationTokens.count) apps · \(s.categoryTokens.count) categories · \(s.webDomainTokens.count) sites")
                    .font(Face.bold(20))
                BigButton(title: "Choose what to block") { picking = true }
            } else {
                Text(blocker.problem ?? "Mu uses Screen Time to block the apps you choose while dumb mode is on.")
                    .font(Face.text(16)).foregroundStyle(Ink.mute)
                    .fixedSize(horizontal: false, vertical: true)
                BigButton(title: "Allow Screen Time access") {
                    Task { await blocker.requestAccess() }
                }
            }
        }
    }

    // MARK: Strict mode

    private var strictSection: some View {
        Block(title: "Strict mode · wait after using a key") {
            HStack(spacing: 0) {
                ForEach([0, 5, 10, 30], id: \.self) { m in
                    let on = store.saved.delayMinutes == m
                    Button { store.saved.delayMinutes = m } label: {
                        Text(m == 0 ? "Off" : "\(m)m")
                            .font(Face.bold(17))
                            .foregroundStyle(on ? Ink.paper : Ink.ink)
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .background(on ? Ink.ink : Color.clear)
                    }
                }
            }
            .overlay(Rectangle().stroke(Ink.ink, lineWidth: 1.5))
        }
    }

    // MARK: Music

    private var musicSection: some View {
        Block(title: "Music opens") {
            HStack(spacing: 0) {
                ForEach([("spotify", "Spotify"), ("apple", "Apple Music")], id: \.0) { id, name in
                    let on = store.saved.musicApp == id
                    Button { store.saved.musicApp = id } label: {
                        Text(name)
                            .font(Face.bold(17))
                            .foregroundStyle(on ? Ink.paper : Ink.ink)
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .background(on ? Ink.ink : Color.clear)
                    }
                }
            }
            .overlay(Rectangle().stroke(Ink.ink, lineWidth: 1.5))
        }
    }

    // MARK: Home screen

    private var homeSection: some View {
        Block(title: "Make Mu your home screen") {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(steps.enumerated()), id: \.offset) { i, step in
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text("\(i + 1)").font(Face.digits(18))
                        Text(step).font(Face.text(16)).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    private let steps = [
        "Long-press the home screen, tap the page dots and hide every page except one.",
        "Move all apps off that page. They stay in the App Library.",
        "Add Mu Clock (medium) at the top and Mu Tools (large) under it. Together they fill the page. Keep Mu alone in the dock.",
        "Pick a plain paper-colored wallpaper.",
        "Settings › Accessibility › Display & Text Size › Color Filters › Grayscale, for the full e-ink feel.",
        "Optional: in Shortcuts, make an NFC automation for your tag that opens mu://lock, so tapping the key at night turns dumb mode on.",
    ]
}

private struct Block<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Caps(title)
            content
        }
    }
}

private struct KeyRow: View {
    @Binding var key: MuKey
    let onCard: () -> Void
    let onDelete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Rule()
            HStack {
                TextField("Name", text: $key.name).font(Face.bold(22))
                Spacer()
                Caps(key.kind == .nfc ? "NFC" : "QR")
            }
            HStack {
                Menu {
                    Button("Any time") { key.fromHour = nil }
                    ForEach([6, 9, 12, 17, 18, 20], id: \.self) { h in
                        Button("After \(MuKey.hourText(h))") { key.fromHour = h }
                    }
                } label: { Caps(key.ruleText + " ▾", color: Ink.ink) }
                Spacer()
                if key.kind == .qr {
                    Button("Card", action: onCard).font(Face.label(13))
                }
                Button("Remove", role: .destructive, action: onDelete).font(Face.label(13)).foregroundStyle(Ink.dot)
            }
            .padding(.bottom, 4)
        }
    }
}

/// The printable key card, matching the design: QR in ink with 無 in the middle.
struct KeyCard: View {
    let key: MuKey
    var body: some View {
        HStack(spacing: 40) {
            ZStack {
                if let img = QRImage.make(key.qrPayload) {
                    Image(uiImage: img).interpolation(.none).resizable().scaledToFit()
                }
                Text("無").font(.system(size: 44, weight: .black))
                    .frame(width: 64, height: 64)
                    .background(Ink.paper)
            }
            .frame(width: 260, height: 260)
            VStack(alignment: .leading, spacing: 0) {
                Caps("Mu · key", size: 12)
                Text(key.name).font(Face.head(46)).tracking(-1.5).lineLimit(2).minimumScaleFactor(0.6)
                    .padding(.top, 8)
                Spacer()
                Text("Scan in Mu to get your full phone back. Keep it somewhere you have to walk to.")
                    .font(Face.text(15)).foregroundStyle(Ink.mute)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
                Rule()
                Caps(key.ruleText, size: 12).padding(.top, 10)
            }
            .frame(height: 260)
        }
        .foregroundStyle(Ink.ink)
        .padding(.horizontal, 40)
        .padding(.vertical, 36)
        .frame(width: 600, height: 380)
        .background(Ink.paper)
    }
}

struct KeyCardSheet: View {
    let key: MuKey
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 24) {
            HStack {
                Spacer()
                Button { dismiss() } label: { Caps("Done", color: Ink.ink).padding(.vertical, 12) }
            }
            KeyCard(key: key)
                .scaleEffect(0.55)
                .frame(width: 330, height: 210)
                .overlay(Rectangle().stroke(Ink.pale, lineWidth: 1))
            Text("Print this card or save the image. Your camera app can also scan it to unlock.")
                .font(Face.text(16)).foregroundStyle(Ink.mute)
                .multilineTextAlignment(.center)
            if let image = render() {
                ShareLink(item: image, preview: SharePreview(key.name, image: image)) {
                    Text("Print or save").font(Face.head(22))
                        .foregroundStyle(Ink.paper)
                        .frame(maxWidth: .infinity, minHeight: 60)
                        .background(Ink.ink)
                }
            }
            Spacer()
        }
        .buttonStyle(.plain)
        .padding(28)
        .background(Ink.paper.ignoresSafeArea())
    }

    @MainActor private func render() -> Image? {
        let renderer = ImageRenderer(content: KeyCard(key: key))
        renderer.scale = 3
        guard let ui = renderer.uiImage else { return nil }
        return Image(uiImage: ui)
    }
}
