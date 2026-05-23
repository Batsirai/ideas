import SwiftUI

struct VersesView: View {
    @EnvironmentObject var store: VerseStore
    @State private var editing: Verse?
    @State private var adding = false

    var body: some View {
        NavigationStack {
            List {
                ForEach(store.verses) { verse in
                    Button {
                        if verse.source == .user { editing = verse }
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(verse.reference).font(.headline)
                            Text(verse.text).font(.subheadline).foregroundStyle(.secondary)
                                .lineLimit(3)
                            if verse.source == .bundled {
                                Text("BUILT-IN").font(.caption2).foregroundStyle(.tertiary)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .swipeActions {
                        Button(role: .destructive) {
                            store.delete(verse)
                        } label: { Label("Delete", systemImage: "trash") }
                    }
                }
            }
            .navigationTitle("Verses")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { adding = true } label: { Image(systemName: "plus") }
                }
            }
            .sheet(isPresented: $adding) {
                VerseEditorView(verse: nil)
            }
            .sheet(item: $editing) { v in
                VerseEditorView(verse: v)
            }
        }
    }
}

struct VerseEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var store: VerseStore
    @State private var reference: String
    @State private var text: String
    private let editingVerse: Verse?

    init(verse: Verse?) {
        editingVerse = verse
        _reference = State(initialValue: verse?.reference ?? "")
        _text = State(initialValue: verse?.text ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Reference (e.g. Psalm 1:1)", text: $reference)
                ZStack(alignment: .topLeading) {
                    if text.isEmpty {
                        Text("Verse text").foregroundStyle(.secondary).padding(.top, 8).padding(.leading, 4)
                    }
                    TextEditor(text: $text).frame(minHeight: 160)
                }
            }
            .navigationTitle(editingVerse == nil ? "New verse" : "Edit verse")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(reference.isEmpty || text.isEmpty)
                }
            }
        }
    }

    private func save() {
        if let v = editingVerse {
            var copy = v
            copy.reference = reference
            copy.text = text
            store.update(copy)
        } else {
            store.add(reference: reference, text: text)
        }
        dismiss()
    }
}
