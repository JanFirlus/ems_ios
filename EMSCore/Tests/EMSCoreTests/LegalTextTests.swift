import XCTest
@testable import EMSCore

/// Prüft die mitgelieferten Rechtstexte (Legal/*.md im Repo).
final class LegalTextTests: XCTestCase {
    private let folder = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Legal")

    private func text(_ name: String) throws -> String {
        try String(contentsOf: folder.appendingPathComponent(name + ".md"), encoding: .utf8)
    }

    func testAllTextsAreCompleteAndReadable() throws {
        for name in ["impressum", "datenschutz", "nutzungsbedingungen", "sicherheit", "lizenzen", "support"] {
            let md = try text(name)
            for placeholder in ["⟨", "TODO", "____", "Entwurf zur Freigabe", "Freigabehinweis", "Vor Freigabe", "nicht veröffentlichen"] {
                XCTAssertFalse(md.contains(placeholder), "\(name): Platzhalter \(placeholder)")
            }
            let blocks = HelpMarkdown.parse(md)
            XCTAssertTrue(blocks.contains { if case .heading = $0 { return true } else { return false } }, name)
            for block in blocks {
                if case .table = block { XCTFail("\(name): Tabelle passt nicht auf schmale iPhones") }
                if case .paragraph(let p) = block { XCTAssertFalse(p.contains("\\"), "\(name): \(p)") }
            }
        }
    }

    func testImprintHasAddressAndContact() throws {
        let md = try text("impressum")
        for part in ["§ 5 DDG", "Jan Niklas Firlus", "38539 Müden (Aller)", "info@webservice-firlus.de", "+49 1523 1383872"] {
            XCTAssertTrue(md.contains(part), part)
        }
    }
}
