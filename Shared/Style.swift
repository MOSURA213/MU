import SwiftUI

/// Mu's inks: off-white paper and a soft grey ink, like an e-ink screen.
enum Ink {
    static let paper = Color(red: 0xF2/255, green: 0xEF/255, blue: 0xE8/255)
    static let ink = Color(red: 0x3A/255, green: 0x38/255, blue: 0x35/255)
    static let mute = Color(red: 0x5E/255, green: 0x5A/255, blue: 0x52/255)
    static let pale = Color(red: 0xBD/255, green: 0xB8/255, blue: 0xAD/255)
    static let tint = Color(red: 0xE6/255, green: 0xE3/255, blue: 0xDA/255)
    static let dot = Color(red: 0xC2/255, green: 0x3B/255, blue: 0x22/255)
}

/// Type. If a font file is missing, iOS substitutes its own, so the app still runs.
enum Face {
    /// Magmatic Black: headlines and the tools list.
    static func head(_ size: CGFloat) -> Font { .custom("Magmatic-Black-Trial", size: size) }
    /// Magmatic Bold: names and list rows.
    static func bold(_ size: CGFloat) -> Font { .custom("Magmatic-Bold-Trial", size: size) }
    /// Magmatic Medium: anything you read.
    static func text(_ size: CGFloat) -> Font { .custom("Magmatic-Medium-Trial", size: size) }
    /// TayKari: the clock and numbers (the Magmatic trial has no colon).
    static func digits(_ size: CGFloat) -> Font { .custom("TayKariRegular", size: size) }
    /// TAYBirdie: small uppercase labels.
    static func label(_ size: CGFloat) -> Font { .custom("TAYBirdieRegular", size: size) }
}

/// A small tracked uppercase label.
struct Caps: View {
    let text: String
    var color: Color = Ink.mute
    var size: CGFloat = 13
    init(_ text: String, color: Color = Ink.mute, size: CGFloat = 13) {
        self.text = text; self.color = color; self.size = size
    }
    var body: some View {
        Text(text.uppercased())
            .font(Face.label(size))
            .tracking(1)
            .foregroundStyle(color)
    }
}

/// A 1.5 pt ink rule.
struct Rule: View {
    var color: Color = Ink.ink
    var body: some View { Rectangle().fill(color).frame(height: 1.5) }
}

/// The tools on the home screen, shared by the app and the widget.
enum Tool: String, CaseIterable, Identifiable {
    case phone, messages, alarm, notes, music, directions, camera
    var id: String { rawValue }
    var title: String {
        switch self {
        case .phone: return "Phone"
        case .messages: return "Messages"
        case .alarm: return "Alarm"
        case .notes: return "Notes"
        case .music: return "Music"
        case .directions: return "Directions"
        case .camera: return "Camera"
        }
    }
    var url: URL { URL(string: "mu://tool/\(rawValue)")! }
}
