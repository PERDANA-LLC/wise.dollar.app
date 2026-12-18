import Foundation
import SwiftUI

// MARK: - The comparison paths in version 1 ("Decide")

enum PathID: String, CaseIterable, Codable, Identifiable {
    case extraPrincipal = "A", indexFund = "B", myga = "C", iul = "D", split = "E"
    case treasury = "G", ibond = "G2", hysa = "H", biweekly = "I", cd = "M"
    case debtFirst = "N", moneyMarket = "Q", tbill = "R"

    var id: String { rawValue }
    static let defaultOn: [PathID] = [.extraPrincipal, .indexFund, .myga, .iul, .split, .hysa, .ibond, .debtFirst]

    var letter: String { rawValue == "G2" ? "G" : rawValue }
    var name: String {
        switch self {
        case .extraPrincipal: return "Pay extra principal"
        case .indexFund: return "Index fund"
        case .myga: return "Fixed annuity (MYGA)"
        case .iul: return "IUL (MPI-style)"
        case .split: return "Split"
        case .treasury: return "Treasury notes"
        case .ibond: return "I bonds"
        case .hysa: return "High-yield savings"
        case .biweekly: return "Biweekly payments"
        case .cd: return "CDs"
        case .debtFirst: return "High-interest debt first"
        case .moneyMarket: return "Money market"
        case .tbill: return "Treasury bills"
        }
    }
    var blurb: String {
        switch self {
        case .extraPrincipal: return "Extra goes to the mortgage. After payoff, the whole old payment plus the extra is invested."
        case .indexFund: return "Extra is invested every month in a broad stock index fund."
        case .myga: return "Extra is saved at a guaranteed annuity rate. Surrender charge if taken early."
        case .iul: return "Extra is paid as premium into an indexed universal life policy (cap, floor, charges)."
        case .split: return "Part of the extra goes to principal, the rest to the index fund."
        case .treasury: return "Extra buys Treasury notes, rolled over. No state tax."
        case .ibond: return "Extra buys Series I bonds ($10,000 a year limit; any more goes to high-yield savings)."
        case .hysa: return "Extra is saved in an online high-yield savings account."
        case .biweekly: return "Half the payment every two weeks (same as 1/12 of a payment extra each month)."
        case .cd: return "Extra is saved in CDs and rolled over."
        case .debtFirst: return "Extra pays off other debts first (from the debt check), then the mortgage."
        case .moneyMarket: return "Extra is saved in a money market account."
        case .tbill: return "Extra buys T-bills, rolled over at each maturity. Federal tax only."
        }
    }
    var guaranteed: Bool {
        switch self {
        case .indexFund, .iul, .split: return false
        default: return true
        }
    }
    var color: Color {
        switch self {
        case .extraPrincipal: return .green
        case .indexFund: return .blue
        case .myga: return .brown
        case .iul: return .purple
        case .split: return .teal
        case .treasury: return .indigo
        case .ibond: return .mint
        case .hysa: return .cyan
        case .biweekly: return Color(red: 0.4, green: 0.6, blue: 0.2)
        case .cd: return .orange
        case .debtFirst: return .red
        case .moneyMarket: return .pink
        case .tbill: return .gray
        }
    }
    var symbol: String {
        switch self {
        case .extraPrincipal: return "house.fill"
        case .indexFund: return "chart.line.uptrend.xyaxis"
        case .myga: return "lock.shield"
        case .iul: return "umbrella.fill"
        case .split: return "circle.lefthalf.filled"
        case .treasury: return "building.columns"
        case .ibond: return "flag.fill"
        case .hysa: return "banknote"
        case .biweekly: return "calendar"
        case .cd: return "clock.badge.checkmark"
        case .debtFirst: return "creditcard.trianglebadge.exclamationmark"
        case .moneyMarket: return "dollarsign.circle"
        case .tbill: return "doc.text"
        }
    }
}

// MARK: - Results

struct YearPoint: Identifiable {
    var id: Int { year }
    let year: Int
    let netWorth: Double
    let homeEquity: Double
    let savings: Double
    let otherDebt: Double
    let liquid: Double
}

struct PathResult: Identifiable {
    var id: PathID { path }
    let path: PathID
    let points: [YearPoint]          // year 0 ... horizon
    let payoffMonth: Int?            // mortgage paid off (month from now)
    let debtsFreeMonth: Int?         // other debts gone
    let mortgageInterest: Double
    let otherInterest: Double
    var low: Double = 0
    var high: Double = 0
    var end: Double { points.last?.netWorth ?? 0 }
    func at(year: Int) -> YearPoint { points[min(max(0, year), points.count - 1)] }
    func liquid(year: Int) -> Double { at(year: year).liquid }
}

struct Comparison {
    let inputs: Inputs
    let results: [PathResult]
    let baselineInterest: Double
    let baselinePayoffMonth: Int?
    let breakEven: Double?
    func result(_ p: PathID) -> PathResult? { results.first { $0.path == p } }
    var ranked: [PathResult] { results.sorted { $0.end > $1.end } }
}

// MARK: - Engine (all math is monthly; see ../Concept.md section 5)

enum Engine {
    static func payment(balance: Double, monthlyRate r: Double, months n: Int) -> Double {
        guard balance > 0, n > 0 else { return 0 }
        if r == 0 { return balance / Double(n) }
        return balance * r / (1 - pow(1 + r, -Double(n)))
    }
    static func monthly(_ annualPct: Double) -> Double { pow(1 + annualPct / 100, 1.0 / 12) - 1 }

    /// A savings vehicle: deposits, monthly growth, yearly tax or tax when cashed out.
    struct Account {
        enum Tax { case none, yearly(Double), atEnd(Double) }
        var value = 0.0
        var contributions = 0.0
        var yearGain = 0.0
        var tax: Tax = .none
        var load = 0.0                     // IUL premium load (fraction)
        var monthlyCharge = 0.0            // IUL charges (fraction of value per month)
        var rate: (Int) -> Double          // monthly rate for a given year (0-based)
        var penalty: (Int, Account) -> Double = { _, _ in 0 }   // cost to reach the money in year y

        mutating func deposit(_ x: Double) {
            guard x > 0 else { return }
            value += x * (1 - load); contributions += x
        }
        mutating func grow(year: Int) {
            value -= value * monthlyCharge
            let g = value * rate(year)
            value += g; yearGain += g
        }
        mutating func yearEnd() {
            if case .yearly(let t) = tax { value -= max(0, yearGain) * t }
            yearGain = 0
        }
        func net(afterTax: Bool) -> Double {
            guard afterTax else { return value }
            if case .atEnd(let t) = tax { return value - max(0, value - contributions) * t }
            return value
        }
        func reachable(year: Int, afterTax: Bool) -> Double { max(0, net(afterTax: afterTax) - penalty(year, self)) }
    }

    static func makeAccount(_ p: PathID, _ i: Inputs, indexReturn: Double, iulIndexReturn: Double) -> Account {
        let ord = (i.taxOrdinary + i.taxState) / 100
        let fed = i.taxOrdinary / 100
        let drop = i.variableRateDrop
        func variable(_ apy: Double, after year: Int) -> (Int) -> Double {
            let a = monthly(apy), b = monthly(max(0, apy - drop))
            return { y in y >= year ? b : a }
        }
        switch p {
        case .indexFund, .extraPrincipal, .split, .debtFirst, .biweekly:
            let m = monthly(indexReturn - i.expenseRatio)
            return Account(tax: i.indexInRoth ? .none : .atEnd((i.taxCapGains + i.taxState) / 100), rate: { _ in m })
        case .myga:
            let m = monthly(i.mygaRate)
            let term = max(1, i.mygaTerm), sc = i.mygaSurrender / 100
            return Account(tax: .atEnd(ord), rate: { _ in m },
                           penalty: { y, a in
                               let left = max(0, term - Double(y)) / term
                               return a.value * sc * left })
        case .iul:
            let cap = i.iulCap, floor = i.iulFloor, part = i.iulParticipation / 100
            let stress = i.iulStress, drop = i.iulCapDrop, dropYear = Int(i.iulCapDropYear)
            let charge = i.iulCharge / 100 / 12
            let years = max(1, i.iulSurrenderYears)
            return Account(tax: .none, load: i.iulPremiumLoad / 100, monthlyCharge: charge,
                           rate: { y in
                               let c = stress && y >= dropYear ? max(floor, cap - drop) : cap
                               let credit = min(c, max(floor, part * iulIndexReturn))
                               return monthly(credit) },
                           penalty: { y, a in
                               let left = max(0, years - Double(y)) / years
                               return min(a.value, a.contributions * 0.5 * left) })
        case .treasury:
            return Account(tax: .yearly(fed), rate: variable(i.treasuryYield, after: 10))
        case .ibond:
            let m = monthly(i.ibondRate)
            return Account(tax: .atEnd(fed), rate: { _ in m },
                           penalty: { y, a in
                               if y < 1 { return a.value }               // must hold 12 months
                               if y < 5 { return a.value * i.ibondRate / 100 / 4 }   // lose 3 months of interest
                               return 0 })
        case .hysa:
            return Account(tax: .yearly(ord), rate: variable(i.hysaAPY, after: 2))
        case .cd:
            return Account(tax: .yearly(ord), rate: variable(i.cdAPY, after: 5),
                           penalty: { _, a in a.value * i.cdAPY / 100 / 2 })   // about 6 months of interest
        case .moneyMarket:
            return Account(tax: .yearly(ord), rate: variable(i.moneyMarketAPY, after: 2))
        case .tbill:
            return Account(tax: .yearly(fed), rate: variable(i.tbillRate, after: 2))
        }
    }

    struct DebtState { var name: String; var balance: Double; var apr: Double; var min: Double }

    /// Runs one path month by month. Every path spends the same dollars each month:
    /// mortgage payment + other debt minimums + the extra. When a loan is paid off,
    /// its payment keeps going into that path's own savings (fair comparison rule).
    static func simulate(_ p: PathID, _ i: Inputs, indexReturn: Double? = nil, iulIndexReturn: Double? = nil) -> PathResult {
        let ir = indexReturn ?? i.indexReturn
        let iir = iulIndexReturn ?? i.iulIndexReturn
        let r = i.monthlyRate
        let M = i.payment
        var bal = i.balance
        var debts = i.debts.filter { $0.balance > 0 }.map { DebtState(name: $0.name, balance: $0.balance, apr: $0.apr, min: max($0.minPayment, 0)) }
        let extra = p == .biweekly ? M / 12 : i.extra
        let budget = M + debts.map(\.min).reduce(0, +) + extra

        var main = makeAccount(p, i, indexReturn: ir, iulIndexReturn: iir)
        var invest = makeAccount(.indexFund, i, indexReturn: ir, iulIndexReturn: iir)   // after-payoff / spillover money
        var spill = makeAccount(.hysa, i, indexReturn: ir, iulIndexReturn: iir)         // I bonds over the yearly limit
        if !i.afterTax { main.tax = .none; invest.tax = .none; spill.tax = .none }
        var ibondThisYear = 0.0
        var mortInterest = 0.0, otherInterest = 0.0
        var payoff: Int? = bal <= 0 ? 0 : nil
        var debtsFree: Int? = debts.isEmpty ? 0 : nil
        var points: [YearPoint] = []

        func record(_ year: Int) {
            let saved = main.net(afterTax: i.afterTax) + invest.net(afterTax: i.afterTax) + spill.net(afterTax: i.afterTax)
            let liquid = main.reachable(year: year, afterTax: i.afterTax) + invest.reachable(year: year, afterTax: i.afterTax) + spill.reachable(year: year, afterTax: i.afterTax)
            let equity = i.balance - bal
            let other = debts.map(\.balance).reduce(0, +)
            points.append(YearPoint(year: year, netWorth: equity + saved - other, homeEquity: equity,
                                    savings: saved, otherDebt: other, liquid: liquid))
        }
        record(0)

        func payPrincipal(_ x: Double) -> Double {
            let a = min(bal, x); bal -= a; return x - a
        }
        func payDebts(_ x: Double) -> Double {
            var left = x
            let order = debts.indices.filter { debts[$0].balance > 0.005 }.sorted {
                i.debtOrder == .avalanche ? debts[$0].apr > debts[$1].apr : debts[$0].balance < debts[$1].balance
            }
            for k in order where left > 0 {
                let a = min(debts[k].balance, left); debts[k].balance -= a; left -= a
            }
            return left
        }

        for m in 1...i.horizonMonths {
            let year = (m - 1) / 12
            var spent = 0.0
            if bal > 0 {
                let interest = bal * r
                let due = min(M, bal + interest)
                bal += interest - due; mortInterest += interest; spent += due
            }
            for k in debts.indices where debts[k].balance > 0 {
                let interest = debts[k].balance * debts[k].apr / 1200
                let due = min(debts[k].min, debts[k].balance + interest)
                debts[k].balance += interest - due; otherInterest += interest; spent += due
            }
            var left = max(0, budget - spent)

            switch p {
            case .extraPrincipal, .biweekly:
                left = payPrincipal(left); invest.deposit(left)
            case .debtFirst:
                left = payDebts(left); left = payPrincipal(left); invest.deposit(left)
            case .split:
                let toHouse = left * i.splitToPrincipal / 100
                let rest = payPrincipal(toHouse)
                invest.deposit(left - toHouse + rest)
            case .ibond:
                if m % 12 == 1 { ibondThisYear = 0 }
                let room = max(0, 10_000 - ibondThisYear)
                let a = min(room, left)
                main.deposit(a); ibondThisYear += a; spill.deposit(left - a)
            default:
                main.deposit(left)
            }

            main.grow(year: year); invest.grow(year: year); spill.grow(year: year)
            if bal < 0.005 { bal = 0; if payoff == nil { payoff = m } }
            if debtsFree == nil && debts.allSatisfy({ $0.balance < 0.005 }) { debtsFree = m }
            if m % 12 == 0 {
                main.yearEnd(); invest.yearEnd(); spill.yearEnd()
                record(m / 12)
            }
        }
        return PathResult(path: p, points: points, payoffMonth: payoff, debtsFreeMonth: debtsFree,
                          mortgageInterest: mortInterest, otherInterest: otherInterest)
    }

    static func compare(_ i: Inputs) -> Comparison {
        let paths = PathID.allCases.filter { i.enabledPaths.contains($0.rawValue) }
        let results = paths.map { p -> PathResult in
            var r = simulate(p, i)
            let lo = simulate(p, i, indexReturn: i.indexReturn - 3, iulIndexReturn: i.iulIndexReturn - 3).end
            let hi = simulate(p, i, indexReturn: i.indexReturn + 3, iulIndexReturn: i.iulIndexReturn + 3).end
            r.low = min(lo, hi, r.end); r.high = max(lo, hi, r.end)
            return r
        }
        let base = baseline(i)
        return Comparison(inputs: i, results: results, baselineInterest: base.interest,
                          baselinePayoffMonth: base.payoff, breakEven: breakEven(i))
    }

    /// Minimum payments only, over the same horizon.
    static func baseline(_ i: Inputs) -> (interest: Double, payoff: Int?) {
        var bal = i.balance, interest = 0.0, payoff: Int? = nil
        let M = i.payment
        for m in 1...i.horizonMonths where bal > 0 {
            let int = bal * i.monthlyRate
            bal += int - min(M, bal + int); interest += int
            if bal < 0.005 { payoff = m }
        }
        return (interest, payoff)
    }

    /// The yearly return the index fund needs (after fees) to tie with paying extra principal.
    static func breakEven(_ i: Inputs) -> Double? {
        func gap(_ x: Double) -> Double {
            simulate(.indexFund, i, indexReturn: x).end - simulate(.extraPrincipal, i, indexReturn: x).end
        }
        var lo = -2.0, hi = 25.0
        guard gap(lo) < 0, gap(hi) > 0 else { return nil }
        for _ in 0..<40 {
            let mid = (lo + hi) / 2
            if gap(mid) > 0 { hi = mid } else { lo = mid }
        }
        return (lo + hi) / 2 + i.expenseRatio
    }

    /// Mortgage payoff month with a given extra (used by PMI and countdown).
    static func months(toBalance target: Double, _ i: Inputs, extra: Double) -> Int? {
        var bal = i.balance
        if bal <= target { return 0 }
        let M = i.payment
        for m in 1...1200 {
            let int = bal * i.monthlyRate
            bal += int - min(M + extra, bal + int)
            if bal <= target + 0.005 { return m }
        }
        return nil
    }

    // MARK: Debt payoff (debt check)
    struct DebtPlan { let months: Int?; let interest: Double; let order: [(name: String, month: Int)] }

    static func debtPlan(_ debts: [Debt], extra: Double, order: DebtOrder) -> DebtPlan {
        var ds = debts.filter { $0.balance > 0 }.map { DebtState(name: $0.name, balance: $0.balance, apr: $0.apr, min: $0.minPayment) }
        guard !ds.isEmpty else { return DebtPlan(months: 0, interest: 0, order: []) }
        let budget = ds.map(\.min).reduce(0, +) + extra
        var interest = 0.0
        var done: [(String, Int)] = []
        for m in 1...600 {
            var spent = 0.0
            for k in ds.indices where ds[k].balance > 0 {
                let int = ds[k].balance * ds[k].apr / 1200
                let due = min(ds[k].min, ds[k].balance + int)
                ds[k].balance += int - due; interest += int; spent += due
            }
            var left = max(0, budget - spent)
            let idx = ds.indices.filter { ds[$0].balance > 0.005 }.sorted {
                order == .avalanche ? ds[$0].apr > ds[$1].apr : ds[$0].balance < ds[$1].balance
            }
            for k in idx where left > 0 {
                let a = min(ds[k].balance, left); ds[k].balance -= a; left -= a
            }
            for k in ds.indices where ds[k].balance < 0.005 && !done.contains(where: { $0.0 == ds[k].name }) {
                ds[k].balance = 0; done.append((ds[k].name, m))
            }
            if ds.allSatisfy({ $0.balance <= 0 }) { return DebtPlan(months: m, interest: interest, order: done.map { ($0.0, $0.1) }) }
        }
        return DebtPlan(months: nil, interest: interest, order: done.map { ($0.0, $0.1) })
    }
}

// MARK: - Debt check sorting

enum DebtGrade: String { case bad, gray, good
    var label: String { self == .bad ? "Bad debt: pay first" : self == .gray ? "Gray zone: compare" : "Good debt: fine to keep" }
    var color: Color { self == .bad ? .red : self == .gray ? .yellow : .green }
}

extension Inputs {
    func grade(_ d: Debt) -> DebtGrade { grade(apr: d.apr, purpose: d.purpose) }
    func grade(apr: Double, purpose: DebtPurpose) -> DebtGrade {
        let wasteful = purpose == .spending || purpose == .losesValue
        if apr > badCut { return .bad }
        if apr >= goodCut { return wasteful ? .bad : .gray }
        return wasteful ? .gray : .good
    }
    func reason(_ d: Debt) -> String {
        switch grade(d) {
        case .bad:
            return d.apr > badCut
                ? "At \(pct(d.apr)) it costs more than almost any safe saving earns. Every extra dollar here is a guaranteed \(pct(d.apr)) return."
                : "It paid for \(d.purpose == .spending ? "spending" : "something that loses value"), at a rate above \(pct(goodCut)). Plan it out fast."
        case .gray:
            return "Between \(pct(goodCut)) and \(pct(badCut)) (or cheap but for something that loses value). Run the side-by-side comparison to decide."
        case .good:
            return "Below \(pct(goodCut)) and it bought something that holds value or raises income. Extra money usually works harder elsewhere."
        }
    }
}

// MARK: - Formatting

func money(_ x: Double, cents: Bool = false) -> String {
    let f = NumberFormatter()
    f.numberStyle = .currency; f.currencyCode = "USD"
    f.maximumFractionDigits = cents ? 2 : 0; f.minimumFractionDigits = cents ? 2 : 0
    return f.string(from: NSNumber(value: x)) ?? "$\(Int(x))"
}
func pct(_ x: Double, digits: Int = 2) -> String {
    let s = String(format: "%.\(digits)f", x)
    var t = s
    if t.contains(".") { while t.hasSuffix("0") { t.removeLast() }; if t.hasSuffix(".") { t.removeLast() } }
    return t + "%"
}
func duration(months: Int) -> String {
    let y = months / 12, m = months % 12
    switch (y, m) {
    case (0, _): return "\(m) month\(m == 1 ? "" : "s")"
    case (_, 0): return "\(y) year\(y == 1 ? "" : "s")"
    default: return "\(y) yr \(m) mo"
    }
}
func dateAfter(months: Int) -> String {
    let d = Calendar.current.date(byAdding: .month, value: months, to: Date()) ?? Date()
    let f = DateFormatter(); f.dateFormat = "MMMM yyyy"
    return f.string(from: d)
}
