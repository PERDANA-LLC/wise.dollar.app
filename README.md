# Wise Dollar for Mac

The native macOS app (SwiftUI) of Wise Dollar. The web app is at https://github.com/PERDANA-LLC/wise.dollar.

Build and open (needs Xcode or the Command Line Tools, and git; the build script fetches the Wise Dollar lessons from the public repo PERDANA-LLC/wise.dollar):

```bash
./build-app.sh
open "build/Wise Dollar.app"
```

The app also has **Money notes**: all 85 of Thomas's money video summary notes (MoneyNotes/ in the web repo), searchable, each linked to the lessons that use it; lessons 9 to 17 list the notes behind them.

---


A native macOS app (SwiftUI) for Wise Dollar version 1, built 2026-12-18 at Thomas's request from ../Concept.md. Education and scenario planning only, not financial advice.

What it does:
- Home: "Should your extra $___ a month go to the house or somewhere else?", the headline answer, break-even return, debt-free countdown with milestones (PMI, 25/50/75%, other debts gone, house paid off), and quick tiles.
- Compare paths: mortgage inputs, 13 version-1 paths (A extra principal, B index fund, C MYGA, D IUL, E split, G Treasuries, G I bonds, H high-yield savings, I biweekly, M CDs, N high-interest debt first, Q money market, R T-bills), net worth chart, scorecard (end net worth, worst/best at market return -/+3 points, mortgage-free date, interest saved, money you can reach in years 1/5/10, guaranteed), trade-offs, IUL "questions to ask".
- What-if timeline: slider to any year, bar chart and table per path.
- Next-dollar ladder: emergency fund, 401(k) match, bad debt, full emergency fund, HSA/Roth, then the comparison, with months and dates for each step.
- Cash flow and budget: income and expenses (any frequency), surplus, 50/30/20 / zero-based / give-save-live, sinking funds, 12-month forecast with three-paycheck months, "send my surplus", plan vs actual from a bank CSV (stays on the Mac).
- Debt check: good / gray / bad by rate and purpose (cutoffs editable), avalanche or snowball payoff plan.
- Find your extra $: PMI removal (80%/78% dates), insurance, property tax appeal, car/student loan refinance, balance transfer, cash-back card; add the total to the monthly extra.
- Rates & assumptions: every rate, tax and IUL setting, with source dates from ../Research.md.
- Learn: the 17 lessons in ../Lessons with quizzes (1-8 from the Personal Finance webinar, 9-17 from Thomas's money notes, added 2026-12-18) (progress saved on the Mac).
- Stewardship mode (KJV) toggle: verse cards on each page (verses as checked in Concept.md).

Fair-comparison rules (Concept.md section 5): every path spends the same dollars each month (mortgage payment + other debt minimums + extra); when a loan is paid off, its payment keeps going into that path's savings; same end date; after-tax by default; home value left out because it is the same on every path.

Check the math: `.build/release/WiseDollar --check` prints the Concept.md worked example (payment $1,995.91, payoff in 247 months, $151,521 interest saved, biweekly 285 months). Matches within monthly-compounding rounding.

Not in v0.1 yet: one-page plan PDF, credit builder and repair, historical S&P replay, Monte Carlo, version 2 paths (HELOC, refinance/recast, 401(k)/Roth, HSA, real estate, 529).

## Build and run (this Mac)

```bash
./build-app.sh
open "build/Wise Dollar.app"
```

Same method as ../../wise.ai/app: Swift Package Manager with the macOS 26.x SDK from Command Line Tools (no Xcode). Ad-hoc signed only. Your numbers are saved in the app's preferences on this Mac.

Source: Sources/WiseDollar/ (App.swift navigation, Model.swift inputs and saving, Engine.swift the math, DecideViews.swift Home/Compare/Timeline/Ladder/Settings, MoneyViews.swift Cash flow/Debt check/Find extra, Lessons.swift and MarkdownView.swift lessons, Common.swift shared pieces, Check.swift self-check).

Screenshots: screenshots/home.png, screenshots/compare.png.
