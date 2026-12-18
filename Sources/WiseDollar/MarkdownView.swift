import SwiftUI

/// A small block-level Markdown renderer: headings, paragraphs, bullet and
/// numbered lists, quotes and tables. Inline styling (bold, links, code) uses
/// SwiftUI's built-in inline Markdown support.
struct MarkdownView: View {
    let text: String

    enum Block: Identifiable {
        case heading(Int, String)
        case paragraph(String)
        case bullet(Int, String)
        case numbered(String, String)
        case quote(String)
        case table([[String]])

        var id: String {
            switch self {
            case .heading(let l, let s): return "h\(l)\(s)"
            case .paragraph(let s): return "p\(s)"
            case .bullet(let l, let s): return "b\(l)\(s)"
            case .numbered(let n, let s): return "n\(n)\(s)"
            case .quote(let s): return "q\(s)"
            case .table(let r): return "t\(r.flatMap { $0 }.joined())"
            }
        }
    }

    static func blocks(_ text: String) -> [Block] {
        var out: [Block] = []
        var para: [String] = []
        var table: [[String]] = []
        func flushPara() { if !para.isEmpty { out.append(.paragraph(para.joined(separator: " "))); para = [] } }
        func flushTable() { if !table.isEmpty { out.append(.table(table)); table = [] } }

        for raw in text.components(separatedBy: "\n") {
            let line = raw.trimmingCharacters(in: .whitespaces)
            let indent = raw.prefix(while: { $0 == " " }).count / 2
            if line.hasPrefix("|") {
                flushPara()
                var cells = line.split(separator: "|", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespaces) }
                if cells.first == "" { cells.removeFirst() }
                if cells.last == "" { cells.removeLast() }
                if cells.allSatisfy({ $0.allSatisfy { "-: ".contains($0) } }) { continue }
                table.append(cells)
                continue
            }
            flushTable()
            if line.isEmpty { flushPara(); continue }
            if let m = line.firstMatch(of: /^(#{1,6})\s+(.*)$/) {
                flushPara(); out.append(.heading(m.1.count, String(m.2)))
            } else if let m = line.firstMatch(of: /^[-*]\s+(.*)$/) {
                flushPara(); out.append(.bullet(indent, String(m.1)))
            } else if let m = line.firstMatch(of: /^(\d+)\.\s+(.*)$/) {
                flushPara(); out.append(.numbered(String(m.1), String(m.2)))
            } else if let m = line.firstMatch(of: /^>\s?(.*)$/) {
                flushPara(); out.append(.quote(String(m.1)))
            } else {
                para.append(line)
            }
        }
        flushPara(); flushTable()
        return out
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(Self.blocks(text).enumerated()), id: \.offset) { _, block in
                view(for: block)
            }
        }
        .textSelection(.enabled)
    }

    @ViewBuilder
    func view(for block: Block) -> some View {
        switch block {
        case .heading(let level, let s):
            Inline(s).font(level <= 2 ? .title2.bold() : level == 3 ? .title3.bold() : .headline)
                .padding(.top, level <= 3 ? 8 : 4)
        case .paragraph(let s):
            Inline(s).fixedSize(horizontal: false, vertical: true)
        case .bullet(let indent, let s):
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(indent > 0 ? "◦" : "•").foregroundStyle(.secondary)
                Inline(s).fixedSize(horizontal: false, vertical: true)
            }
            .padding(.leading, CGFloat(indent) * 18 + 4)
        case .numbered(let n, let s):
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("\(n).").monospacedDigit().foregroundStyle(.secondary).frame(minWidth: 18, alignment: .trailing)
                Inline(s).fixedSize(horizontal: false, vertical: true)
            }
            .padding(.leading, 4)
        case .quote(let s):
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 2).fill(Color.accentColor).frame(width: 3)
                Inline(s).italic().fixedSize(horizontal: false, vertical: true)
            }
        case .table(let rows):
            TableBlock(rows: rows)
        }
    }
}

struct Inline: View {
    let s: String
    init(_ s: String) { self.s = s }
    var body: some View {
        if let a = try? AttributedString(markdown: s, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)) {
            Text(a)
        } else {
            Text(s)
        }
    }
}

struct TableBlock: View {
    let rows: [[String]]
    var body: some View {
        let cols = rows.map(\.count).max() ?? 0
        Grid(alignment: .topLeading, horizontalSpacing: 0, verticalSpacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.offset) { r, row in
                GridRow {
                    ForEach(0..<cols, id: \.self) { c in
                        Inline(c < row.count ? row[c] : "")
                            .font(r == 0 ? .callout.bold() : .callout)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .topLeading)
                            .padding(8)
                            .background(r == 0 ? Color.accentColor.opacity(0.12) : (r % 2 == 0 ? Color.primary.opacity(0.03) : .clear))
                    }
                }
                if r < rows.count - 1 { Divider() }
            }
        }
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.primary.opacity(0.12)))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}
