import SwiftUI
import Charts

// MARK: - Shared result text

extension Comparison {
    var headline: String {
        let r = ranked
        guard let best = r.first else { return "Turn on at least one path to compare." }
        let years = Int(inputs.horizonYears)
        guard r.count > 1 else { return "\(best.path.name) ends with about \(money(best.end)) of net worth after \(years) years." }
        let gap = best.end - r[1].end
        return "Under these assumptions, \(best.path.name.lowercased()) comes out about \(money(gap)) ahead of \(r[1].path.name.lowercased()) after \(years) years."
    }
    var breakEvenText: String? {
        guard let b = breakEven else { return nil }
        return "The index fund has to earn more than \(pct(b, digits: 1)) a year (before its \(pct(inputs.expenseRatio)) fee\(inputs.afterTax && !inputs.indexInRoth ? ", then taxed" : "")) to beat paying extra on this \(pct(inputs.rate)) loan."
    }
}

// MARK: - Home

struct HomeView: View {
    @EnvironmentObject var store: Store
    @Binding var page: Page?

    var body: some View {
        let i = store.inputs
        let c = store.comparison
        PageScroll {
            PageHeader(title: "Wise Dollar", subtitle: "Pay down the mortgage, or put that same extra money to work? Your real numbers, side by side, honestly.")

            Card {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text("Should your extra").font(.title2)
                    TextField("", value: $store.inputs.extra, format: .currency(code: "USD").precision(.fractionLength(0)))
                        .textFieldStyle(.roundedBorder).font(.title2.bold()).frame(width: 120)
                    Text("a month go to the house or somewhere else?").font(.title2)
                }
                Text(c.headline).font(.title3.weight(.semibold)).padding(.top, 4).fixedSize(horizontal: false, vertical: true)
                if let b = c.breakEvenText { Text(b).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
                HStack {
                    Button("See the full comparison") { page = .compare }.buttonStyle(.borderedProminent)
                    if i.surplus > 0 && abs(i.surplus - i.extra) > 1 {
                        Button("Use my cash flow surplus (\(money(i.surplus)))") { store.inputs.extra = (i.surplus).rounded() }
                    }
                }.padding(.top, 4)
            }

            countdown

            HStack(spacing: 12) {
                tile("Monthly surplus", money(i.surplus), i.surplus >= 0 ? .green : .red, "from Cash flow", .cashflow)
                tile("Bad debt to pay first", money(i.debts.filter { i.grade($0) == .bad }.map(\.balance).reduce(0, +)), .red, "\(i.debts.filter { i.grade($0) == .bad }.count) debts in the debt check", .debts)
                tile("Next dollar goes to", Ladder(i).nextStepTitle, .blue, "Next-dollar ladder", .ladder)
                tile("Lessons finished", "\(store.completed.count) of \(store.lessons.count)", .indigo, "Wise Dollar Learn", .learn)
            }

            Text("Start here").font(.title2.bold())
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 12)], spacing: 12) {
                step(1, "Know your cash flow", "Income, bills, sinking funds and your monthly surplus.", "arrow.left.arrow.right.circle.fill", .cashflow)
                step(2, "Check your debts", "Good, gray or bad debt, and the payoff order.", "creditcard.fill", .debts)
                step(3, "Find your extra $", "PMI, insurance, refinance, balance transfer and more.", "magnifyingglass.circle.fill", .findExtra)
                step(4, "Climb the ladder", "Where the next dollar goes, in order.", "stairs", .ladder)
                step(5, "Compare the paths", "House vs index fund, annuity, IUL, bonds and savings.", "square.split.2x1.fill", .compare)
                step(6, "Learn the why", "Seventeen short lessons with quizzes.", "graduationcap.fill", .learn)
            }
            Stewardship(Verses.plan, note: "Count the cost before you build. These numbers help a family sit down first.")
            Disclaimer()
        }
    }

    var countdown: some View {
        let i = store.inputs
        let a = Engine.months(toBalance: 0, i, extra: i.extra)
        let base = Engine.months(toBalance: 0, i, extra: 0)
        let milestones: [(String, Int?)] = [
            ("PMI can be dropped (80% of home value)", i.pmiMonthly > 0 ? Engine.months(toBalance: i.homeOriginalValue * 0.8, i, extra: i.extra) : nil),
            ("25% paid", Engine.months(toBalance: i.balance * 0.75, i, extra: i.extra)),
            ("50% paid", Engine.months(toBalance: i.balance * 0.5, i, extra: i.extra)),
            ("75% paid", Engine.months(toBalance: i.balance * 0.25, i, extra: i.extra)),
            ("Other debts gone", i.debts.isEmpty ? nil : Engine.debtPlan(i.debts, extra: 0, order: i.debtOrder).months),
            ("House paid off", a),
        ]
        return Card {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Label("Debt-free countdown", systemImage: "flag.checkered").font(.headline)
                    if let a {
                        Text("Mortgage-free in \(duration(months: a))").font(.system(size: 30, weight: .bold)).foregroundStyle(.green)
                        Text("\(dateAfter(months: a)), paying \(money(i.extra)) extra a month.").foregroundStyle(.secondary)
                        if let base, base > a { Text("That is \(duration(months: base - a)) sooner than minimum payments (\(dateAfter(months: base))).").foregroundStyle(.secondary) }
                    }
                }
                Spacer()
            }
            HStack(spacing: 8) {
                ForEach(milestones.indices, id: \.self) { k in
                    if let m = milestones[k].1 {
                        VStack(spacing: 4) {
                            Image(systemName: m == 0 ? "checkmark.seal.fill" : "seal").foregroundStyle(m == 0 ? .green : .orange).font(.title3)
                            Text(milestones[k].0).font(.caption.bold()).multilineTextAlignment(.center)
                            Text(m == 0 ? "Done" : dateAfter(months: m)).font(.caption2).foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity).padding(8)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(0.04)))
                    }
                }
            }
        }
    }

    func tile(_ label: String, _ value: String, _ color: Color, _ note: String, _ target: Page) -> some View {
        Button { page = target } label: { Stat(label: label, value: value, color: color, note: note) }.buttonStyle(.plain)
    }
    func step(_ n: Int, _ title: String, _ text: String, _ symbol: String, _ target: Page) -> some View {
        Button { page = target } label: {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: symbol).font(.title2).foregroundStyle(Color.accentColor).frame(width: 30)
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(n). \(title)").font(.headline)
                    Text(text).font(.callout).foregroundStyle(.secondary).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(12).frame(maxWidth: .infinity, minHeight: 80, alignment: .topLeading)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color(nsColor: .controlBackgroundColor)))
            .contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
}

// MARK: - Compare

struct MortgageInputs: View {
    @EnvironmentObject var store: Store
    var body: some View {
        Card {
            Text("Your mortgage and extra dollars").font(.headline)
            Grid(alignment: .leading, horizontalSpacing: 28, verticalSpacing: 8) {
                GridRow {
                    NumField(label: "Loan balance", value: $store.inputs.balance, prefix: "$", width: 120)
                    NumField(label: "Interest rate", value: $store.inputs.rate, suffix: "%", width: 70)
                }
                GridRow {
                    NumField(label: "Years left", value: $store.inputs.yearsLeft, width: 70)
                    NumField(label: "Compare over", value: $store.inputs.horizonYears, suffix: "yrs", width: 70)
                }
            }
            HStack {
                Text("Extra each month")
                Slider(value: $store.inputs.extra, in: 0...3000, step: 25)
                TextField("", value: $store.inputs.extra, format: .currency(code: "USD").precision(.fractionLength(0)))
                    .textFieldStyle(.roundedBorder).frame(width: 100).multilineTextAlignment(.trailing)
            }
            Text("Monthly payment (principal and interest): \(money(store.inputs.payment, cents: true)). Every path spends the same dollars each month; when a loan is paid off, its payment keeps going into that path's savings.")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct PathToggles: View {
    @EnvironmentObject var store: Store
    var body: some View {
        Card {
            Text("Paths to compare").font(.headline)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 200), spacing: 8)], alignment: .leading, spacing: 8) {
                ForEach(PathID.allCases) { p in
                    Button { store.toggle(p) } label: {
                        HStack(spacing: 6) {
                            Image(systemName: store.isOn(p) ? "checkmark.square.fill" : "square").foregroundStyle(store.isOn(p) ? p.color : .secondary)
                            Text("\(p.letter). \(p.name)").lineLimit(1)
                            Spacer(minLength: 0)
                        }.contentShape(Rectangle())
                    }
                    .buttonStyle(.plain).help(p.blurb)
                }
            }
        }
    }
}

struct NetWorthChart: View {
    let comparison: Comparison
    var marker: Int? = nil
    var body: some View {
        Chart {
            ForEach(comparison.results) { r in
                ForEach(r.points) { pt in
                    LineMark(x: .value("Year", pt.year), y: .value("Net worth", pt.netWorth))
                        .foregroundStyle(by: .value("Path", "\(r.path.letter). \(r.path.name)"))
                        .interpolationMethod(.monotone)
                }
            }
            if let marker { RuleMark(x: .value("Year", marker)).foregroundStyle(.secondary).lineStyle(StrokeStyle(dash: [4, 4])) }
        }
        .chartForegroundStyleScale(domain: comparison.results.map { "\($0.path.letter). \($0.path.name)" },
                                   range: comparison.results.map { $0.path.color })
        .chartYAxis { AxisMarks { v in AxisGridLine(); AxisValueLabel { if let d = v.as(Double.self) { Text(short(d)) } } } }
        .chartXAxisLabel("Years from now")
        .frame(height: 320)
    }
}

func short(_ x: Double) -> String {
    let a = abs(x)
    if a >= 1_000_000 { return String(format: "$%.1fM", x / 1_000_000) }
    if a >= 1_000 { return String(format: "$%.0fK", x / 1_000) }
    return money(x)
}

struct CompareView: View {
    @EnvironmentObject var store: Store
    @Binding var page: Page?

    var body: some View {
        let c = store.comparison
        let i = store.inputs
        PageScroll(maxWidth: 1150) {
            PageHeader(title: "Compare paths", subtitle: "Same mortgage, same extra dollars, same end date. Net worth = loan paid down + savings \(i.afterTax ? "after tax" : "before tax") - other debts.")
            HStack(alignment: .top, spacing: 14) {
                MortgageInputs().frame(maxWidth: .infinity)
                PathToggles().frame(maxWidth: .infinity)
            }
            Card {
                Text(c.headline).font(.title3.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
                if let b = c.breakEvenText { Text(b).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
                if !c.results.isEmpty { NetWorthChart(comparison: c).padding(.top, 6) }
                Text("Home value is the same on every path, so it is left out. Home equity is counted but is hard to reach in an emergency.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            scorecard(c)
            tradeoffs(c)
            if store.isOn(.iul) { iulQuestions }
            Stewardship(Verses.debt, note: "Even good debt is a yoke to plan out of. Weigh the guaranteed return of paying it down against what else the dollar could do.")
            Disclaimer()
        }
    }

    func scorecard(_ c: Comparison) -> some View {
        Card {
            HStack {
                Text("Scorecard").font(.headline)
                Spacer()
                Text("Range = market return 3 points lower / higher").font(.caption).foregroundStyle(.secondary)
            }
            Grid(alignment: .leading, horizontalSpacing: 14, verticalSpacing: 8) {
                GridRow {
                    ForEach(["Path", "Net worth at end", "Worst / best", "Mortgage-free", "Interest saved", "Reach it: yr 1", "yr 5", "yr 10", "Guaranteed"], id: \.self) {
                        Text($0).font(.caption.bold()).foregroundStyle(.secondary)
                    }
                }
                Divider()
                ForEach(c.ranked) { r in
                    GridRow {
                        HStack(spacing: 6) {
                            Circle().fill(r.path.color).frame(width: 10, height: 10)
                            Text("\(r.path.letter). \(r.path.name)").fontWeight(r.path == c.ranked.first?.path ? .bold : .regular)
                        }
                        Text(money(r.end)).monospacedDigit().bold()
                        Text(r.low == r.high ? "same" : "\(short(r.low)) - \(short(r.high))").monospacedDigit().foregroundStyle(.secondary)
                        Text(r.payoffMonth.map { "\(dateAfter(months: $0))" } ?? "after \(Int(c.inputs.horizonYears)) yrs").monospacedDigit()
                        Text(money(max(0, c.baselineInterest - r.mortgageInterest))).monospacedDigit()
                        Text(short(r.liquid(year: 1))).monospacedDigit()
                        Text(short(r.liquid(year: 5))).monospacedDigit()
                        Text(short(r.liquid(year: 10))).monospacedDigit()
                        let houseFirst = [PathID.extraPrincipal, .debtFirst, .biweekly].contains(r.path)
                        Image(systemName: houseFirst ? "shield.lefthalf.filled" : r.path.guaranteed ? "checkmark.shield.fill" : "waveform.path.ecg")
                            .foregroundStyle(r.path.guaranteed ? .green : .orange)
                            .help(houseFirst ? "Interest saved is guaranteed; money invested after payoff depends on the market" : r.path.guaranteed ? "Rate is guaranteed or backed by the government/FDIC (variable rates can still change)" : "Depends on the market")
                    }
                }
            }
            Text("\"Reach it\" is money you could get in an emergency: savings after taxes and surrender charges or penalties. Money paid into the house does not count until you sell or borrow.")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }

    func tradeoffs(_ c: Comparison) -> some View {
        Card {
            Text("What you give up with each path").font(.headline)
            ForEach(c.ranked) { r in
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: r.path.symbol).foregroundStyle(r.path.color).frame(width: 22)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(r.path.name).bold()
                        Text(r.path.blurb + " " + tradeoff(r.path)).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    func tradeoff(_ p: PathID) -> String {
        switch p {
        case .extraPrincipal: return "Gives up: easy access. Extra principal is locked in the house until you sell or borrow. Gets: a guaranteed, tax-free return equal to the loan rate."
        case .indexFund: return "Gives up: certainty. Markets can fall 30-50% in a bad year. Gets: the highest long-run growth and money you can sell any day."
        case .myga: return "Gives up: access during the term (surrender charge) and growth above the fixed rate. Gains taxed as income when withdrawn."
        case .iul: return "Gives up: a big share of early premiums to charges, and caps limit good years. Gets: a 0% floor, a death benefit and tax-free policy loans if kept in force. Ask for the guaranteed column."
        case .split: return "A middle road: some guaranteed return from the house, some growth and access from the fund."
        case .treasury: return "Gives up: growth above the yield. Gets: U.S. government safety, no state tax."
        case .ibond: return "Gives up: access in year 1 and 3 months of interest if cashed before 5 years. Gets: inflation protection."
        case .hysa: return "Gives up: growth (the rate moves with the Fed and is taxed each year). Gets: instant access and FDIC insurance. Best home for the emergency fund."
        case .biweekly: return "Free if you just pay 1/12 extra each month; avoid paid biweekly programs."
        case .cd: return "Gives up: access (early-withdrawal penalty). Gets: a locked rate for the term."
        case .debtFirst: return "Every dollar on a 20% card is a guaranteed 20% return. Freed-up payments roll into the next debt, then the mortgage."
        case .moneyMarket: return "Like savings, sometimes with checks or a debit card; funds are not FDIC insured."
        case .tbill: return "Short-term government safety, federal tax only; the rate resets at each rollover."
        }
    }

    var iulQuestions: some View {
        Card {
            Label("Questions to ask before buying an IUL", systemImage: "questionmark.bubble.fill").font(.headline)
            ForEach(["What are the current cap and participation rate, and what are the guaranteed minimums?",
                     "What are all the policy charges each year (cost of insurance, premium load, admin), in dollars?",
                     "Show me the illustration at the guaranteed rates, not just the current ones.",
                     "What happens if caps drop by 2-3 points after a few years?",
                     "What is the surrender charge each year, and when does it end?",
                     "What is the policy loan rate, and what happens if the policy lapses with a loan on it?"], id: \.self) { q in
                Label(q, systemImage: "circle.fill").labelStyle(BulletStyle())
            }
            Text("Model the general product (indexed universal life), not any one company's brand. Charges here are an illustrative single percent; turn on the stress test in Rates & assumptions.")
                .font(.caption).foregroundStyle(.secondary)
        }
    }
}

struct BulletStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text("•").foregroundStyle(.secondary)
            configuration.title.fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - What-if timeline

struct TimelineView: View {
    @EnvironmentObject var store: Store
    @State private var year = 10.0

    var body: some View {
        let c = store.comparison
        let h = max(1, Int(store.inputs.horizonYears))
        let y = min(Int(year), h)
        let rows = c.results.sorted { $0.at(year: y).netWorth > $1.at(year: y).netWorth }
        PageScroll(maxWidth: 1100) {
            PageHeader(title: "What-if timeline", subtitle: "Slide to any year and see where each path stands. Same math as the comparison, just a different view.")
            Card {
                HStack {
                    Text("Year").font(.headline)
                    Slider(value: $year, in: 1...Double(h), step: 1)
                    Text("\(y)").font(.title2.bold().monospacedDigit()).frame(width: 44)
                }
                HStack {
                    ForEach([1, 5, 10, 20, 30].filter { $0 <= h }, id: \.self) { v in
                        Button("Year \(v)") { year = Double(v) }.buttonStyle(.bordered)
                    }
                }
                if !c.results.isEmpty { NetWorthChart(comparison: c, marker: y) }
            }
            Card {
                Text("At year \(y) (\(dateAfter(months: y * 12)))").font(.headline)
                Chart(rows) { r in
                    BarMark(x: .value("Net worth", r.at(year: y).netWorth), y: .value("Path", "\(r.path.letter). \(r.path.name)"))
                        .foregroundStyle(r.path.color)
                        .annotation(position: .trailing) { Text(short(r.at(year: y).netWorth)).font(.caption.monospacedDigit()) }
                }
                .chartXAxis { AxisMarks { v in AxisGridLine(); AxisValueLabel { if let d = v.as(Double.self) { Text(short(d)) } } } }
                .frame(height: CGFloat(max(1, rows.count)) * 34 + 30)

                Grid(alignment: .leading, horizontalSpacing: 18, verticalSpacing: 6) {
                    GridRow {
                        ForEach(["Path", "Loan paid down", "Savings", "Other debt", "Can reach now", "Mortgage"], id: \.self) { Text($0).font(.caption.bold()).foregroundStyle(.secondary) }
                    }
                    ForEach(rows) { r in
                        let p = r.at(year: y)
                        GridRow {
                            Text("\(r.path.letter). \(r.path.name)")
                            Text(money(p.homeEquity)).monospacedDigit()
                            Text(money(p.savings)).monospacedDigit()
                            Text(money(p.otherDebt)).monospacedDigit()
                            Text(money(p.liquid)).monospacedDigit()
                            Text(r.payoffMonth.map { $0 <= y * 12 ? "Paid off" : "Paying" } ?? "Paying").foregroundStyle(r.payoffMonth.map { $0 <= y * 12 } == true ? .green : .secondary)
                        }
                    }
                }
            }
            Stewardship(Verses.diligent, note: "Steady, patient saving beats a hasty grab. Look at the long line, not one year.")
            Disclaimer()
        }
    }
}

// MARK: - Next-dollar ladder

struct Ladder {
    struct Step: Identifiable {
        let id: Int
        let title: String
        let detail: String
        let done: Bool
        let startMonth: Int?
        let months: Int?
        let target: Page
    }
    let steps: [Step]
    let leftForCompare: Double
    let monthly: Double

    init(_ i: Inputs) {
        var s: [Step] = []
        var t = 0
        var avail = i.extra
        monthly = i.extra
        func monthsFor(_ need: Double) -> Int? { need <= 0 ? 0 : (avail > 0 ? Int((need / avail).rounded(.up)) : nil) }

        // 1. Starter emergency fund
        let need1 = max(0, i.starterGoal - i.emergencySaved)
        let m1 = monthsFor(need1)
        s.append(Step(id: 1, title: "Small emergency fund", detail: need1 <= 0 ? "You have \(money(i.emergencySaved)) saved. Goal \(money(i.starterGoal)) reached." : "Save \(money(need1)) more to reach \(money(i.starterGoal)).",
                      done: need1 <= 0, startMonth: t, months: m1, target: .ladder))
        t += m1 ?? 0

        // 2. 401(k) match
        let gap = i.matchGapMonthly
        s.append(Step(id: 2, title: "Get the full 401(k) match", detail: gap <= 0 ? "You already get the full employer match (free money)." : "Raise your 401(k) by \(money(gap)) a month to get the full match. That money comes out of the extra from here on.",
                      done: gap <= 0, startMonth: t, months: gap <= 0 ? 0 : nil, target: .ladder))
        avail -= max(0, gap)

        // 3. Bad debt
        let bad = i.debts.filter { i.grade($0) == .bad && $0.balance > 0 }
        let plan = Engine.debtPlan(bad, extra: max(0, avail), order: i.debtOrder)
        let badTotal = bad.map(\.balance).reduce(0, +)
        s.append(Step(id: 3, title: "Pay off high-interest debt", detail: bad.isEmpty ? "No bad debt in your debt check." : "\(bad.count) debt\(bad.count == 1 ? "" : "s"), \(money(badTotal)) total, \(i.debtOrder == .avalanche ? "highest rate" : "smallest balance") first. Interest along the way: \(money(plan.interest)).",
                      done: bad.isEmpty, startMonth: t, months: plan.months, target: .debts))
        t += plan.months ?? 0
        avail += bad.map(\.minPayment).reduce(0, +)   // freed minimums roll forward

        // 4. Full emergency fund
        let goal = i.emergencyMonths * i.essentialMonthly
        let have = max(i.emergencySaved, need1 > 0 ? i.starterGoal : i.emergencySaved)
        let need4 = max(0, goal - have)
        let m4 = monthsFor(need4)
        s.append(Step(id: 4, title: "Full emergency fund in high-yield savings", detail: "\(Int(i.emergencyMonths)) months of living costs = \(money(goal)). \(need4 <= 0 ? "Done." : "Save \(money(need4)) more" + (bad.isEmpty ? "." : " (with the freed-up debt payments, \(money(avail)) a month)."))",
                      done: need4 <= 0, startMonth: t, months: m4, target: .ladder))
        t += m4 ?? 0

        // 5. HSA / Roth
        let hr = i.hsaRothEligible && !i.hsaRothDone ? i.hsaRothMonthlyGoal : 0
        s.append(Step(id: 5, title: "HSA and Roth IRA", detail: !i.hsaRothEligible ? "Not eligible (skip)." : i.hsaRothDone ? "Already funding them." : "Put \(money(hr)) a month into an HSA (needs a high-deductible plan) and/or a Roth IRA. 2027 limits: HSA $4,500 self / $9,000 family, IRA $7,500.",
                      done: hr <= 0, startMonth: t, months: hr <= 0 ? 0 : nil, target: .ladder))
        avail -= hr

        // 6. Comparison
        leftForCompare = max(0, avail)
        s.append(Step(id: 6, title: "Extra principal vs investing", detail: "About \(money(leftForCompare)) a month left for the side-by-side comparison. Gray-zone debt like a 5-8% mortgage is decided here.",
                      done: false, startMonth: t, months: nil, target: .compare))
        steps = s
    }

    var nextStep: Step? { steps.first { !$0.done } }
    var nextStepTitle: String { nextStep.map { "Step \($0.id)" } ?? "All done" }
}

struct LadderView: View {
    @EnvironmentObject var store: Store
    @Binding var page: Page?

    var body: some View {
        let i = store.inputs
        let ladder = Ladder(i)
        PageScroll {
            PageHeader(title: "Next-dollar ladder", subtitle: "A common order to check before the comparison, with your own numbers. Not advice; change any step to fit your family.")
            Card {
                HStack(spacing: 20) {
                    NumField(label: "Monthly extra", value: $store.inputs.extra, prefix: "$", width: 90)
                    if i.surplus > 0 { Button("Use cash flow surplus (\(money(i.surplus)))") { store.inputs.extra = i.surplus.rounded() } }
                }
                Grid(alignment: .leading, horizontalSpacing: 28, verticalSpacing: 8) {
                    GridRow {
                        NumField(label: "Emergency fund saved now", value: $store.inputs.emergencySaved, prefix: "$")
                        NumField(label: "Small emergency fund goal", value: $store.inputs.starterGoal, prefix: "$")
                    }
                    GridRow {
                        NumField(label: "Full fund: months of costs", value: $store.inputs.emergencyMonths, width: 60, help: "3 to 6 months is common")
                        NumField(label: "401(k) needed for full match", value: $store.inputs.matchGapMonthly, prefix: "$", suffix: "/mo", width: 80, help: "0 if you already get the full match")
                    }
                    GridRow {
                        Toggle("Eligible for HSA or Roth IRA", isOn: $store.inputs.hsaRothEligible)
                        NumField(label: "HSA/Roth monthly goal", value: $store.inputs.hsaRothMonthlyGoal, prefix: "$", width: 80)
                    }
                    GridRow {
                        Toggle("Already funding HSA/Roth", isOn: $store.inputs.hsaRothDone)
                        Text("Living costs used: \(money(i.essentialMonthly))/mo from Cash flow").font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            if let next = ladder.nextStep {
                Card {
                    Label("Your next dollar goes to step \(next.id): \(next.title.lowercased())", systemImage: "arrow.right.circle.fill").font(.title3.bold()).foregroundStyle(.blue)
                }
            }
            ForEach(ladder.steps) { s in
                Button { page = s.target } label: {
                    HStack(alignment: .top, spacing: 14) {
                        ZStack {
                            Circle().fill(s.done ? Color.green : (s.id == ladder.nextStep?.id ? Color.blue : Color.secondary.opacity(0.25))).frame(width: 34, height: 34)
                            if s.done { Image(systemName: "checkmark").foregroundStyle(.white).bold() } else { Text("\(s.id)").bold().foregroundStyle(.white) }
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            Text(s.title).font(.headline)
                            Text(s.detail).foregroundStyle(.secondary).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            if !s.done, let m = s.months, m > 0, let st = s.startMonth {
                                Text("about \(duration(months: m))").bold()
                                Text("done by \(dateAfter(months: st + m))").font(.caption).foregroundStyle(.secondary)
                            } else if !s.done && s.id != 6 && s.months == nil && (s.id == 1 || s.id == 3 || s.id == 4) {
                                Text("needs more monthly money").font(.caption).foregroundStyle(.red)
                            } else if !s.done, s.id == 2 || s.id == 5 {
                                Text("ongoing").font(.caption).foregroundStyle(.secondary)
                            } else if s.id == 6, let st = s.startMonth {
                                Text("from \(dateAfter(months: st))").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(14).contentShape(Rectangle())
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .controlBackgroundColor)))
                }.buttonStyle(.plain)
            }
            Stewardship([Verses.ant, Verses.saving], note: "Store up in summer like the ant: a small fund first, then a full one, before chasing returns.")
            Disclaimer()
        }
    }
}

// MARK: - Rates & assumptions

struct AssumptionsView: View {
    @EnvironmentObject var store: Store
    @State private var confirmReset = false

    var body: some View {
        PageScroll {
            PageHeader(title: "Rates & assumptions", subtitle: "Defaults come from web sources dated 2026-12-03 to 2026-12-17 (see ../Research.md). Rates change; recheck before deciding.")
            HStack(alignment: .top, spacing: 14) {
                VStack(spacing: 14) {
                    Card {
                        Text("Index fund").font(.headline)
                        NumField(label: "Expected yearly return", value: $store.inputs.indexReturn, suffix: "%", width: 70)
                        NumField(label: "Expense ratio", value: $store.inputs.expenseRatio, suffix: "%", width: 70)
                        Toggle("Held in a Roth/IRA (no tax on growth)", isOn: $store.inputs.indexInRoth)
                        Text("Path A invests here after the house is paid off; the split and debt-first paths use it too.").font(.caption).foregroundStyle(.secondary)
                    }
                    Card {
                        Text("Fixed annuity (MYGA)").font(.headline)
                        NumField(label: "Guaranteed rate", value: $store.inputs.mygaRate, suffix: "%", width: 70, help: "Top 5-year rate 6.30% on 2026-12-17")
                        NumField(label: "Term", value: $store.inputs.mygaTerm, suffix: "yrs", width: 70)
                        NumField(label: "Surrender charge, year 1", value: $store.inputs.mygaSurrender, suffix: "%", width: 70)
                    }
                    Card {
                        Text("IUL (illustrative)").font(.headline)
                        NumField(label: "Assumed index price return", value: $store.inputs.iulIndexReturn, suffix: "%", width: 70, help: "Price return only, no dividends")
                        NumField(label: "Cap", value: $store.inputs.iulCap, suffix: "%", width: 70)
                        NumField(label: "Floor", value: $store.inputs.iulFloor, suffix: "%", width: 70)
                        NumField(label: "Participation", value: $store.inputs.iulParticipation, suffix: "%", width: 70)
                        NumField(label: "Policy charges per year", value: $store.inputs.iulCharge, suffix: "%", width: 70, help: "Of account value; a simple stand-in for cost of insurance and fees")
                        NumField(label: "Premium load", value: $store.inputs.iulPremiumLoad, suffix: "%", width: 70)
                        NumField(label: "Surrender period", value: $store.inputs.iulSurrenderYears, suffix: "yrs", width: 70)
                        Toggle("Stress test: caps drop", isOn: $store.inputs.iulStress)
                        if store.inputs.iulStress {
                            NumField(label: "Cap drops by", value: $store.inputs.iulCapDrop, suffix: "pts", width: 70)
                            NumField(label: "Starting in year", value: $store.inputs.iulCapDropYear, width: 70)
                        }
                    }
                }
                VStack(spacing: 14) {
                    Card {
                        Text("Safe savings rates").font(.headline)
                        NumField(label: "10-year Treasury (2026-12-11)", value: $store.inputs.treasuryYield, suffix: "%", width: 70)
                        NumField(label: "I bond composite (Nov 2026)", value: $store.inputs.ibondRate, suffix: "%", width: 70)
                        NumField(label: "High-yield savings APY (2026-12-09)", value: $store.inputs.hysaAPY, suffix: "%", width: 70)
                        NumField(label: "5-year CD APY (2026-12-15)", value: $store.inputs.cdAPY, suffix: "%", width: 70)
                        NumField(label: "Money market APY (2026-12-16)", value: $store.inputs.moneyMarketAPY, suffix: "%", width: 70)
                        NumField(label: "26-week T-bill (2026-11-30)", value: $store.inputs.tbillRate, suffix: "%", width: 70)
                        NumField(label: "Variable rates fall by", value: $store.inputs.variableRateDrop, suffix: "pts", width: 70, help: "Savings, money market and T-bills after year 2; CDs after year 5; Treasuries after year 10")
                    }
                    Card {
                        Text("Split path").font(.headline)
                        NumField(label: "Share to extra principal", value: $store.inputs.splitToPrincipal, suffix: "%", width: 70)
                    }
                    Card {
                        Text("Taxes").font(.headline)
                        Toggle("Show after-tax results", isOn: $store.inputs.afterTax)
                        NumField(label: "Federal income tax bracket", value: $store.inputs.taxOrdinary, suffix: "%", width: 70)
                        NumField(label: "State income tax (Florida: 0)", value: $store.inputs.taxState, suffix: "%", width: 70)
                        NumField(label: "Long-term capital gains", value: $store.inputs.taxCapGains, suffix: "%", width: 70)
                        Text("Savings, CDs and money market are taxed every year; Treasuries and T-bills federal only; I bonds and MYGA when cashed; index fund gains at the end; IUL assumed tax-free through policy loans. Mortgage interest deduction is ignored (most families take the standard deduction).")
                            .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                    Card {
                        Text("Reset").font(.headline)
                        Button("Reset every number to the defaults", role: .destructive) { confirmReset = true }
                    }
                }
            }
            Disclaimer()
        }
        .confirmationDialog("Reset all your numbers, debts, income and expenses to the sample defaults?", isPresented: $confirmReset) {
            Button("Reset everything", role: .destructive) { store.resetAll() }
        }
    }
}
