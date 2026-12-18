import Foundation
import SwiftUI

// MARK: - Everyday money pieces

enum Freq: String, Codable, CaseIterable, Identifiable {
    case weekly, biweekly, semimonthly, monthly, yearly
    var id: String { rawValue }
    var label: String {
        switch self {
        case .weekly: return "Weekly"
        case .biweekly: return "Every 2 weeks"
        case .semimonthly: return "Twice a month"
        case .monthly: return "Monthly"
        case .yearly: return "Yearly"
        }
    }
    var perYear: Double {
        switch self {
        case .weekly: return 52
        case .biweekly: return 26
        case .semimonthly: return 24
        case .monthly: return 12
        case .yearly: return 1
        }
    }
}

struct Income: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var amount: Double
    var freq: Freq
    var monthly: Double { amount * freq.perYear / 12 }
}

enum ExpenseKind: String, Codable, CaseIterable, Identifiable {
    case giving, needs, wants, savings, debt
    var id: String { rawValue }
    var label: String {
        switch self {
        case .giving: return "Giving"
        case .needs: return "Needs"
        case .wants: return "Wants"
        case .savings: return "Savings"
        case .debt: return "Debt payments"
        }
    }
    var color: Color {
        switch self {
        case .giving: return .purple
        case .needs: return .blue
        case .wants: return .orange
        case .savings: return .green
        case .debt: return .red
        }
    }
}

struct Expense: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var amount: Double
    var freq: Freq
    var kind: ExpenseKind
    var monthly: Double { amount * freq.perYear / 12 }
    /// Yearly (or other irregular) bills are saved for monthly in a sinking fund.
    var isSinkingFund: Bool { freq == .yearly }
}

enum DebtPurpose: String, Codable, CaseIterable, Identifiable {
    case holdsValue, raisesIncome, losesValue, spending
    var id: String { rawValue }
    var label: String {
        switch self {
        case .holdsValue: return "Something that holds value"
        case .raisesIncome: return "Something that raises income"
        case .losesValue: return "Something that loses value"
        case .spending: return "Everyday spending"
        }
    }
}

struct Debt: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var balance: Double
    var apr: Double
    var minPayment: Double
    var purpose: DebtPurpose
}

enum DebtOrder: String, Codable, CaseIterable, Identifiable {
    case avalanche, snowball
    var id: String { rawValue }
    var label: String { self == .avalanche ? "Avalanche (highest rate first)" : "Snowball (smallest balance first)" }
}

enum BudgetStyle: String, Codable, CaseIterable, Identifiable {
    case fiftyThirtyTwenty, zeroBased, giveSaveLive
    var id: String { rawValue }
    var label: String {
        switch self {
        case .fiftyThirtyTwenty: return "50/30/20"
        case .zeroBased: return "Zero-based"
        case .giveSaveLive: return "Give, save, live"
        }
    }
}

// MARK: - Everything the user enters (saved on this Mac)

struct Inputs: Codable, Equatable {
    // Mortgage and the extra dollars
    var balance = 300_000.0
    var rate = 7.0
    var yearsLeft = 30.0
    var extra = 300.0
    var horizonYears = 30.0

    // Index fund (also where Path A invests after the house is paid off)
    var indexReturn = 7.0
    var expenseRatio = 0.05
    var indexInRoth = false

    // Fixed annuity (MYGA)
    var mygaRate = 6.30
    var mygaTerm = 5.0
    var mygaSurrender = 7.0

    // IUL
    var iulIndexReturn = 7.0
    var iulCap = 10.0
    var iulFloor = 0.0
    var iulParticipation = 100.0
    var iulCharge = 2.0
    var iulPremiumLoad = 6.0
    var iulSurrenderYears = 10.0
    var iulStress = false
    var iulCapDrop = 3.0
    var iulCapDropYear = 5.0

    // Split
    var splitToPrincipal = 50.0

    // Safe savings rates (Research.md, December 2026; recheck before use)
    var treasuryYield = 4.88
    var ibondRate = 5.51
    var hysaAPY = 4.70
    var cdAPY = 5.10
    var moneyMarketAPY = 4.25
    var tbillRate = 4.53
    var variableRateDrop = 0.0

    // Taxes
    var taxOrdinary = 22.0
    var taxState = 0.0
    var taxCapGains = 15.0
    var afterTax = true

    // Paths shown
    var enabledPaths: [String] = PathID.defaultOn.map(\.rawValue)

    // Debt check
    var debts: [Debt] = [
        Debt(name: "Credit card", balance: 6_000, apr: 19.77, minPayment: 180, purpose: .spending),
        Debt(name: "Car loan", balance: 18_000, apr: 7.5, minPayment: 420, purpose: .losesValue),
    ]
    var debtOrder: DebtOrder = .avalanche
    var goodCut = 5.0
    var badCut = 8.0

    // Cash flow
    var incomes: [Income] = [
        Income(name: "Paycheck", amount: 2_700, freq: .biweekly),
        Income(name: "Side income", amount: 400, freq: .monthly),
    ]
    var expenses: [Expense] = [
        Expense(name: "Tithe and giving", amount: 560, freq: .monthly, kind: .giving),
        Expense(name: "Mortgage (with escrow)", amount: 2_450, freq: .monthly, kind: .needs),
        Expense(name: "Utilities and phone", amount: 380, freq: .monthly, kind: .needs),
        Expense(name: "Groceries", amount: 750, freq: .monthly, kind: .needs),
        Expense(name: "Gas and car costs", amount: 300, freq: .monthly, kind: .needs),
        Expense(name: "Car insurance (paid yearly)", amount: 1_500, freq: .yearly, kind: .needs),
        Expense(name: "Car loan payment", amount: 420, freq: .monthly, kind: .debt),
        Expense(name: "Credit card minimum", amount: 180, freq: .monthly, kind: .debt),
        Expense(name: "Eating out and fun", amount: 350, freq: .monthly, kind: .wants),
        Expense(name: "Christmas and gifts", amount: 1_200, freq: .yearly, kind: .wants),
        Expense(name: "Retirement (401k)", amount: 250, freq: .monthly, kind: .savings),
    ]
    var budgetStyle: BudgetStyle = .fiftyThirtyTwenty

    // Next-dollar ladder
    var emergencySaved = 1_500.0
    var starterGoal = 1_000.0
    var emergencyMonths = 3.0
    var matchGapMonthly = 0.0
    var hsaRothEligible = true
    var hsaRothMonthlyGoal = 300.0
    var hsaRothDone = false

    // Find your extra $
    var homeOriginalValue = 340_000.0
    var originalLoan = 300_000.0
    var pmiMonthly = 125.0
    var insuranceMonthly = 260.0
    var insuranceSavePct = 15.0
    var assessedValue = 350_000.0
    var millage = 18.0
    var appealPct = 5.0
    var refiBalance = 18_000.0
    var refiRate = 7.5
    var refiMonthsLeft = 48.0
    var refiNewRate = 5.9
    var btBalance = 6_000.0
    var btAPR = 19.77
    var btFeePct = 3.0
    var btMonths = 18.0
    var rewardsSpend = 1_500.0
    var rewardsPct = 2.0
    var findIncluded: [String] = []

    // Stewardship mode (KJV verses), off by default
    var stewardship = false

    // MARK: derived
    var monthlyRate: Double { rate / 1200 }
    var termMonths: Int { max(1, Int((yearsLeft * 12).rounded())) }
    var payment: Double { Engine.payment(balance: balance, monthlyRate: monthlyRate, months: termMonths) }
    var horizonMonths: Int { max(12, Int(horizonYears.rounded()) * 12) }

    var monthlyIncome: Double { incomes.map(\.monthly).reduce(0, +) }
    var monthlyExpenses: Double { expenses.map(\.monthly).reduce(0, +) }
    var surplus: Double { monthlyIncome - monthlyExpenses }
    func spent(_ k: ExpenseKind) -> Double { expenses.filter { $0.kind == k }.map(\.monthly).reduce(0, +) }
    /// Monthly living costs used for the emergency fund goal (everything except savings and giving).
    var essentialMonthly: Double { spent(.needs) + spent(.debt) + spent(.wants) }
}

// MARK: - Store

@MainActor
final class Store: ObservableObject {
    @Published var inputs: Inputs {
        didSet { if inputs != oldValue { save(); recompute() } }
    }
    @Published private(set) var comparison: Comparison
    @Published var lessons: [Lesson] = []
    @Published var completed: Set<Int> = []
    @Published var bestScores: [Int: Int] = [:]
    @Published var notes: [MoneyNote] = []

    private let defaults = UserDefaults.standard
    private static let key = "wiseDollar.inputs.v1"

    init() {
        var loaded = Inputs()
        if let data = UserDefaults.standard.data(forKey: Store.key),
           let saved = try? JSONDecoder().decode(Inputs.self, from: data) {
            loaded = saved
        }
        inputs = loaded
        comparison = Engine.compare(loaded)
        completed = Set(defaults.array(forKey: "completed") as? [Int] ?? [])
        if let d = defaults.dictionary(forKey: "bestScores") as? [String: Int] {
            bestScores = Dictionary(uniqueKeysWithValues: d.compactMap { k, v in Int(k).map { ($0, v) } })
        }
        loadLessons()
        loadNotes()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(inputs) { defaults.set(data, forKey: Store.key) }
    }
    private func recompute() { comparison = Engine.compare(inputs) }

    func resetAll() { inputs = Inputs() }

    func isOn(_ p: PathID) -> Bool { inputs.enabledPaths.contains(p.rawValue) }
    func toggle(_ p: PathID) {
        if isOn(p) { inputs.enabledPaths.removeAll { $0 == p.rawValue } }
        else { inputs.enabledPaths.append(p.rawValue) }
    }

    // MARK: lessons
    private func contentFolder() -> URL? {
        let fm = FileManager.default
        if let res = Bundle.main.resourceURL?.appendingPathComponent("Content"),
           fm.fileExists(atPath: res.appendingPathComponent("Lessons").path) { return res }
        var dir = URL(fileURLWithPath: #filePath)
        for _ in 0..<5 { dir.deleteLastPathComponent() }   // app/Sources/WiseDollar/file -> wise.dollar
        if fm.fileExists(atPath: dir.appendingPathComponent("Lessons").path) { return dir }
        return nil
    }

    func loadLessons() {
        guard let folder = contentFolder() else { return }
        let dir = folder.appendingPathComponent("Lessons")
        let files = (try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? []
        lessons = files.filter { $0.hasPrefix("Lesson-") && $0.hasSuffix(".md") }.sorted().compactMap { name in
            guard let text = try? String(contentsOf: dir.appendingPathComponent(name), encoding: .utf8) else { return nil }
            return LessonParser.parse(fileName: name, text: text)
        }
    }
    func lesson(fileName: String) -> Lesson? { lessons.first { $0.fileName == fileName } }

    // MARK: money notes (Content/MoneyNotes: notes.json and <n>.md)
    func loadNotes() {
        guard let folder = contentFolder() else { return }
        let url = folder.appendingPathComponent("MoneyNotes/notes.json")
        guard let data = try? Data(contentsOf: url),
              let index = try? JSONDecoder().decode(MoneyNoteIndex.self, from: data) else { notes = []; return }
        notes = index.notes
    }
    func noteText(_ n: Int) -> String {
        guard let folder = contentFolder() else { return "" }
        return (try? String(contentsOf: folder.appendingPathComponent("MoneyNotes/\(n).md"), encoding: .utf8)) ?? ""
    }
    func notes(forLesson id: Int) -> [MoneyNote] { notes.filter { $0.lessons.contains { $0.id == id } } }

    func markComplete(_ lesson: Lesson, score: Int) {
        completed.insert(lesson.id)
        bestScores[lesson.id] = max(bestScores[lesson.id] ?? 0, score)
        defaults.set(Array(completed), forKey: "completed")
        defaults.set(Dictionary(uniqueKeysWithValues: bestScores.map { (String($0.key), $0.value) }), forKey: "bestScores")
    }
}

// MARK: - KJV stewardship verses (checked word for word against the KJV text, 2026-12-18; see ../Concept.md)

struct Verse { let ref: String; let text: String }

enum Verses {
    static let debt = [
        Verse(ref: "Proverbs 22:7", text: "The rich ruleth over the poor, and the borrower is servant to the lender."),
        Verse(ref: "Romans 13:8", text: "Owe no man any thing, but to love one another: for he that loveth another hath fulfilled the law."),
    ]
    static let plan = Verse(ref: "Luke 14:28", text: "For which of you, intending to build a tower, sitteth not down first, and counteth the cost, whether he have sufficient to finish it?")
    static let saving = Verse(ref: "Proverbs 21:20", text: "There is treasure to be desired and oil in the dwelling of the wise; but a foolish man spendeth it up.")
    static let diligent = Verse(ref: "Proverbs 21:5", text: "The thoughts of the diligent tend only to plenteousness; but of every one that is hasty only to want.")
    static let firstfruits = Verse(ref: "Proverbs 3:9", text: "Honour the Lord with thy substance, and with the firstfruits of all thine increase:")
    static let flocks = Verse(ref: "Proverbs 27:23", text: "Be thou diligent to know the state of thy flocks, and look well to thy herds.")
    static let ant = Verse(ref: "Proverbs 6:6", text: "Go to the ant, thou sluggard; consider her ways, and be wise:")
    static let inheritance = Verse(ref: "Proverbs 13:22", text: "A good man leaveth an inheritance to his children's children: and the wealth of the sinner is laid up for the just.")
}
