import SwiftUI

struct QuizItem: Identifiable { let id: Int; let question: String; let answer: String }
struct LessonSection: Identifiable { let id: Int; let title: String; let body: String }

struct Lesson: Identifiable, Hashable {
    let id: Int
    let fileName: String
    let title: String
    let intro: String
    let level: String
    let time: String?
    let sections: [LessonSection]
    let quiz: [QuizItem]
    static func == (l: Lesson, r: Lesson) -> Bool { l.id == r.id }
    func hash(into h: inout Hasher) { h.combine(id) }
}

/// Reads the Wise Dollar Learn lessons in ../Lessons (same layout as the Wise AI lessons).
enum LessonParser {
    static func parse(fileName: String, text: String) -> Lesson? {
        let number = Int(fileName.split(separator: "-").dropFirst().first ?? "") ?? 0
        let lines = text.components(separatedBy: "\n")
        guard let titleLine = lines.first(where: { $0.hasPrefix("# ") }) else { return nil }
        var title = String(titleLine.dropFirst(2))
        if let r = title.range(of: #"^Wise Dollar Lesson \d+:\s*"#, options: .regularExpression) { title.removeSubrange(r) }

        var intro: [String] = []
        var sections: [(String, [String])] = []
        for line in lines where line != titleLine {
            if line.hasPrefix("## ") { sections.append((String(line.dropFirst(3)), [])) }
            else if sections.isEmpty { intro.append(line) }
            else { sections[sections.count - 1].1.append(line) }
        }
        let meta = intro.first(where: { $0.contains("Level:") }) ?? ""
        var level = "", time: String? = nil
        if let m = meta.firstMatch(of: /Level: ([^.]+)\./) { level = String(m.1).capitalized }
        if let m = meta.firstMatch(of: /Time: ([^.]+)\./) { time = String(m.1) }

        var quiz: [QuizItem] = []
        var read: [LessonSection] = []
        for (i, s) in sections.enumerated() {
            if s.0.lowercased().hasPrefix("quiz") { quiz = parseQuiz(s.1) }
            else { read.append(LessonSection(id: i, title: s.0, body: s.1.joined(separator: "\n"))) }
        }
        return Lesson(id: number, fileName: fileName, title: title, intro: intro.joined(separator: "\n"),
                      level: level, time: time, sections: read, quiz: quiz)
    }

    static func parseQuiz(_ lines: [String]) -> [QuizItem] {
        var questions: [String] = []
        var answerLine = ""
        for line in lines {
            let t = line.trimmingCharacters(in: .whitespaces)
            if t.hasPrefix("Answer key:") { answerLine = String(t.dropFirst("Answer key:".count)) }
            else if let m = t.firstMatch(of: /^\d+\.\s+(.*)$/) { questions.append(String(m.1)) }
        }
        var answers: [String] = []
        var rest = Substring(answerLine)
        for n in 1...max(questions.count, 1) {
            guard let start = rest.range(of: "\(n). ") else { break }
            rest = rest[start.upperBound...]
            if n < questions.count, let stop = rest.range(of: " \(n + 1). ") {
                answers.append(String(rest[..<stop.lowerBound]).trimmingCharacters(in: .whitespaces))
                rest = rest[stop.lowerBound...]
            } else {
                answers.append(String(rest).trimmingCharacters(in: .whitespaces)); break
            }
        }
        return questions.enumerated().map { i, q in
            QuizItem(id: i, question: q, answer: i < answers.count ? answers[i] : "See the lesson.")
        }
    }
}

struct LessonsHome: View {
    @EnvironmentObject var store: Store
    @Binding var page: Page?
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                PageHeader(title: "Wise Dollar Learn", subtitle: "Lessons 1 to 8 come from the Personal Finance webinar; lessons 9 to 17 from Thomas's money notes (Kiyosaki, Wheelwright, Buffett and more), each with a Wise Dollar check. Each has a short read, a \"Try it in Wise Dollar\" box and a 5-question quiz.")
                Text("\(store.completed.count) of \(store.lessons.count) lessons finished").foregroundStyle(.secondary)
                ForEach(store.lessons) { l in
                    Button { page = .lesson(l.id) } label: {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: store.completed.contains(l.id) ? "checkmark.circle.fill" : "\(l.id).circle")
                                .font(.title2).foregroundStyle(store.completed.contains(l.id) ? .green : .accentColor)
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Lesson \(l.id): \(l.title)").font(.headline).multilineTextAlignment(.leading)
                                HStack { Chip(text: l.level, color: .indigo); if let t = l.time { Chip(text: t, color: .gray) } }
                            }
                            Spacer()
                            if let s = store.bestScores[l.id] { Text("Quiz \(s)/\(l.quiz.count)").font(.caption).foregroundStyle(.secondary) }
                            Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                        }
                        .padding(12).contentShape(Rectangle())
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color(nsColor: .controlBackgroundColor)))
                    }.buttonStyle(.plain)
                }
                if store.lessons.isEmpty { Text("Could not find the Lessons folder.").foregroundStyle(.red) }
                Text("Education only, not financial, tax or legal advice.").font(.caption).foregroundStyle(.secondary)
            }
            .padding(28).frame(maxWidth: 860, alignment: .leading)
        }
    }
}

struct LessonView: View {
    @EnvironmentObject var store: Store
    let lesson: Lesson
    @Binding var page: Page?
    @State private var tab = 0
    @State private var sectionID: Int?

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Lesson \(lesson.id)").font(.caption.bold()).foregroundStyle(.secondary)
                Text(lesson.title).font(.title.bold())
                HStack {
                    Chip(text: lesson.level, color: .indigo)
                    if let t = lesson.time { Chip(text: t, color: .gray) }
                    Spacer()
                    Picker("", selection: $tab) {
                        Text("Read").tag(0); Text("Quiz (\(lesson.quiz.count))").tag(1)
                    }.pickerStyle(.segmented).frame(width: 200)
                }
            }
            .padding(.horizontal, 28).padding(.vertical, 16)
            Divider()
            if tab == 0 { reader } else { QuizView(lesson: lesson) }
        }
        .navigationTitle("Lesson \(lesson.id)")
        .toolbar {
            ToolbarItemGroup {
                Button { go(-1) } label: { Image(systemName: "chevron.left") }.disabled(neighbor(-1) == nil).help("Previous lesson")
                Button { go(1) } label: { Image(systemName: "chevron.right") }.disabled(neighbor(1) == nil).help("Next lesson")
            }
        }
    }

    var reader: some View {
        HStack(spacing: 0) {
            List(lesson.sections, selection: $sectionID) { s in Text(s.title).font(.callout).lineLimit(2).tag(s.id) }
                .listStyle(.sidebar).frame(width: 220)
            Divider()
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        MarkdownView(text: lesson.intro).font(.callout).foregroundStyle(.secondary)
                        ForEach(lesson.sections) { s in
                            VStack(alignment: .leading, spacing: 10) {
                                Text(s.title).font(.title2.bold()).padding(.top, 10)
                                MarkdownView(text: s.body)
                            }.id(s.id)
                        }
                        let used = store.notes(forLesson: lesson.id)
                        if !used.isEmpty {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("The money notes behind this lesson").font(.title2.bold()).padding(.top, 10)
                                Text("This lesson is built from these \(used.count) video summaries. Read them as written; the lesson above adds the Wise Dollar check.")
                                    .foregroundStyle(.secondary)
                                ForEach(used) { x in
                                    Button("\(x.n). \(x.title)") { page = .note(x.n) }.buttonStyle(.link).multilineTextAlignment(.leading)
                                }
                            }
                        }
                        Divider()
                        HStack {
                            Text("Done reading? Check what you learned.").foregroundStyle(.secondary)
                            Button("Take the quiz") { tab = 1 }.buttonStyle(.borderedProminent)
                        }
                    }
                    .padding(28).frame(maxWidth: 820, alignment: .leading)
                }
                .onChange(of: sectionID) { _, id in if let id { withAnimation { proxy.scrollTo(id, anchor: .top) } } }
            }
        }
    }

    func neighbor(_ d: Int) -> Lesson? {
        guard let i = store.lessons.firstIndex(of: lesson) else { return nil }
        return store.lessons.indices.contains(i + d) ? store.lessons[i + d] : nil
    }
    func go(_ d: Int) { if let n = neighbor(d) { page = .lesson(n.id) } }
}

struct QuizView: View {
    @EnvironmentObject var store: Store
    let lesson: Lesson
    @State private var typed: [Int: String] = [:]
    @State private var revealed: Set<Int> = []
    @State private var marks: [Int: Bool] = [:]
    var score: Int { marks.values.filter { $0 }.count }
    var allMarked: Bool { marks.count == lesson.quiz.count && !lesson.quiz.isEmpty }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Write your answer, then show the answer and mark yourself honestly.").foregroundStyle(.secondary)
                ForEach(lesson.quiz) { q in
                    Card {
                        HStack(alignment: .firstTextBaseline) {
                            Text("\(q.id + 1).").font(.headline).foregroundStyle(Color.accentColor)
                            Inline(q.question).font(.headline).fixedSize(horizontal: false, vertical: true)
                        }
                        TextField("Your answer", text: Binding(get: { typed[q.id] ?? "" }, set: { typed[q.id] = $0 }), axis: .vertical)
                            .textFieldStyle(.roundedBorder).lineLimit(1...4)
                        if revealed.contains(q.id) {
                            VStack(alignment: .leading, spacing: 8) {
                                Label { Inline(q.answer).fixedSize(horizontal: false, vertical: true) } icon: {
                                    Image(systemName: "lightbulb.fill").foregroundStyle(.yellow) }
                                HStack {
                                    mark(q.id, true, "I got it", "checkmark.circle.fill", .green)
                                    mark(q.id, false, "Not yet", "arrow.counterclockwise.circle.fill", .orange)
                                }
                            }
                            .padding(10).background(RoundedRectangle(cornerRadius: 8).fill(Color.yellow.opacity(0.08)))
                        } else {
                            Button("Show answer") { withAnimation { _ = revealed.insert(q.id) } }
                        }
                    }
                }
                if allMarked {
                    Card {
                        HStack {
                            Image(systemName: score == lesson.quiz.count ? "star.circle.fill" : "checkmark.seal.fill")
                                .font(.largeTitle).foregroundStyle(score == lesson.quiz.count ? .yellow : .green)
                            VStack(alignment: .leading) {
                                Text("You got \(score) of \(lesson.quiz.count).").font(.title2.bold())
                                Text(score == lesson.quiz.count ? "Well done. Lesson finished." : "Lesson finished. Read the parts you missed again, then try once more.")
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("Try again") { typed = [:]; revealed = []; marks = [:] }
                        }
                    }
                }
            }
            .padding(28).frame(maxWidth: 820, alignment: .leading)
        }
    }

    func mark(_ id: Int, _ right: Bool, _ title: String, _ symbol: String, _ color: Color) -> some View {
        Button {
            marks[id] = right
            if allMarked { store.markComplete(lesson, score: score) }
        } label: { Label(title, systemImage: symbol) }
            .buttonStyle(.bordered).tint(marks[id] == right ? color : .secondary)
    }
}
