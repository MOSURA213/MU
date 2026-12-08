import SwiftUI
import FamilyControls

/// A physical key that switches dumb mode off: an NFC tag or a printed QR card.
struct MuKey: Codable, Identifiable, Hashable {
    enum Kind: String, Codable { case nfc, qr }
    var id = UUID()
    var name: String
    var kind: Kind
    /// NFC: the tag's serial number in hex. QR: the random secret printed in the code.
    var secret: String
    /// If set, the key only works from this hour (0–23) until midnight.
    var fromHour: Int?

    var qrPayload: String { "mu://key/\(secret)" }
    var ruleText: String {
        guard let h = fromHour else { return "Works any time" }
        return "Works after \(MuKey.hourText(h))"
    }
    static func hourText(_ h: Int) -> String {
        let hr = h % 12 == 0 ? 12 : h % 12
        return "\(hr) \(h < 12 ? "AM" : "PM")"
    }
    static func newSecret() -> String {
        let chars = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
        return String((0..<24).map { _ in chars.randomElement()! })
    }
}

struct Favorite: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var number: String
}

struct Note: Codable, Identifiable, Hashable {
    var id = UUID()
    var text: String
    var edited = Date()
    var title: String {
        let first = text.split(separator: "\n").first.map(String.init) ?? ""
        return first.isEmpty ? "Empty note" : first
    }
}

struct MuAlarm: Codable, Identifiable, Hashable {
    var id = UUID()
    var hour: Int
    var minute: Int
    /// Weekdays it repeats on, 1 = Sunday … 7 = Saturday. Empty = once.
    var days: [Int] = []
    var enabled = true

    var timeText: String {
        let h = hour % 12 == 0 ? 12 : hour % 12
        return String(format: "%d:%02d", h, minute) + (hour < 12 ? " AM" : " PM")
    }
    var daysText: String {
        if days.isEmpty { return "Once" }
        if days.count == 7 { return "Every day" }
        if Set(days) == [2, 3, 4, 5, 6] { return "Weekdays" }
        if Set(days) == [1, 7] { return "Weekends" }
        let names = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
        return days.sorted().map { names[$0 - 1] }.joined(separator: " ")
    }
    /// The next time this alarm rings after `now`.
    func next(after now: Date) -> Date? {
        guard enabled else { return nil }
        let cal = Calendar.current
        var best: Date?
        for offset in 0..<8 {
            guard let day = cal.date(byAdding: .day, value: offset, to: now),
                  let at = cal.date(bySettingHour: hour, minute: minute, second: 0, of: day), at > now else { continue }
            if days.isEmpty || days.contains(cal.component(.weekday, from: at)) {
                if best == nil || at < best! { best = at }
            }
        }
        return best
    }
}

enum Route: Hashable {
    case tool(Tool)
    case key
    case setup
}

/// What happened when a key was used.
enum KeyResult: Equatable {
    case unlocked
    case waiting(until: Date)
    case wrongKey
    case notYet(String)
}

@MainActor
final class MuStore: ObservableObject {
    static let shared = MuStore()

    struct Saved: Codable {
        var dumbMode = false
        var since: Date?
        var keys: [MuKey] = []
        var favorites: [Favorite] = []
        var notes: [Note] = []
        var delayMinutes = 10
        var unlockAt: Date?
        var blocked = FamilyActivitySelection()
        var musicApp = "spotify"
        var alarms: [MuAlarm] = []

        init() {}

        /// Reads older saves too: anything missing keeps its default.
        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            dumbMode = try c.decodeIfPresent(Bool.self, forKey: .dumbMode) ?? false
            since = try c.decodeIfPresent(Date.self, forKey: .since)
            keys = try c.decodeIfPresent([MuKey].self, forKey: .keys) ?? []
            favorites = try c.decodeIfPresent([Favorite].self, forKey: .favorites) ?? []
            notes = try c.decodeIfPresent([Note].self, forKey: .notes) ?? []
            delayMinutes = try c.decodeIfPresent(Int.self, forKey: .delayMinutes) ?? 10
            unlockAt = try c.decodeIfPresent(Date.self, forKey: .unlockAt)
            blocked = (try? c.decodeIfPresent(FamilyActivitySelection.self, forKey: .blocked)) ?? FamilyActivitySelection()
            musicApp = try c.decodeIfPresent(String.self, forKey: .musicApp) ?? "spotify"
            alarms = try c.decodeIfPresent([MuAlarm].self, forKey: .alarms) ?? []
        }
    }

    @Published var saved: Saved { didSet { persist() } }
    @Published var path: [Route] = []
    /// A message to show after a key was used from outside the app (system camera).
    @Published var keyMessage: String?

    static let emergencyMinutes = 30
    private let defaultsKey = "mu.saved.v1"

    private init() {
        if let data = UserDefaults.standard.data(forKey: defaultsKey),
           let s = try? JSONDecoder().decode(Saved.self, from: data) {
            saved = s
        } else {
            saved = Saved()
        }
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(saved) {
            UserDefaults.standard.set(data, forKey: defaultsKey)
        }
    }

    // MARK: Dumb mode

    var isOn: Bool { saved.dumbMode }

    func lock() {
        saved.dumbMode = true
        saved.since = Date()
        saved.unlockAt = nil
        Blocker.apply(on: true, selection: saved.blocked)
        path = []
    }

    private func unlockNow() {
        saved.dumbMode = false
        saved.unlockAt = nil
        Blocker.apply(on: false, selection: saved.blocked)
    }

    /// Finishes a strict-mode or emergency wait once its time has come.
    func checkWait(now: Date = Date()) {
        if let at = saved.unlockAt, at <= now, saved.dumbMode { unlockNow() }
    }

    /// Starts the wait for unlocking with no key.
    func startEmergency() {
        let at = Date().addingTimeInterval(TimeInterval(Self.emergencyMinutes * 60))
        if let current = saved.unlockAt, current < at { return }
        saved.unlockAt = at
    }

    func cancelWait() { saved.unlockAt = nil }

    /// Checks a key (NFC serial or QR secret) and unlocks, or starts the strict-mode wait.
    @discardableResult
    func useKey(secret: String, now: Date = Date()) -> KeyResult {
        guard let key = saved.keys.first(where: { $0.secret.caseInsensitiveCompare(secret) == .orderedSame }) else {
            return .wrongKey
        }
        if let h = key.fromHour, Calendar.current.component(.hour, from: now) < h {
            return .notYet("\(key.name) only works after \(MuKey.hourText(h)).")
        }
        guard saved.dumbMode else { return .unlocked }
        if saved.delayMinutes > 0 {
            let at = now.addingTimeInterval(TimeInterval(saved.delayMinutes * 60))
            if let current = saved.unlockAt, current <= at { return .waiting(until: current) }
            saved.unlockAt = at
            return .waiting(until: at)
        }
        unlockNow()
        return .unlocked
    }

    // MARK: Links

    func handle(_ url: URL) {
        guard url.scheme == "mu" else { return }
        let parts = url.pathComponents.filter { $0 != "/" }
        switch url.host {
        case "tool":
            if let raw = parts.first, let tool = Tool(rawValue: raw) { open(tool) }
        case "key":
            guard let secret = parts.first else { path = [.key]; return }
            switch useKey(secret: secret) {
            case .unlocked: keyMessage = "Unlocked. Your full phone is back."
            case .waiting(let at): keyMessage = "Key accepted. Unlocking at \(at.formatted(date: .omitted, time: .shortened))."
            case .wrongKey: keyMessage = "That code isn't one of your keys."
            case .notYet(let text): keyMessage = text
            }
            path = [.key]
        case "lock":
            if !saved.keys.isEmpty { lock() }
        default:
            break
        }
    }

    /// Tools that live in other apps open straight away; the rest open inside Mu.
    func open(_ tool: Tool) {
        switch tool {
        case .messages: openExternal("sms:")
        case .music:
            if saved.musicApp == "apple" { openExternal("music://") } else { openExternal("spotify:", fallback: "music://") }
        case .directions: openExternal("maps://")
        case .phone, .notes, .camera, .alarm: path = [.tool(tool)]
        }
    }

    func openExternal(_ string: String, fallback: String? = nil) {
        guard let url = URL(string: string) else { return }
        UIApplication.shared.open(url) { [weak self] ok in
            if !ok, let fallback { self?.openExternal(fallback) }
        }
    }

    /// The soonest upcoming alarm, for the home screen.
    func nextAlarm(after now: Date) -> Date? {
        saved.alarms.compactMap { $0.next(after: now) }.min()
    }
}
