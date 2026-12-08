import SwiftUI

/// Plain text notes. Nothing else.
struct NotesView: View {
    @EnvironmentObject var store: MuStore
    @State private var editing: Note?

    var body: some View {
        Screen(title: "Notes", trailing: "\(store.saved.notes.count)") {
            ScrollView {
                VStack(spacing: 0) {
                    Button {
                        let note = Note(text: "")
                        store.saved.notes.insert(note, at: 0)
                        editing = note
                    } label: {
                        Caps("+ New note", color: Ink.ink)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, 16)
                    }
                    ForEach(store.saved.notes) { note in
                        VStack(alignment: .leading, spacing: 4) {
                            Rule()
                            Button { editing = note } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(note.title).font(Face.bold(22)).lineLimit(1)
                                    Caps(note.edited.formatted(date: .abbreviated, time: .shortened), size: 12)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 12)
                            }
                            .contextMenu {
                                Button(role: .destructive) {
                                    store.saved.notes.removeAll { $0.id == note.id }
                                } label: { Label("Delete", systemImage: "trash") }
                            }
                        }
                    }
                }
            }
        }
        .buttonStyle(.plain)
        .foregroundStyle(Ink.ink)
        .sheet(item: $editing) { note in
            NoteEditor(note: note) { updated in
                if let i = store.saved.notes.firstIndex(where: { $0.id == updated.id }) {
                    if updated.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        store.saved.notes.remove(at: i)
                    } else {
                        store.saved.notes[i] = updated
                    }
                }
            }
        }
    }
}

struct NoteEditor: View {
    @State var note: Note
    let onDone: (Note) -> Void
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Spacer()
                Button {
                    note.edited = Date()
                    onDone(note)
                    dismiss()
                } label: { Caps("Done", color: Ink.ink).padding(.vertical, 12) }
            }
            TextEditor(text: $note.text)
                .font(Face.text(19))
                .scrollContentBackground(.hidden)
                .focused($focused)
        }
        .foregroundStyle(Ink.ink)
        .padding(24)
        .background(Ink.paper.ignoresSafeArea())
        .onAppear { focused = true }
        .interactiveDismissDisabled()
    }
}
