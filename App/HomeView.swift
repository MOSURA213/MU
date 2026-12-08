import SwiftUI

/// The tools list: what you see every time you open the phone.
struct HomeView: View {
    @EnvironmentObject var store: MuStore

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            VStack(alignment: .leading, spacing: 0) {
                clock(context.date)
                Spacer(minLength: 24)
                tools
                Spacer(minLength: 24)
                footer(context.date)
            }
            .padding(.horizontal, 32)
            .padding(.top, 24)
            .padding(.bottom, 20)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Ink.paper.ignoresSafeArea())
            .foregroundStyle(Ink.ink)
            .onChange(of: context.date) { _, now in store.checkWait(now: now) }
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    private func clock(_ now: Date) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(now.formatted(.dateTime.hour(.defaultDigits(amPM: .omitted)).minute()))
                .font(Face.digits(96))
                .tracking(-2)
            Caps(dateLine(now), size: 14)
        }
    }

    private func dateLine(_ now: Date) -> String {
        var line = now.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
        if let next = store.nextAlarm(after: now) {
            line += " · Next alarm " + next.formatted(date: .omitted, time: .shortened)
        }
        return line
    }

    private var tools: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(Tool.allCases) { tool in
                Button { store.open(tool) } label: {
                    Text(tool.title)
                        .font(Face.head(36))
                        .tracking(-0.5)
                        .padding(.vertical, 4)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                }
            }
            if store.isOn {
                Button { store.path = [.key] } label: {
                    Text("Unlock…").font(Face.head(36)).foregroundStyle(Ink.mute).padding(.vertical, 4)
                }
            } else {
                Button {
                    if store.saved.keys.isEmpty { store.path = [.setup] } else { store.lock() }
                } label: {
                    Text("Go dumb").font(Face.head(36)).foregroundStyle(Ink.mute).padding(.vertical, 4)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func footer(_ now: Date) -> some View {
        VStack(spacing: 12) {
            Rule()
            HStack {
                HStack(spacing: 8) {
                    Circle().fill(store.isOn ? Ink.dot : Ink.pale).frame(width: 8, height: 8)
                    Caps(status(now))
                }
                Spacer()
                if store.isOn {
                    Caps("無 Mu")
                } else {
                    Button { store.path = [.setup] } label: { Caps("Setup", color: Ink.ink).padding(.vertical, 8) }
                }
            }
        }
    }

    private func status(_ now: Date) -> String {
        guard store.isOn else { return "Smart mode" }
        if let at = store.saved.unlockAt {
            return "Unlocking in " + Countdown.text(from: now, to: at)
        }
        return "Dumb mode on"
    }
}

enum Countdown {
    static func text(from now: Date, to end: Date) -> String {
        let s = max(0, Int(end.timeIntervalSince(now).rounded(.up)))
        return String(format: "%d:%02d", s / 60, s % 60)
    }
}
