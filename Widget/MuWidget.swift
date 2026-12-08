import WidgetKit
import SwiftUI

struct MinuteEntry: TimelineEntry {
    let date: Date
}

struct MinuteProvider: TimelineProvider {
    func placeholder(in context: Context) -> MinuteEntry { MinuteEntry(date: Date()) }

    func getSnapshot(in context: Context, completion: @escaping (MinuteEntry) -> Void) {
        completion(MinuteEntry(date: Date()))
    }

    /// One entry per minute for the next hour, so the clock stays right.
    func getTimeline(in context: Context, completion: @escaping (Timeline<MinuteEntry>) -> Void) {
        let now = Date()
        let start = Calendar.current.dateInterval(of: .minute, for: now)?.start ?? now
        let entries = (0..<60).map { MinuteEntry(date: start.addingTimeInterval(Double($0) * 60)) }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

/// The home screen: clock, date and the tools list, as text.
struct MuHomeWidgetView: View {
    let entry: MinuteEntry
    @Environment(\.widgetFamily) private var family

    private var tools: [Tool] {
        family == .systemLarge ? Tool.allCases : [.phone, .messages, .notes, .music]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(entry.date.formatted(.dateTime.hour(.defaultDigits(amPM: .omitted)).minute()))
                    .font(Face.digits(family == .systemLarge ? 64 : 40))
                Spacer()
                Caps(entry.date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()), size: 11)
            }
            Spacer(minLength: 8)
            if family == .systemLarge {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(tools) { tool in
                        Link(destination: tool.url) {
                            Text(tool.title).font(Face.head(26)).tracking(-0.5)
                        }
                    }
                }
            } else {
                HStack(spacing: 14) {
                    ForEach(tools) { tool in
                        Link(destination: tool.url) {
                            Text(tool.title).font(Face.head(17)).lineLimit(1).minimumScaleFactor(0.7)
                        }
                    }
                }
            }
            Spacer(minLength: 8)
            Rule()
            HStack {
                Caps("無 Mu", size: 11)
                Spacer()
                Link(destination: URL(string: "mu://key")!) { Caps("Unlock…", size: 11) }
            }
            .padding(.top, 8)
        }
        .foregroundStyle(Ink.ink)
        .containerBackground(Ink.paper, for: .widget)
    }
}

struct MuHomeWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "MuHome", provider: MinuteProvider()) { entry in
            MuHomeWidgetView(entry: entry)
        }
        .configurationDisplayName("Mu")
        .description("Your tools as plain text. Use the large size as your whole home screen.")
        .supportedFamilies([.systemLarge, .systemMedium])
    }
}

@main
struct MuWidgets: WidgetBundle {
    var body: some Widget {
        MuHomeWidget()
    }
}
