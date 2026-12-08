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

/// Top of the home screen: a huge clock and the date.
struct MuClockView: View {
    let entry: MinuteEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Spacer(minLength: 0)
            Text(entry.date.formatted(.dateTime.hour(.defaultDigits(amPM: .omitted)).minute()))
                .font(Face.digits(family == .systemSmall ? 56 : 104))
                .tracking(-2)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            HStack {
                Caps(entry.date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()), size: 13)
                Spacer()
                if family != .systemSmall { Caps("無 Mu", size: 13) }
            }
        }
        .foregroundStyle(Ink.ink)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        .padding(.horizontal, 20).padding(.vertical, 16)
        .containerBackground(Ink.paper, for: .widget)
        .widgetURL(URL(string: "mu://key"))
    }
}

/// The rest of the home screen: the tools as big words.
struct MuToolsView: View {
    let entry: MinuteEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        if family == .systemLarge {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline) {
                    Text(entry.date.formatted(.dateTime.hour(.defaultDigits(amPM: .omitted)).minute()))
                        .font(Face.digits(58)).tracking(-1.5).lineLimit(1)
                    Spacer()
                    Caps(entry.date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()), size: 11)
                }
                Rule().padding(.bottom, 4)
                ForEach(Tool.allCases) { tool in
                    Link(destination: tool.url) {
                        Text(tool.title)
                            .font(Face.head(30))
                            .tracking(-0.5)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                    }
                }
                Link(destination: URL(string: "mu://key")!) {
                    Text("Unlock…")
                        .font(Face.head(30))
                        .foregroundStyle(Ink.mute)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                }
            }
            .foregroundStyle(Ink.ink)
            .padding(.horizontal, 20).padding(.vertical, 16)
        .containerBackground(Ink.paper, for: .widget)
        } else {
            let tools: [Tool] = [.phone, .messages, .notes, .music]
            VStack(alignment: .leading, spacing: 0) {
                ForEach(tools) { tool in
                    Link(destination: tool.url) {
                        Text(tool.title)
                            .font(Face.head(26))
                            .lineLimit(1)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                    }
                }
            }
            .foregroundStyle(Ink.ink)
            .padding(.horizontal, 20).padding(.vertical, 16)
        .containerBackground(Ink.paper, for: .widget)
        }
    }
}

struct MuClockWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "MuClock", provider: MinuteProvider()) { entry in
            MuClockView(entry: entry)
        }
        .contentMarginsDisabled()
        .configurationDisplayName("Mu Clock")
        .description("A big clock for the top of your home screen.")
        .supportedFamilies([.systemMedium, .systemSmall])
    }
}

/// One tall widget for iOS 27's Extra Large Portrait size: the whole home screen.
struct MuWholeView: View {
    let entry: MinuteEntry
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(entry.date.formatted(.dateTime.hour(.defaultDigits(amPM: .omitted)).minute()))
                .font(Face.digits(104)).tracking(-2).lineLimit(1).minimumScaleFactor(0.6)
            Caps(entry.date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()), size: 13)
            Spacer(minLength: 16)
            ForEach(Tool.allCases) { tool in
                Link(destination: tool.url) {
                    Text(tool.title).font(Face.head(40)).tracking(-0.5).lineLimit(1)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                }
            }
            Spacer(minLength: 12)
            Rule()
            HStack {
                Caps("無 Mu", size: 12)
                Spacer()
                Link(destination: URL(string: "mu://key")!) { Caps("Unlock…", size: 12) }
            }
            .padding(.top, 10)
        }
        .foregroundStyle(Ink.ink)
        .padding(.horizontal, 20).padding(.vertical, 16)
        .containerBackground(Ink.paper, for: .widget)
    }
}

struct MuToolsWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "MuHome", provider: MinuteProvider()) { entry in
            MuToolsEntryView(entry: entry)
        }
        .contentMarginsDisabled()
        .configurationDisplayName("Mu")
        .description("The clock and your tools, as words. Use the large size as your home screen.")
        .supportedFamilies(MuToolsWidget.families)
    }

    static var families: [WidgetFamily] {
        var f: [WidgetFamily] = [.systemLarge, .systemMedium]
        #if compiler(>=6.4)
        if #available(iOS 27.0, *) { f.append(.systemExtraLargePortrait) }
        #endif
        return f
    }
}

struct MuToolsEntryView: View {
    let entry: MinuteEntry
    @Environment(\.widgetFamily) private var family
    var body: some View {
        #if compiler(>=6.4)
        if #available(iOS 27.0, *), family == .systemExtraLargePortrait {
            MuWholeView(entry: entry)
        } else {
            MuToolsView(entry: entry)
        }
        #else
        MuToolsView(entry: entry)
        #endif
    }
}

@main
struct MuWidgets: WidgetBundle {
    var body: some Widget {
        MuClockWidget()
        MuToolsWidget()
    }
}
