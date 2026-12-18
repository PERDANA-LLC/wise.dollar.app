import Foundation

/// `WiseDollar --check` prints the Concept.md worked example (pre-tax, no fees, no other debts) and exits.
enum SelfCheck {
    static func runIfAsked() {
        guard CommandLine.arguments.contains("--check") else { return }
        var i = Inputs()
        i.debts = []; i.afterTax = false; i.expenseRatio = 0
        i.enabledPaths = PathID.allCases.map(\.rawValue)
        let c = Engine.compare(i)
        print(String(format: "Payment: %.2f (expect 1995.91)", i.payment))
        let a = c.result(.extraPrincipal)!
        print("A payoff month: \(a.payoffMonth ?? -1) (expect 247); interest saved: \(Int(c.baselineInterest - a.mortgageInterest)) (expect ~151521); end: \(Int(a.end - i.balance)) savings (expect ~361800)")
        for p in [PathID.indexFund, .myga, .hysa, .treasury, .ibond, .iul, .split, .cd, .moneyMarket, .tbill, .debtFirst] {
            let r = c.result(p)!
            print("\(p.name): savings \(Int(r.at(year: 30).savings)), net \(Int(r.end))")
        }
        let b = c.result(.biweekly)!
        print("Biweekly payoff month: \(b.payoffMonth ?? -1) (expect ~285), interest saved \(Int(c.baselineInterest - b.mortgageInterest)) (expect ~102000)")
        print("Break-even: \(c.breakEven ?? -1)")
        exit(0)
    }
}
