import Foundation

/// Hilfe-Kontexte der App-Tabs, gleiche Routen wie im Web.
public enum HelpContext {
    public static let overview = "energyflow"
    public static let charging = "charging"
    public static let heating = "heating"
    public static let devices = "devices"
    public static let assistant = "assistant"
    public static let account = "account"
}

public extension HelpIndex {
    /// Ohne die Hilfeseite zu [context]; leere Abschnitte entfallen.
    func hiding(context: String?) -> HelpIndex {
        guard let context, let id = contexts[context] else { return self }
        let kept = sections.map { HelpSection(title: $0.title, pages: $0.pages.filter { $0.id != id }) }
        return HelpIndex(sections: kept.filter { !$0.pages.isEmpty }, contexts: contexts.filter { $0.value != id })
    }
}

/// Kleiner Markdown-Leser für die Hilfeseiten, gleicher Umfang wie das Web (help.js):
/// Überschriften, Absätze, Listen, Tabellen, Hinweise (>), Code.
public enum HelpMarkdown {
    public indirect enum Block: Equatable, Sendable {
        case heading(level: Int, text: String)
        case paragraph(String)
        case list(ordered: Bool, items: [String])
        case table(header: [String], rows: [[String]])
        case note([Block])
        case code(String)
    }

    public enum Span: Equatable, Sendable {
        case plain(String)
        case bold(String)
        case italic(String)
        case inlineCode(String)
        /// target = Hilfeseiten-ID (help:) oder https-URL
        case link(text: String, target: String)

        public var helpId: String? {
            if case .link(_, let target) = self, target.hasPrefix("help:") { return String(target.dropFirst(5)) }
            return nil
        }
    }

    private static func regex(_ p: String) -> NSRegularExpression { try! NSRegularExpression(pattern: p) }
    private static let tableSep = regex(#"^\s*\|?\s*:?-{3,}:?\s*(\|\s*:?-{3,}:?\s*)*\|?\s*$"#)
    private static let heading = regex(#"^(#{1,4})\s+(.*)$"#)
    private static let bullet = regex(#"^[-*]\s+(.*)$"#)
    private static let numbered = regex(#"^\d+\.\s+(.*)$"#)

    /// Ganzer String passt; liefert die Gruppen (0 = alles).
    private static func match(_ re: NSRegularExpression, _ s: String) -> [String]? {
        let ns = s as NSString
        guard let m = re.firstMatch(in: s, range: NSRange(location: 0, length: ns.length)),
              m.range.location == 0, m.range.length == ns.length else { return nil }
        return (0..<m.numberOfRanges).map { i in
            let r = m.range(at: i)
            return r.location == NSNotFound ? "" : ns.substring(with: r)
        }
    }

    private static func row(_ line: String) -> [String] {
        var s = line.trimmed
        if s.hasPrefix("|") { s.removeFirst() }
        if s.hasSuffix("|") { s.removeLast() }
        return s.components(separatedBy: "|").map(\.trimmed)
    }

    public static func parse(_ markdown: String) -> [Block] {
        let lines = markdown.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
        var out: [Block] = []
        var para: [String] = []
        func flush() {
            // "\" am Zeilenende = harter Umbruch (Anschrift im Impressum), sonst Leerzeichen
            var text = ""
            for (n, line) in para.enumerated() {
                let last = n == para.count - 1
                if line.hasSuffix("\\") {
                    text += String(line.dropLast()) + (last ? "" : "\n")
                } else {
                    text += line + (last ? "" : " ")
                }
            }
            if !para.isEmpty { out.append(.paragraph(text)) }
            para.removeAll()
        }
        var i = 0
        while i < lines.count {
            let t = lines[i].trimmed
            if t.hasPrefix("```") {
                flush()
                var code: [String] = []
                i += 1
                while i < lines.count && !lines[i].trimmed.hasPrefix("```") {
                    code.append(lines[i])
                    i += 1
                }
                i += 1
                out.append(.code(code.joined(separator: "\n")))
            } else if t.isEmpty {
                flush()
                i += 1
            } else if let m = match(heading, t) {
                flush()
                out.append(.heading(level: min(max(m[1].count, 2), 4), text: m[2]))
                i += 1
            } else if t.hasPrefix("|") && i + 1 < lines.count && match(tableSep, lines[i + 1]) != nil {
                flush()
                let head = row(t)
                i += 2
                var rows: [[String]] = []
                while i < lines.count && lines[i].trimmed.hasPrefix("|") {
                    rows.append(row(lines[i]))
                    i += 1
                }
                out.append(.table(header: head, rows: rows))
            } else if t.hasPrefix(">") {
                flush()
                var quote: [String] = []
                while i < lines.count && lines[i].trimmed.hasPrefix(">") {
                    quote.append(lines[i].trimmed.removingPrefix(">").removingPrefix(" "))
                    i += 1
                }
                out.append(.note(parse(quote.joined(separator: "\n"))))
            } else if match(bullet, t) != nil || match(numbered, t) != nil {
                flush()
                let ordered = match(bullet, t) == nil
                let re = ordered ? numbered : bullet
                var items: [String] = []
                while i < lines.count {
                    let l = lines[i]
                    if let m = match(re, l.trimmed) {
                        items.append(m[1])
                    } else if l.nonBlank != nil && l.hasPrefix("  ") && !items.isEmpty {
                        items[items.count - 1] += " " + l.trimmed
                    } else {
                        break
                    }
                    i += 1
                }
                out.append(.list(ordered: ordered, items: items))
            } else {
                para.append(t)
                i += 1
            }
        }
        flush()
        return out
    }

    private static let inlineToken = regex(#"`([^`]+)`|\[([^\]]+)\]\(([^)\s]+)\)|\*\*([^*]+)\*\*|(?<![*\w])\*([^*\s][^*]*?)\*(?!\w)"#)

    /// Inline-Formatierung; Links auf [hidden] Hilfeseiten und andere Ziele werden zu Text.
    public static func spans(_ text: String, hidden: [String] = []) -> [Span] {
        var out: [Span] = []
        let ns = text as NSString
        var pos = 0
        func plain(_ s: String) {
            if s.isEmpty { return }
            if case .plain(let last)? = out.last {
                out[out.count - 1] = .plain(last + s)
            } else {
                out.append(.plain(s))
            }
        }
        func group(_ m: NSTextCheckingResult, _ i: Int) -> String {
            let r = m.range(at: i)
            return r.location == NSNotFound ? "" : ns.substring(with: r)
        }
        for m in inlineToken.matches(in: text, range: NSRange(location: 0, length: ns.length)) {
            plain(ns.substring(with: NSRange(location: pos, length: m.range.location - pos)))
            if !group(m, 1).isEmpty {
                out.append(.inlineCode(group(m, 1)))
            } else if !group(m, 2).isEmpty {
                let target = group(m, 3)
                let id = target.hasPrefix("help:") ? String(target.dropFirst(5)) : nil
                let ok = (id != nil && !hidden.contains(id!)) || target.hasPrefix("https://") || target.hasPrefix("http://")
                if ok { out.append(.link(text: group(m, 2), target: target)) } else { plain(group(m, 2)) }
            } else if !group(m, 4).isEmpty {
                out.append(.bold(group(m, 4)))
            } else if !group(m, 5).isEmpty {
                out.append(.italic(group(m, 5)))
            }
            pos = m.range.location + m.range.length
        }
        plain(ns.substring(from: pos))
        return out
    }
}
