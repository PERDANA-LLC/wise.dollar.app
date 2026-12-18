import SwiftUI

// Thomas's 85 money notes (video summaries, also public as the money.N sites),
// bundled in Content/MoneyNotes by build-app.sh. Shown as written; not financial advice.

struct NoteLesson: Codable, Hashable { let id: Int; let title: String }

struct MoneyNote: Codable, Identifiable, Hashable {
    let n: Int
    let title: String
    let tags: [String]
    let source: String
    let site: String
    let words: Int
    let lessons: [NoteLesson]
    var id: Int { n }
    var minutes: Int { max(1, Int((Double(words) / 200).rounded())) }
}

struct MoneyNoteIndex: Codable { let notes: [MoneyNote] }

struct NotesListView: View {
    @EnvironmentObject var store: Store
    @Binding var page: Page?
    @State private var search = ""
    @State private var lesson = 0

    var shown: [MoneyNote] {
        let q = search.trimmingCharacters(in: .whitespaces).lowercased()
        return store.notes.filter { x in
            (q.isEmpty || String(x.n) == q || x.title.lowercased().contains(q) || x.tags.joined(separator: " ").lowercased().contains(q))
                && (lesson == 0 || x.lessons.contains { $0.id == lesson })
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                PageHeader(title: "Money notes", subtitle: "Thomas's \(store.notes.count) summary notes of money videos (Robert Kiyosaki, Tom Wheelwright, infinite banking, dividends, real estate and more). Lessons 9 to 17 are built from them. Summary notes, not financial advice.")
                HStack {
                    TextField("Search the notes (Kiyosaki, dividends, debt, real estate…)", text: $search).textFieldStyle(.roundedBorder)
                    Picker("", selection: $lesson) {
                        Text("Used in any lesson").tag(0)
                        ForEach(Array(Set(store.notes.flatMap { $0.lessons.map(\.id) })).sorted(), id: \.self) { Text("Used in Lesson \($0)").tag($0) }
                    }.labelsHidden().frame(width: 200)
                }
                Text("\(shown.count) of \(store.notes.count) notes").foregroundStyle(.secondary)
                if store.notes.isEmpty { Text("The money notes were not found in the app. Rebuild it with build-app.sh.").foregroundStyle(.red) }
                ForEach(shown) { x in
                    Card {
                        HStack(alignment: .top, spacing: 12) {
                            Text("\(x.n)").font(.headline).frame(width: 34, height: 34).background(Circle().fill(Color.accentColor.opacity(0.15)))
                            VStack(alignment: .leading, spacing: 3) {
                                Text(x.title).font(.headline).fixedSize(horizontal: false, vertical: true)
                                Text("about \(x.minutes) min · used in " + (x.lessons.isEmpty ? "no lesson yet" : x.lessons.map { "Lesson \($0.id)" }.joined(separator: ", ")))
                                    .font(.callout).foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { page = .note(x.n) }
                }
            }
            .padding(28).frame(maxWidth: 900, alignment: .leading)
        }
        .navigationTitle("Money notes")
    }
}

struct NoteView: View {
    @EnvironmentObject var store: Store
    let note: MoneyNote
    @Binding var page: Page?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Button { page = .notes } label: { Label("Money notes", systemImage: "chevron.left") }.buttonStyle(.link)
                Text("Note \(note.n)").font(.caption.bold()).foregroundStyle(.secondary)
                Text(note.title).font(.largeTitle.bold()).fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 14) {
                    if let u = URL(string: note.source), !note.source.isEmpty { Link("Watch the video", destination: u) }
                    if let u = URL(string: note.site) { Link("Public page money.\(note.n)", destination: u) }
                    ForEach(note.lessons, id: \.id) { l in Button("Used in Lesson \(l.id)") { page = .lesson(l.id) }.buttonStyle(.link) }
                }
                Text("Summary notes of a video, kept as written. Not financial, tax or legal advice. The lessons that use this note add a Wise Dollar check of the risks and numbers.")
                    .font(.callout).padding(10).frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.orange.opacity(0.12)))
                MarkdownView(text: store.noteText(note.n))
            }
            .padding(28).frame(maxWidth: 860, alignment: .leading)
        }
        .navigationTitle("Money note \(note.n)")
        .toolbar {
            ToolbarItemGroup {
                Button { step(-1) } label: { Image(systemName: "chevron.left") }.disabled(neighbor(-1) == nil).help("Previous note")
                Button { step(1) } label: { Image(systemName: "chevron.right") }.disabled(neighbor(1) == nil).help("Next note")
            }
        }
    }

    func neighbor(_ d: Int) -> MoneyNote? {
        guard let i = store.notes.firstIndex(of: note) else { return nil }
        return store.notes.indices.contains(i + d) ? store.notes[i + d] : nil
    }
    func step(_ d: Int) { if let x = neighbor(d) { page = .note(x.n) } }
}
