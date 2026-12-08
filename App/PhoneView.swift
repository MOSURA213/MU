import SwiftUI
import ContactsUI
import MessageUI

/// Favorite people with call and text buttons, plus a dial pad.
struct PhoneView: View {
    @EnvironmentObject var store: MuStore
    @State private var picking = false
    @State private var dialing = false
    @State private var texting: Favorite?

    var body: some View {
        Screen(title: "Phone", trailing: "Favorites") {
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(store.saved.favorites) { person in
                        row(person)
                    }
                    if store.saved.favorites.isEmpty {
                        Text("Add the few people you actually call.")
                            .font(Face.text(17))
                            .foregroundStyle(Ink.mute)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, 16)
                    }
                    Rule()
                    Button { picking = true } label: {
                        Caps("+ Add a person", color: Ink.ink)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, 16)
                    }
                }
            }
            Button { dialing = true } label: {
                Caps("Dial a number", color: Ink.ink, size: 14)
                    .frame(maxWidth: .infinity)
                    .padding(16)
                    .overlay(Rectangle().stroke(Ink.ink, lineWidth: 1.5))
            }
            .padding(.bottom, 12)
        }
        .buttonStyle(.plain)
        .background(
            ContactPicker(isPresented: $picking) { name, number in
                store.saved.favorites.append(Favorite(name: name, number: number))
            }
            .frame(width: 0, height: 0)
        )
        .sheet(isPresented: $dialing) { DialPad() }
        .sheet(item: $texting) { person in
            MessageComposer(recipient: digits(person.number)) { texting = nil }
                .ignoresSafeArea()
        }
    }

    private func row(_ person: Favorite) -> some View {
        VStack(spacing: 0) {
            Rule()
            HStack {
                Text(person.name).font(Face.bold(28)).tracking(-0.5).lineLimit(1)
                Spacer()
                RoundIcon(system: "phone", label: "Call \(person.name)") { call(person.number) }
                RoundIcon(system: "message", label: "Text \(person.name)") { text(person) }
            }
            .padding(.vertical, 14)
            .contextMenu {
                Button(role: .destructive) {
                    store.saved.favorites.removeAll { $0.id == person.id }
                } label: { Label("Remove", systemImage: "trash") }
            }
        }
    }

    private func call(_ number: String) { store.openExternal("tel:" + digits(number)) }
    private func text(_ person: Favorite) {
        if MFMessageComposeViewController.canSendText() { texting = person } else { store.openExternal("sms:" + digits(person.number)) }
    }
    private func digits(_ number: String) -> String { number.filter { "+0123456789".contains($0) } }
}

/// A 44 pt outlined circle button with a line icon.
struct RoundIcon: View {
    let system: String
    let label: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: system)
                .font(.system(size: 17, weight: .regular))
                .foregroundStyle(Ink.ink)
                .frame(width: 44, height: 44)
                .overlay(Circle().stroke(Ink.ink, lineWidth: 1.5))
        }
        .accessibilityLabel(label)
    }
}

struct DialPad: View {
    @EnvironmentObject var store: MuStore
    @Environment(\.dismiss) private var dismiss
    @State private var number = ""
    private let keys = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "*", "0", "#"]

    var body: some View {
        VStack(spacing: 24) {
            HStack {
                Button { dismiss() } label: { Caps("Close").padding(.vertical, 12) }
                Spacer()
                if !number.isEmpty {
                    Button { number.removeLast() } label: { Caps("Delete").padding(.vertical, 12) }
                }
            }
            Text(number.isEmpty ? " " : number)
                .font(Face.digits(48))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .frame(maxWidth: .infinity)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
                ForEach(keys, id: \.self) { k in
                    Button { number.append(k) } label: {
                        Text(k).font(Face.digits(34))
                            .frame(maxWidth: .infinity, minHeight: 64)
                            .overlay(Rectangle().stroke(Ink.ink, lineWidth: 1.5))
                    }
                }
            }
            Button {
                guard !number.isEmpty else { return }
                store.openExternal("tel:" + number.filter { "+0123456789*#".contains($0) })
            } label: {
                Text("Call").font(Face.head(24))
                    .foregroundStyle(Ink.paper)
                    .frame(maxWidth: .infinity, minHeight: 60)
                    .background(Ink.ink)
            }
            Spacer()
        }
        .buttonStyle(.plain)
        .foregroundStyle(Ink.ink)
        .padding(28)
        .background(Ink.paper.ignoresSafeArea())
    }
}

/// Apple's contact picker, limited to phone numbers. Needs no Contacts permission.
/// It has to be presented modally, so an invisible host view presents it.
struct ContactPicker: UIViewControllerRepresentable {
    @Binding var isPresented: Bool
    let onPick: (String, String) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIViewController(context: Context) -> UIViewController { UIViewController() }

    func updateUIViewController(_ host: UIViewController, context: Context) {
        context.coordinator.parent = self
        guard isPresented, !context.coordinator.presenting, host.presentedViewController == nil else { return }
        context.coordinator.presenting = true
        let picker = CNContactPickerViewController()
        picker.delegate = context.coordinator
        picker.displayedPropertyKeys = [CNContactPhoneNumbersKey]
        picker.predicateForEnablingContact = NSPredicate(format: "phoneNumbers.@count > 0")
        picker.predicateForSelectionOfContact = NSPredicate(value: false)
        DispatchQueue.main.async { host.present(picker, animated: true) }
    }

    final class Coordinator: NSObject, CNContactPickerDelegate {
        var parent: ContactPicker
        var presenting = false
        init(_ parent: ContactPicker) { self.parent = parent }

        func contactPicker(_ picker: CNContactPickerViewController, didSelect contactProperty: CNContactProperty) {
            if let phone = contactProperty.value as? CNPhoneNumber {
                let name = CNContactFormatter.string(from: contactProperty.contact, style: .fullName) ?? phone.stringValue
                parent.onPick(name, phone.stringValue)
            }
            presenting = false
            parent.isPresented = false
        }

        func contactPickerDidCancel(_ picker: CNContactPickerViewController) {
            presenting = false
            parent.isPresented = false
        }
    }
}

/// Apple's message sheet, inside Mu: write and send an iMessage or text without leaving.
struct MessageComposer: UIViewControllerRepresentable {
    let recipient: String
    let onDone: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onDone: onDone) }

    func makeUIViewController(context: Context) -> MFMessageComposeViewController {
        let c = MFMessageComposeViewController()
        c.recipients = [recipient]
        c.messageComposeDelegate = context.coordinator
        return c
    }

    func updateUIViewController(_ controller: MFMessageComposeViewController, context: Context) {}

    final class Coordinator: NSObject, MFMessageComposeViewControllerDelegate {
        let onDone: () -> Void
        init(onDone: @escaping () -> Void) { self.onDone = onDone }
        func messageComposeViewController(_ controller: MFMessageComposeViewController, didFinishWith result: MessageComposeResult) {
            onDone()
        }
    }
}
