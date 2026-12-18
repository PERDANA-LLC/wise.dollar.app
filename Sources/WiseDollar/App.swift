import SwiftUI
import AppKit

@main
struct WiseDollarApp: App {
    @StateObject private var store = Store()

    init() {
        // Running from `swift run` (no .app bundle): show a normal Dock app.
        SelfCheck.runIfAsked()
        NSApplication.shared.setActivationPolicy(.regular)
    }

    var body: some Scene {
        WindowGroup("Wise Dollar") {
            ContentView()
                .environmentObject(store)
                .frame(minWidth: 1080, minHeight: 700)
                .onAppear { NSApplication.shared.activate(ignoringOtherApps: true) }
        }
        .commands {
            CommandGroup(after: .newItem) {
                Button("Reload Lessons") { store.loadLessons() }.keyboardShortcut("r")
            }
        }
    }
}

enum Page: Hashable {
    case home, compare, timeline, ladder, cashflow, debts, findExtra, assumptions, learn
    case lesson(Int)
    case notes
    case note(Int)
}

struct ContentView: View {
    @EnvironmentObject var store: Store
    @State private var page: Page? = .home

    var body: some View {
        NavigationSplitView {
            List(selection: $page) {
                Label("Home", systemImage: "house.fill").tag(Page.home)
                Section("Decide") {
                    Label("Compare paths", systemImage: "square.split.2x1.fill").tag(Page.compare)
                    Label("What-if timeline", systemImage: "slider.horizontal.below.rectangle").tag(Page.timeline)
                    Label("Next-dollar ladder", systemImage: "stairs").tag(Page.ladder)
                }
                Section("Your money") {
                    Label("Cash flow and budget", systemImage: "arrow.left.arrow.right.circle.fill").tag(Page.cashflow)
                    Label("Debt check", systemImage: "creditcard.fill").tag(Page.debts)
                    Label("Find your extra $", systemImage: "magnifyingglass.circle.fill").tag(Page.findExtra)
                }
                Section("Learn") {
                    Label("All lessons", systemImage: "graduationcap.fill").tag(Page.learn)
                    Label("Money notes (\(store.notes.count))", systemImage: "note.text").tag(Page.notes)
                    ForEach(store.lessons) { l in
                        HStack {
                            Text("\(l.id)").font(.caption.bold()).frame(width: 18, height: 18)
                                .background(Circle().fill(store.completed.contains(l.id) ? Color.green.opacity(0.25) : Color.secondary.opacity(0.15)))
                            Text(l.title).lineLimit(2)
                        }.tag(Page.lesson(l.id))
                    }
                }
                Section("Settings") {
                    Label("Rates & assumptions", systemImage: "gearshape.fill").tag(Page.assumptions)
                }
            }
            .navigationSplitViewColumnWidth(min: 240, ideal: 270)
            .safeAreaInset(edge: .bottom) {
                Toggle(isOn: $store.inputs.stewardship) {
                    Label("Stewardship mode (KJV)", systemImage: "book.closed")
                }
                .toggleStyle(.switch).controlSize(.small)
                .padding(12)
            }
        } detail: {
            NavigationStack {
                Group {
                    switch page ?? .home {
                    case .home: HomeView(page: $page)
                    case .compare: CompareView(page: $page)
                    case .timeline: TimelineView()
                    case .ladder: LadderView(page: $page)
                    case .cashflow: CashFlowView(page: $page)
                    case .debts: DebtCheckView(page: $page)
                    case .findExtra: FindExtraView(page: $page)
                    case .assumptions: AssumptionsView()
                    case .learn: LessonsHome(page: $page)
                    case .lesson(let n):
                        if let l = store.lessons.first(where: { $0.id == n }) { LessonView(lesson: l, page: $page).id(l.id) }
                    case .notes: NotesListView(page: $page)
                    case .note(let n):
                        if let x = store.notes.first(where: { $0.n == n }) { NoteView(note: x, page: $page).id(n) }
                    }
                }
            }
        }
        .environment(\.openURL, OpenURLAction { url in
            if let l = store.lesson(fileName: url.lastPathComponent) { page = .lesson(l.id); return .handled }
            // Money note sites (perdana-llc.github.io/money.N) open inside the app.
            if url.host == "perdana-llc.github.io", let m = url.path.firstMatch(of: /money\.(\d+)/), let n = Int(m.1),
               store.notes.contains(where: { $0.n == n }) { page = .note(n); return .handled }
            if url.scheme == "http" || url.scheme == "https" { return .systemAction }
            return .discarded
        })
    }
}
