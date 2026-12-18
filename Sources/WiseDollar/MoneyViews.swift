import SwiftUI
import Charts
import AppKit
import UniformTypeIdentifiers

// MARK: - Cash flow and budget

struct CashFlowView: View {
    @EnvironmentObject var store: Store
    @Binding var page: Page?
    @State private var actual: [ExpenseKind: Double] = [:]
    @State private var actualUncategorized = 0.0
    @State private var actualMonth = ""
    @State private var importNote = ""

    var body: some View {
        let i = store.inputs
        PageScroll(maxWidth: 1100) {
            PageHeader(title: "Cash flow and budget", subtitle: "Where your extra dollars come from. Income minus everything that goes out, including money saved monthly for yearly bills.")
            HStack(spacing: 12) {
                Stat(label: "Monthly income", value: money(i.monthlyIncome), color: .blue)
                Stat(label: "Monthly spending and saving", value: money(i.monthlyExpenses))
                Stat(label: i.surplus >= 0 ? "Monthly surplus" : "Monthly shortfall", value: money(i.surplus), color: i.surplus >= 0 ? .green : .red)
            }
            if i.surplus > 0 {
                Card {
                    HStack {
                        Label("Send my surplus: use \(money(i.surplus)) a month as the extra in the ladder and comparison.", systemImage: "paperplane.fill")
                        Spacer()
                        Button("Send to comparison") { store.inputs.extra = i.surplus.rounded(); page = .compare }.buttonStyle(.borderedProminent)
                    }
                }
            } else if i.surplus < 0 {
                Card {
                    Label("You are short \(money(-i.surplus)) a month. Top places to cut:", systemImage: "exclamationmark.triangle.fill").foregroundStyle(.red).font(.headline)
                    ForEach(i.expenses.filter { $0.kind == .wants }.sorted { $0.monthly > $1.monthly }.prefix(3)) { e in
                        Text("• \(e.name): \(money(e.monthly)) a month")
                    }
                }
            }
            incomeCard
            expenseCard
            HStack(alignment: .top, spacing: 14) {
                budgetStyleCard.frame(maxWidth: .infinity)
                sinkingCard.frame(maxWidth: .infinity)
            }
            forecastCard
            planVsActual
            Stewardship([Verses.firstfruits, Verses.flocks], note: "Put giving first, then know the state of your flocks every month.")
            Disclaimer()
        }
    }

    var incomeCard: some View {
        Card {
            HStack { Text("Income").font(.headline); Spacer()
                Button { store.inputs.incomes.append(Income(name: "New income", amount: 0, freq: .monthly)) } label: { Label("Add income", systemImage: "plus") }
            }
            ForEach($store.inputs.incomes) { $inc in
                HStack {
                    TextField("Name", text: $inc.name).textFieldStyle(.roundedBorder)
                    Text("$").foregroundStyle(.secondary)
                    TextField("", value: $inc.amount, format: .number.precision(.fractionLength(0...2))).textFieldStyle(.roundedBorder).frame(width: 100).multilineTextAlignment(.trailing)
                    Picker("", selection: $inc.freq) { ForEach(Freq.allCases) { Text($0.label).tag($0) } }.frame(width: 150)
                    Text("\(money(inc.monthly))/mo").monospacedDigit().foregroundStyle(.secondary).frame(width: 100, alignment: .trailing)
                    Button(role: .destructive) { store.inputs.incomes.removeAll { $0.id == inc.id } } label: { Image(systemName: "trash") }.buttonStyle(.borderless)
                }
            }
            if store.inputs.incomes.contains(where: { $0.freq == .biweekly }) {
                Text("Paid every 2 weeks? Two months a year have three paychecks. That bonus money shows in the 12-month forecast below.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    var expenseCard: some View {
        Card {
            HStack { Text("Spending, giving and saving").font(.headline); Spacer()
                Button { store.inputs.expenses.append(Expense(name: "New expense", amount: 0, freq: .monthly, kind: .needs)) } label: { Label("Add expense", systemImage: "plus") }
            }
            ForEach($store.inputs.expenses) { $e in
                HStack {
                    Circle().fill(e.kind.color).frame(width: 9, height: 9)
                    TextField("Name", text: $e.name).textFieldStyle(.roundedBorder)
                    Text("$").foregroundStyle(.secondary)
                    TextField("", value: $e.amount, format: .number.precision(.fractionLength(0...2))).textFieldStyle(.roundedBorder).frame(width: 90).multilineTextAlignment(.trailing)
                    Picker("", selection: $e.freq) { ForEach(Freq.allCases) { Text($0.label).tag($0) } }.frame(width: 140)
                    Picker("", selection: $e.kind) { ForEach(ExpenseKind.allCases) { Text($0.label).tag($0) } }.frame(width: 130)
                    Text("\(money(e.monthly))/mo").monospacedDigit().foregroundStyle(.secondary).frame(width: 90, alignment: .trailing)
                    Button(role: .destructive) { store.inputs.expenses.removeAll { $0.id == e.id } } label: { Image(systemName: "trash") }.buttonStyle(.borderless)
                }
            }
        }
    }

    var budgetStyleCard: some View {
        let i = store.inputs
        let inc = max(1, i.monthlyIncome)
        return Card {
            Text("Budget style").font(.headline)
            Picker("", selection: $store.inputs.budgetStyle) { ForEach(BudgetStyle.allCases) { Text($0.label).tag($0) } }.pickerStyle(.segmented).labelsHidden()
            switch i.budgetStyle {
            case .fiftyThirtyTwenty:
                bucket("Needs", i.spent(.needs), 50, inc, .blue)
                bucket("Wants (and giving)", i.spent(.wants) + i.spent(.giving), 30, inc, .orange)
                bucket("Savings and debt (incl. surplus)", i.spent(.savings) + i.spent(.debt) + max(0, i.surplus), 20, inc, .green)
                Text("Debt minimums count with savings here, as in the classic 50/30/20 rule.").font(.caption).foregroundStyle(.secondary)
            case .zeroBased:
                Text(i.surplus > 0.5 ? "\(money(i.surplus)) a month has no job yet. Give every dollar a job: send it to the ladder or a savings line." :
                        i.surplus < -0.5 ? "You have assigned \(money(-i.surplus)) more than you earn." : "Every dollar has a job. Well done.")
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(ExpenseKind.allCases) { k in bucket(k.label, i.spent(k), nil, inc, k.color) }
            case .giveSaveLive:
                bucket("1. Give", i.spent(.giving), 10, inc, .purple)
                bucket("2. Save", i.spent(.savings) + max(0, i.surplus), nil, inc, .green)
                bucket("3. Live", i.spent(.needs) + i.spent(.wants) + i.spent(.debt), nil, inc, .blue)
                Text("Giving comes off the top, then saving, and you live on the rest.").font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    func bucket(_ name: String, _ amount: Double, _ target: Double?, _ income: Double, _ color: Color) -> some View {
        let share = amount / income * 100
        return VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(name)
                Spacer()
                Text("\(money(amount)) · \(pct(share, digits: 0))" + (target.map { " (goal \(Int($0))%)" } ?? "")).monospacedDigit()
                    .foregroundStyle(target.map { name == "Needs" || name.hasPrefix("Wants") ? (share > $0 + 1 ? Color.red : .secondary) : (share + 1 < $0 ? .red : .secondary) } ?? .secondary)
            }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.primary.opacity(0.07))
                    Capsule().fill(color).frame(width: g.size.width * min(1, max(0, share / 100)))
                    if let t = target { Rectangle().fill(Color.primary).frame(width: 2).offset(x: g.size.width * t / 100) }
                }
            }.frame(height: 8)
        }
    }

    var sinkingCard: some View {
        let funds = store.inputs.expenses.filter(\.isSinkingFund)
        return Card {
            Text("Sinking funds").font(.headline)
            Text("Yearly bills, saved for a little each month so a surplus is not already spoken for.").font(.caption).foregroundStyle(.secondary)
            if funds.isEmpty { Text("Add an expense with the Yearly frequency to make a sinking fund.").foregroundStyle(.secondary) }
            ForEach(funds) { f in
                HStack { Text(f.name); Spacer(); Text("\(money(f.amount))/yr → \(money(f.monthly))/mo").monospacedDigit() }
            }
            if !funds.isEmpty {
                Divider()
                HStack { Text("Set aside each month").bold(); Spacer(); Text(money(funds.map(\.monthly).reduce(0, +))).bold().monospacedDigit() }
            }
        }
    }

    struct MonthFlow: Identifiable { let id: Int; let label: String; let income: Double; let out: Double; var surplus: Double { income - out }; let threeChecks: Bool }

    var forecast: [MonthFlow] {
        let i = store.inputs
        let cal = Calendar.current
        let start = cal.date(from: cal.dateComponents([.year, .month], from: Date())) ?? Date()
        // First payday: the next Friday.
        var payday = Date()
        while cal.component(.weekday, from: payday) != 6 { payday = cal.date(byAdding: .day, value: 1, to: payday)! }
        let f = DateFormatter(); f.dateFormat = "MMM"
        return (0..<12).map { k in
            let ms = cal.date(byAdding: .month, value: k + 1, to: start)!   // whole months, starting next month
            let me = cal.date(byAdding: .month, value: 1, to: ms)!
            var income = 0.0, three = false
            for inc in i.incomes {
                switch inc.freq {
                case .weekly, .biweekly:
                    let step = inc.freq == .weekly ? 7 : 14
                    var d = payday, n = 0
                    while d < me { if d >= ms { n += 1 }; d = cal.date(byAdding: .day, value: step, to: d)! }
                    income += Double(n) * inc.amount
                    if inc.freq == .biweekly && n >= 3 { three = true }
                case .semimonthly: income += inc.amount * 2
                case .monthly: income += inc.amount
                case .yearly: income += inc.amount / 12
                }
            }
            return MonthFlow(id: k, label: f.string(from: ms), income: income, out: i.monthlyExpenses, threeChecks: three)
        }
    }

    var forecastCard: some View {
        let data = forecast
        return Card {
            Text("12-month forecast").font(.headline)
            Chart(data) { m in
                BarMark(x: .value("Month", m.label), y: .value("Surplus", m.surplus))
                    .foregroundStyle(m.surplus >= 0 ? (m.threeChecks ? Color.mint : Color.green) : Color.red)
                    .annotation(position: m.surplus >= 0 ? .top : .bottom) { Text(short(m.surplus)).font(.caption2.monospacedDigit()) }
            }
            .chartXScale(domain: data.map(\.label))
            .chartYAxis { AxisMarks { v in AxisGridLine(); AxisValueLabel { if let d = v.as(Double.self) { Text(short(d)) } } } }
            .frame(height: 200)
            let threes = data.filter(\.threeChecks).map(\.label)
            if !threes.isEmpty {
                Text("Three-paycheck months (light green): \(threes.joined(separator: ", ")). Each one is bonus money for the ladder or an extra principal payment.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Text("Twelve-month surplus: \(money(data.map(\.surplus).reduce(0, +)))").bold()
        }
    }

    // MARK: Plan vs actual (CSV)
    var planVsActual: some View {
        Card {
            HStack {
                Text("Plan vs actual").font(.headline)
                Spacer()
                Button { importCSV() } label: { Label("Import bank CSV…", systemImage: "square.and.arrow.down") }
            }
            if actual.isEmpty {
                Text("Download a statement as CSV from your bank (date, description, amount). Wise Dollar sorts it with simple word rules and shows where you were over or under plan. The file stays on this Mac.")
                    .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            } else {
                Text("Month: \(actualMonth). \(importNote)").font(.caption).foregroundStyle(.secondary)
                Grid(alignment: .leading, horizontalSpacing: 24, verticalSpacing: 6) {
                    GridRow { ForEach(["Category", "Plan", "Actual", "Over / under"], id: \.self) { Text($0).font(.caption.bold()).foregroundStyle(.secondary) } }
                    ForEach(ExpenseKind.allCases) { k in
                        let plan = store.inputs.spent(k), act = actual[k] ?? 0
                        GridRow {
                            Text(k.label)
                            Text(money(plan)).monospacedDigit()
                            Text(money(act)).monospacedDigit()
                            Text((act - plan > 0 ? "over " : "under ") + money(abs(act - plan))).monospacedDigit().foregroundStyle(act - plan > 0 ? .red : .green)
                        }
                    }
                    GridRow { Text("Not sorted"); Text("-"); Text(money(actualUncategorized)).monospacedDigit(); Text("") }
                }
            }
        }
    }

    func importCSV() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.commaSeparatedText, .plainText]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url, let text = try? String(contentsOf: url, encoding: .utf8) else { return }
        let r = CSVBudget.summarize(text, expenses: store.inputs.expenses)
        actual = r.byKind; actualUncategorized = r.uncategorized; actualMonth = r.month; importNote = r.note
    }
}

enum CSVBudget {
    static let rules: [(ExpenseKind, [String])] = [
        (.giving, ["church", "tithe", "donation", "ministry", "charity"]),
        (.debt, ["loan", "card payment", "credit card", "capital one", "discover", "amex", "synchrony", "affirm", "klarna"]),
        (.savings, ["savings", "vanguard", "fidelity", "schwab", "401k", "roth", "brokerage"]),
        (.wants, ["restaurant", "netflix", "spotify", "hulu", "disney", "starbucks", "doordash", "uber eats", "grubhub", "amazon", "movie", "bar ", "cafe", "mcdonald", "chick-fil-a"]),
        (.needs, ["grocery", "publix", "walmart", "kroger", "aldi", "costco", "target", "electric", "fpl", "water", "utility", "verizon", "at&t", "t-mobile", "comcast", "xfinity", "insurance", "geico", "progressive", "state farm", "mortgage", "rent", "shell", "chevron", "exxon", "wawa", "racetrac", "pharmacy", "cvs", "walgreens", "doctor"]),
    ]

    static func split(_ line: String) -> [String] {
        var out: [String] = [], cur = "", quoted = false
        for ch in line {
            if ch == "\"" { quoted.toggle() }
            else if ch == "," && !quoted { out.append(cur); cur = "" }
            else { cur.append(ch) }
        }
        out.append(cur)
        return out.map { $0.trimmingCharacters(in: .whitespaces) }
    }

    static func summarize(_ text: String, expenses: [Expense]) -> (byKind: [ExpenseKind: Double], uncategorized: Double, month: String, note: String) {
        let lines = text.components(separatedBy: .newlines).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        guard let header = lines.first else { return ([:], 0, "", "Empty file.") }
        let h = split(header).map { $0.lowercased() }
        let di = h.firstIndex { $0.contains("date") } ?? 0
        let si = h.firstIndex { $0.contains("desc") || $0.contains("payee") || $0.contains("memo") || $0.contains("name") } ?? 1
        let ai = h.firstIndex { $0.contains("amount") }
        let debitI = h.firstIndex { $0.contains("debit") || $0.contains("withdraw") }
        var byKind: [ExpenseKind: Double] = [:]
        var unc = 0.0, count = 0
        var months: [String: Int] = [:]
        for line in lines.dropFirst() {
            let c = split(line)
            func num(_ k: Int?) -> Double? {
                guard let k, k < c.count else { return nil }
                return Double(c[k].replacingOccurrences(of: "$", with: "").replacingOccurrences(of: ",", with: "").replacingOccurrences(of: "(", with: "-").replacingOccurrences(of: ")", with: ""))
            }
            var spend = 0.0
            if let a = num(ai) { spend = a < 0 ? -a : 0 } else if let d = num(debitI) { spend = abs(d) }
            guard spend > 0 else { continue }
            count += 1
            if di < c.count {
                let d = c[di]
                let key = d.count >= 7 ? (d.contains("/") ? (d.split(separator: "/").first.map(String.init) ?? d) + "/" + (d.split(separator: "/").last.map(String.init) ?? "") : String(d.prefix(7))) : d
                months[key, default: 0] += 1
            }
            let desc = si < c.count ? c[si].lowercased() : ""
            if let e = expenses.first(where: { !$0.name.isEmpty && desc.contains($0.name.lowercased()) }) { byKind[e.kind, default: 0] += spend; continue }
            if let r = rules.first(where: { $0.1.contains { desc.contains($0) } }) { byKind[r.0, default: 0] += spend } else { unc += spend }
        }
        let month = months.max { $0.value < $1.value }?.key ?? "?"
        return (byKind, unc, month, "\(count) spending lines read. Statements covering more than one month are added together.")
    }
}

// MARK: - Debt check

struct DebtCheckView: View {
    @EnvironmentObject var store: Store
    @Binding var page: Page?

    var body: some View {
        let i = store.inputs
        let withExtra = Engine.debtPlan(i.debts, extra: i.extra, order: i.debtOrder)
        let minimums = Engine.debtPlan(i.debts, extra: 0, order: i.debtOrder)
        PageScroll(maxWidth: 1100) {
            PageHeader(title: "Debt check", subtitle: "List every debt. Wise Dollar sorts each one as good, gray or bad by its rate and what it paid for.")
            HStack(spacing: 12) {
                ForEach([DebtGrade.bad, .gray, .good], id: \.self) { g in
                    let list = i.debts.filter { i.grade($0) == g }
                    let mortgage = g == i.grade(apr: i.rate, purpose: .holdsValue) ? i.balance : 0
                    Stat(label: g.label, value: money(list.map(\.balance).reduce(0, +) + mortgage), color: g == .gray ? .orange : g.color,
                         note: "\(list.count + (mortgage > 0 ? 1 : 0)) debt\(list.count + (mortgage > 0 ? 1 : 0) == 1 ? "" : "s")")
                }
            }
            Card {
                HStack(spacing: 24) {
                    NumField(label: "Good below", value: $store.inputs.goodCut, suffix: "%", width: 60).fixedSize()
                    NumField(label: "Bad above", value: $store.inputs.badCut, suffix: "%", width: 60).fixedSize()
                    Spacer()
                    Picker("Payoff order", selection: $store.inputs.debtOrder) { ForEach(DebtOrder.allCases) { Text($0.label).tag($0) } }.fixedSize()
                }
                Text("The cutoffs follow today's safe rates (high-yield savings 4.70%, T-bills about 4.5%). Change them any time.").font(.caption).foregroundStyle(.secondary)
            }
            Card {
                HStack { Text("Your debts").font(.headline); Spacer()
                    Button { store.inputs.debts.append(Debt(name: "New debt", balance: 0, apr: 0, minPayment: 0, purpose: .spending)) } label: { Label("Add debt", systemImage: "plus") }
                }
                mortgageRow
                ForEach($store.inputs.debts) { $d in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Chip(text: i.grade(d).rawValue.uppercased(), color: i.grade(d) == .gray ? .orange : i.grade(d).color).frame(width: 56)
                            TextField("Name", text: $d.name).textFieldStyle(.roundedBorder).frame(minWidth: 100)
                            Text("$").foregroundStyle(.secondary)
                            TextField("", value: $d.balance, format: .number.precision(.fractionLength(0...2))).textFieldStyle(.roundedBorder).frame(width: 90).multilineTextAlignment(.trailing)
                            TextField("", value: $d.apr, format: .number.precision(.fractionLength(0...2))).textFieldStyle(.roundedBorder).frame(width: 60).multilineTextAlignment(.trailing)
                            Text("% APR, min $").foregroundStyle(.secondary)
                            TextField("", value: $d.minPayment, format: .number.precision(.fractionLength(0...2))).textFieldStyle(.roundedBorder).frame(width: 70).multilineTextAlignment(.trailing)
                            Picker("", selection: $d.purpose) { ForEach(DebtPurpose.allCases) { Text($0.label).tag($0) } }.frame(width: 190)
                            Button(role: .destructive) { store.inputs.debts.removeAll { $0.id == d.id } } label: { Image(systemName: "trash") }.buttonStyle(.borderless)
                        }
                        Text(i.reason(d)).font(.caption).foregroundStyle(.secondary).padding(.leading, 64)
                    }
                }
            }
            Card {
                Text("Payoff plan for your other debts").font(.headline)
                if i.debts.isEmpty { Text("No other debts. Well done.") } else {
                    HStack(spacing: 12) {
                        Stat(label: "Minimums only", value: minimums.months.map { duration(months: $0) } ?? "never", note: "interest \(money(minimums.interest))")
                        Stat(label: "With \(money(i.extra)) extra a month", value: withExtra.months.map { duration(months: $0) } ?? "never", color: .green, note: "interest \(money(withExtra.interest))")
                        Stat(label: "Interest saved", value: money(max(0, minimums.interest - withExtra.interest)), color: .green)
                    }
                    ForEach(Array(withExtra.order.enumerated()), id: \.offset) { k, o in
                        HStack { Text("\(k + 1). \(o.name)"); Spacer(); Text("paid off \(dateAfter(months: o.month))").foregroundStyle(.secondary) }
                    }
                    Text("When one debt is gone, its payment rolls to the next. After the last one, the whole amount can go to the mortgage (Path N in the comparison).")
                        .font(.caption).foregroundStyle(.secondary)
                    Button("Compare \"debt first\" with the other paths") {
                        if !store.isOn(.debtFirst) { store.toggle(.debtFirst) }
                        page = .compare
                    }
                }
            }
            Stewardship(Verses.debt, note: "Even \"good\" debt is a servant's yoke. Use the list above to plan your way out of it.")
            Disclaimer()
        }
    }

    var mortgageRow: some View {
        let i = store.inputs
        let g = i.grade(apr: i.rate, purpose: .holdsValue)
        return HStack {
            Chip(text: g.rawValue.uppercased(), color: g == .gray ? .orange : g.color).frame(width: 56)
            Text("Mortgage").bold()
            Text("\(money(i.balance)) at \(pct(i.rate)), payment \(money(i.payment))").foregroundStyle(.secondary)
            Spacer()
            Text(g == .gray ? "Gray zone: decide with the comparison" : g.label).font(.caption).foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Find your extra $

struct FindExtraView: View {
    @EnvironmentObject var store: Store
    @Binding var page: Page?

    struct Find { let id: String; let amount: Double }

    var finds: [Find] {
        let i = store.inputs
        return [
            Find(id: "pmi", amount: i.pmiMonthly),
            Find(id: "insurance", amount: i.insuranceMonthly * i.insuranceSavePct / 100),
            Find(id: "tax", amount: i.assessedValue * i.appealPct / 100 * i.millage / 1000 / 12),
            Find(id: "refi", amount: refiSaving.monthly),
            Find(id: "bt", amount: balanceTransfer.saved / max(1, i.btMonths)),
            Find(id: "rewards", amount: i.rewardsSpend * i.rewardsPct / 100),
        ]
    }
    var total: Double { finds.filter { store.inputs.findIncluded.contains($0.id) }.map(\.amount).reduce(0, +) }

    var refiSaving: (monthly: Double, interestChange: Double) {
        let i = store.inputs
        let n = max(1, Int(i.refiMonthsLeft))
        let old = Engine.payment(balance: i.refiBalance, monthlyRate: i.refiRate / 1200, months: n)
        let new = Engine.payment(balance: i.refiBalance, monthlyRate: i.refiNewRate / 1200, months: n)
        return (old - new, (old - new) * Double(n))
    }
    var balanceTransfer: (payment: Double, saved: Double, fee: Double) {
        let i = store.inputs
        let months = max(1, Int(i.btMonths))
        let fee = i.btBalance * i.btFeePct / 100
        let pay = (i.btBalance + fee) / Double(months)
        var bal = i.btBalance, interest = 0.0
        for _ in 0..<months where bal > 0 {
            let int = bal * i.btAPR / 1200; interest += int; bal = max(0, bal + int - pay)
        }
        return (pay, interest - fee, fee)
    }

    var body: some View {
        let i = store.inputs
        PageScroll(maxWidth: 1100) {
            PageHeader(title: "Find your extra $", subtitle: "Before comparing, find the money. Check the ones that apply and add them to your monthly extra.")
            Card {
                HStack {
                    VStack(alignment: .leading) {
                        Text("Found so far").font(.caption).foregroundStyle(.secondary)
                        Text("\(money(total)) a month").font(.title.bold()).foregroundStyle(.green)
                    }
                    Spacer()
                    Button("Add \(money(total)) to my monthly extra") {
                        store.inputs.extra = (i.extra + total).rounded()
                        page = .compare
                    }.buttonStyle(.borderedProminent).disabled(total <= 0)
                }
            }
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], alignment: .leading, spacing: 14) {
                pmiCard
                finder("insurance", "Shop home and auto insurance", "shield.lefthalf.filled") {
                    NumField(label: "Premiums now (monthly)", value: $store.inputs.insuranceMonthly, prefix: "$")
                    NumField(label: "Saving if you shop", value: $store.inputs.insuranceSavePct, suffix: "%", width: 60)
                    Text("Get three quotes, raise deductibles if you have the emergency fund, bundle, and ask for every discount. No live quotes in this version.").font(.caption).foregroundStyle(.secondary)
                }
                finder("tax", "Appeal the property tax assessment", "building.2") {
                    NumField(label: "Assessed value", value: $store.inputs.assessedValue, prefix: "$")
                    NumField(label: "Tax rate (mills per $1,000)", value: $store.inputs.millage, width: 60)
                    NumField(label: "Value cut if you win", value: $store.inputs.appealPct, suffix: "%", width: 60)
                    Text("In Florida, check your TRIM notice in August and contact the county property appraiser before the deadline on it.").font(.caption).foregroundStyle(.secondary)
                }
                finder("refi", "Refinance a car or student loan", "car.fill") {
                    NumField(label: "Balance", value: $store.inputs.refiBalance, prefix: "$")
                    NumField(label: "Rate now", value: $store.inputs.refiRate, suffix: "%", width: 60)
                    NumField(label: "Months left", value: $store.inputs.refiMonthsLeft, width: 60)
                    NumField(label: "New rate", value: $store.inputs.refiNewRate, suffix: "%", width: 60)
                    Text("Same months left. Total interest change: \(money(refiSaving.interestChange)). Refinancing federal student loans into a private loan loses federal protections.").font(.caption).foregroundStyle(.secondary)
                }
                finder("bt", "Balance transfer card", "arrow.right.arrow.left.circle") {
                    NumField(label: "Card balance", value: $store.inputs.btBalance, prefix: "$")
                    NumField(label: "Card APR now", value: $store.inputs.btAPR, suffix: "%", width: 60)
                    NumField(label: "Transfer fee", value: $store.inputs.btFeePct, suffix: "%", width: 60)
                    NumField(label: "0% months", value: $store.inputs.btMonths, width: 60)
                    Text("Pay \(money(balanceTransfer.payment)) a month to clear it before the 0% ends. Saves about \(money(balanceTransfer.saved)) of interest after the \(money(balanceTransfer.fee)) fee.").font(.caption).foregroundStyle(.secondary)
                }
                finder("rewards", "Cash-back card", "creditcard") {
                    NumField(label: "Monthly card spending", value: $store.inputs.rewardsSpend, prefix: "$")
                    NumField(label: "Cash back", value: $store.inputs.rewardsPct, suffix: "%", width: 60)
                    Text("Only if you pay the full balance every month. Carrying a balance at about 20% wipes out any reward.").font(.caption).foregroundStyle(.red)
                }
            }
            Stewardship(Verses.saving, note: "Small leaks add up. Plugging them puts oil back in the dwelling.")
            Disclaimer()
        }
    }

    var pmiCard: some View {
        let i = store.inputs
        let m80 = Engine.months(toBalance: i.homeOriginalValue * 0.80, i, extra: i.extra)
        let m78 = Engine.months(toBalance: i.homeOriginalValue * 0.78, i, extra: i.extra)
        let b80 = Engine.months(toBalance: i.homeOriginalValue * 0.80, i, extra: 0)
        return finder("pmi", "Remove PMI", "house.lodge") {
            NumField(label: "Original home value", value: $store.inputs.homeOriginalValue, prefix: "$")
            NumField(label: "PMI each month", value: $store.inputs.pmiMonthly, prefix: "$")
            if let m80 {
                Text(m80 == 0 ? "Your loan is already at or below 80% of the original value. Ask your lender to drop PMI now." :
                        "Ask to drop PMI at 80% in \(dateAfter(months: m80))" + (b80.map { $0 > m80 ? " (\(duration(months: $0 - m80)) sooner than minimum payments)" : "" } ?? "") + ". It must end by law at 78% (\(m78.map { dateAfter(months: $0) } ?? "-")) if payments are current.")
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    func finder<C: View>(_ id: String, _ title: String, _ symbol: String, @ViewBuilder _ content: () -> C) -> some View {
        let amount = finds.first { $0.id == id }?.amount ?? 0
        let on = store.inputs.findIncluded.contains(id)
        return Card {
            HStack {
                Label(title, systemImage: symbol).font(.headline)
                Spacer()
                Text("\(money(amount))/mo").font(.headline.monospacedDigit()).foregroundStyle(.green)
                Toggle("", isOn: Binding(get: { on }, set: { v in
                    if v { store.inputs.findIncluded.append(id) } else { store.inputs.findIncluded.removeAll { $0 == id } }
                })).labelsHidden()
            }
            content()
        }
    }
}
