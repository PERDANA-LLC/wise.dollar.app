import SwiftUI

struct Card<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 8) { content }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .controlBackgroundColor)))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.primary.opacity(0.08)))
    }
}

struct Chip: View {
    let text: String
    var color: Color = .accentColor
    var body: some View {
        Text(text).font(.caption.bold())
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(Capsule().fill(color.opacity(0.15)))
            .foregroundStyle(color)
    }
}

struct PageHeader: View {
    let title: String
    var subtitle: String = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.largeTitle.bold())
            if !subtitle.isEmpty { Text(subtitle).font(.title3).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
        }
    }
}

struct Stat: View {
    let label: String
    let value: String
    var color: Color = .primary
    var note: String = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.title2.bold().monospacedDigit()).foregroundStyle(color)
            if !note.isEmpty { Text(note).font(.caption2).foregroundStyle(.secondary) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 10).fill(color == .primary ? Color.primary.opacity(0.04) : color.opacity(0.08)))
    }
}

/// A labeled number box. Commits when you press Return or leave the box.
struct NumField: View {
    let label: String
    @Binding var value: Double
    var prefix: String = ""
    var suffix: String = ""
    var width: CGFloat = 110
    var help: String = ""
    var body: some View {
        HStack(spacing: 6) {
            Text(label).lineLimit(1).fixedSize().help(help)
            Spacer(minLength: 8)
            if !prefix.isEmpty { Text(prefix).foregroundStyle(.secondary) }
            TextField("", value: $value, format: .number.precision(.fractionLength(0...2)))
                .textFieldStyle(.roundedBorder).multilineTextAlignment(.trailing).frame(width: width)
            if !suffix.isEmpty { Text(suffix).foregroundStyle(.secondary).frame(minWidth: 22, alignment: .leading) }
        }
    }
}

struct VerseCard: View {
    let verses: [Verse]
    var note: String = ""
    init(_ v: Verse, note: String = "") { verses = [v]; self.note = note }
    init(_ v: [Verse], note: String = "") { verses = v; self.note = note }
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "book.closed.fill").foregroundStyle(.brown).font(.title3)
            VStack(alignment: .leading, spacing: 6) {
                ForEach(verses, id: \.ref) { v in
                    (Text("\u{201C}\(v.text)\u{201D} ").italic() + Text(v.ref + " (KJV)").bold()).fixedSize(horizontal: false, vertical: true)
                }
                if !note.isEmpty { Text("Steward's note: " + note).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.brown.opacity(0.08)))
    }
}

/// Shows a verse card only when stewardship mode is on.
struct Stewardship: View {
    @EnvironmentObject var store: Store
    let verses: [Verse]
    var note: String = ""
    init(_ v: Verse, note: String = "") { verses = [v]; self.note = note }
    init(_ v: [Verse], note: String = "") { verses = v; self.note = note }
    var body: some View {
        if store.inputs.stewardship { VerseCard(verses, note: note) }
    }
}

struct Disclaimer: View {
    var body: some View {
        Text("Education and scenario planning only, not financial, tax or legal advice. Rates are from December 2026 web sources (see Rates & assumptions); recheck before deciding.")
            .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
    }
}

struct PageScroll<Content: View>: View {
    var maxWidth: CGFloat = 1000
    @ViewBuilder var content: Content
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) { content }
                .padding(28)
                .frame(maxWidth: maxWidth, alignment: .leading)
        }
    }
}
