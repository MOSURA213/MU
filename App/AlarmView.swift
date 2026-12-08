import SwiftUI
import AlarmKit

/// Real alarms through Apple's AlarmKit: they ring on the lock screen, even on silent.
struct AlarmView: View {
    @EnvironmentObject var store: MuStore
    @State private var adding = false
    @State private var problem: String?

    var body: some View {
        Screen(title: "Alarm", trailing: "\(store.saved.alarms.filter(\.enabled).count) on") {
            ScrollView {
                VStack(spacing: 0) {
                    ForEach($store.saved.alarms) { $alarm in
                        VStack(spacing: 0) {
                            Rule()
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(alarm.timeText).font(Face.digits(44))
                                        .foregroundStyle(alarm.enabled ? Ink.ink : Ink.pale)
                                    Caps(alarm.daysText, size: 12)
                                }
                                Spacer()
                                InkToggle(isOn: $alarm.enabled)
                            }
                            .padding(.vertical, 12)
                            .contextMenu {
                                Button(role: .destructive) {
                                    store.saved.alarms.removeAll { $0.id == alarm.id }
                                } label: { Label("Delete", systemImage: "trash") }
                            }
                        }
                    }
                    if store.saved.alarms.isEmpty {
                        Text("No alarms yet.")
                            .font(Face.text(17)).foregroundStyle(Ink.mute)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, 16)
                    }
                    Rule()
                    Button { adding = true } label: {
                        Caps("+ Add alarm", color: Ink.ink)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, 16)
                    }
                    if let problem {
                        Text(problem).font(Face.text(15)).foregroundStyle(Ink.dot)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
        }
        .buttonStyle(.plain)
        .foregroundStyle(Ink.ink)
        .sheet(isPresented: $adding) {
            AlarmEditor { alarm in store.saved.alarms.append(alarm) }
                .presentationDetents([.large])
        }
        .onChange(of: store.saved.alarms) { _, alarms in
            Task { problem = await AlarmScheduler.sync(alarms) }
        }
    }
}

/// A square ink switch to match the rest of Mu.
struct InkToggle: View {
    @Binding var isOn: Bool
    var body: some View {
        Button { isOn.toggle() } label: {
            HStack {
                if isOn { Spacer(minLength: 0) }
                Circle().fill(isOn ? Ink.paper : Ink.ink).frame(width: 22, height: 22)
                if !isOn { Spacer(minLength: 0) }
            }
            .padding(4)
            .frame(width: 58, height: 32)
            .background(isOn ? Ink.ink : Color.clear)
            .clipShape(Capsule())
            .overlay(Capsule().stroke(Ink.ink, lineWidth: 1.5))
            .frame(width: 58, height: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isOn ? "On" : "Off")
    }
}

struct AlarmEditor: View {
    let onSave: (MuAlarm) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var time = Calendar.current.date(bySettingHour: 6, minute: 30, second: 0, of: Date()) ?? Date()
    @State private var days: Set<Int> = []
    private let letters = ["S", "M", "T", "W", "T", "F", "S"]

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            HStack {
                Button { dismiss() } label: { Caps("Cancel").padding(.vertical, 12) }
                Spacer()
                Button {
                    let c = Calendar.current.dateComponents([.hour, .minute], from: time)
                    onSave(MuAlarm(hour: c.hour ?? 6, minute: c.minute ?? 30, days: days.sorted()))
                    dismiss()
                } label: { Caps("Save", color: Ink.ink).padding(.vertical, 12) }
            }
            Text("New alarm").font(Face.head(44)).tracking(-1.5)
            DatePicker("Time", selection: $time, displayedComponents: .hourAndMinute)
                .datePickerStyle(.wheel)
                .labelsHidden()
                .frame(maxWidth: .infinity)
            Caps("Repeat")
            HStack(spacing: 8) {
                ForEach(1...7, id: \.self) { d in
                    let on = days.contains(d)
                    Button {
                        if on { days.remove(d) } else { days.insert(d) }
                    } label: {
                        Text(letters[d - 1]).font(Face.bold(17))
                            .foregroundStyle(on ? Ink.paper : Ink.ink)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(on ? Ink.ink : Color.clear)
                            .overlay(Rectangle().stroke(Ink.ink, lineWidth: 1.5))
                    }
                }
            }
            .buttonStyle(.plain)
            Spacer()
        }
        .foregroundStyle(Ink.ink)
        .padding(28)
        .background(Ink.paper.ignoresSafeArea())
    }
}

@available(iOS 26.0, *)
struct MuAlarmMeta: AlarmMetadata {}

enum AlarmScheduler {
    /// Replaces the system's Mu alarms with the enabled ones. Returns a problem to show, if any.
    static func sync(_ alarms: [MuAlarm]) async -> String? {
        if #available(iOS 26.0, *) {
            return await syncAlarmKit(alarms)
        }
        return "Alarms need iOS 26 or later."
    }

    @available(iOS 26.0, *)
    private static func syncAlarmKit(_ alarms: [MuAlarm]) async -> String? {
        let manager = AlarmManager.shared
        do {
            if manager.authorizationState != .authorized {
                let state = try await manager.requestAuthorization()
                guard state == .authorized else { return "Allow alarms for Mu in Settings so they can ring." }
            }
            for existing in try manager.alarms {
                try? manager.cancel(id: existing.id)
            }
            for alarm in alarms where alarm.enabled {
                try await schedule(alarm)
            }
            return nil
        } catch {
            return "Couldn't set the alarm: \(error.localizedDescription)"
        }
    }

    @available(iOS 26.0, *)
    private static func schedule(_ alarm: MuAlarm) async throws {
        let stop = AlarmButton(text: "Stop", textColor: .white, systemImageName: "stop.fill")
        let alert = AlarmPresentation.Alert(title: "Mu", stopButton: stop)
        let attributes = AlarmAttributes<MuAlarmMeta>(presentation: AlarmPresentation(alert: alert), tintColor: Ink.dot)
        let weekdays: [Locale.Weekday] = [.sunday, .monday, .tuesday, .wednesday, .thursday, .friday, .saturday]
        let repeats: Alarm.Schedule.Relative.Recurrence = alarm.days.isEmpty
            ? .never
            : .weekly(alarm.days.sorted().map { weekdays[$0 - 1] })
        let schedule = Alarm.Schedule.relative(.init(
            time: .init(hour: alarm.hour, minute: alarm.minute),
            repeats: repeats
        ))
        let configuration = AlarmManager.AlarmConfiguration<MuAlarmMeta>(schedule: schedule, attributes: attributes)
        _ = try await manager_schedule(alarm.id, configuration)
    }

    @available(iOS 26.0, *)
    private static func manager_schedule(_ id: UUID, _ configuration: AlarmManager.AlarmConfiguration<MuAlarmMeta>) async throws -> Alarm {
        try await AlarmManager.shared.schedule(id: id, configuration: configuration)
    }
}
