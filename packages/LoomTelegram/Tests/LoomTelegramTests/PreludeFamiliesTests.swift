import Foundation
import XCTest
@testable import LoomTelegram
import LoomCompiler
import LoomCore

final class PreludeFamiliesTests: XCTestCase {
    private var bundle: LoomPreludeBundle? { LoomPreludeBundle(LoomPrelude.telegram) }

    func testEveryFamilyIndexMatchesWhatTheParserDeclares() throws {
        guard let bundle else { throw XCTSkip("the prelude is not split in this tree") }
        XCTAssertFalse(bundle.families.isEmpty)
        for family in bundle.families {
            let declared = Set(LoomPreludeNames.declared(in: family.text))
            let names = LoomPreludeComponents.parse(family.text, docs: nil).map(\.name)
            XCTAssertEqual(Set(names).subtracting(declared), [], family.name)
            XCTAssertNoThrow(try LoomCompiler.PreparedPrelude(LoomPreludeBundle(core: bundle.core, families: [family]).text), family.name)
        }
    }

    func testTheCoreNeedsNoFamilyAndEveryContractIsDeclaredOnce() throws {
        guard let bundle else { throw XCTSkip("the prelude is not split in this tree") }
        let prepared = try LoomCompiler.PreparedPrelude(LoomPrelude.telegram)
        XCTAssertEqual(prepared.families(referencing: [""]).map(\.name), [])
        var owners: [String: String] = [:]
        for (name, text) in [("core", bundle.core)] + bundle.families.map({ ($0.name, $0.text) }) {
            for declared in LoomPreludeNames.declared(in: text) {
                XCTAssertNil(owners.updateValue(name, forKey: declared), "\(declared) is declared in \(owners[declared] ?? "") and \(name)")
            }
        }
        XCTAssertEqual(Set(LoomSkinContracts.all.keys.map(LoomSkinContracts.component)).subtracting(owners.keys), [])
    }

    func testChangesOfATextAreMadeInOnePassAndLeaveTheRestAlone() {
        XCTAssertEqual(LoomTelegramResources.normalized("a\r\nb\rc\n\r\n\u{1F600}"), "a\nb\rc\n\n\u{1F600}")
        XCTAssertEqual(LoomTelegramResources.replacing([("a", "b"), ("b", "ca")], in: "ab\u{E9}aa"), "bca\u{E9}bb")
        XCTAssertEqual(LoomTelegramResources.replacing([("aa", "")], in: "aaab"), "ab")
        XCTAssertEqual(LoomTelegramResources.replacing([("", "b")], in: "a"), "a")
        let bars = LoomPrelude.expand("{{barFadeColors}} {{barFadeStops}} {{other}}\n\n")
        XCTAssertEqual(bars, "\(LoomPrelude.barFadeColors) \(LoomPrelude.barFadeStops) {{other}}\n")
        XCTAssertFalse(LoomPrelude.telegram.contains("{{bar"))
    }

    func testTheSizesOfASkinReplaceTheOnesOfThePrelude() {
        XCTAssertEqual(LoomPrelude.styled(tokens: [:]), LoomPrelude.telegram)
        XCTAssertEqual(LoomPrelude.styled(tokens: ["pageInset": 20, "tooltipGap": 4]), LoomPrelude.telegram)
        let tokens = ["density": 125, "rowInset": 9, "infoInset": 12, "tooltipGap": 7]
        let before = LoomPrelude.telegram.split(separator: "\n"), after = LoomPrelude.styled(tokens: tokens).split(separator: "\n")
        let changed = zip(before, after).filter { $0 != $1 }.map { "\($1)" }
        XCTAssertEqual(before.count, after.count)
        for line in ["let pageInset = 25", "let rowInset = 9", "let infoInset = 12", "let tooltipGap = 7", "let listRowHeight = 50"] {
            XCTAssertEqual(changed.filter { $0 == line }.count, 1, line)
        }
        XCTAssertEqual(changed.count, LoomPrelude.tokenDefaults.count + 2)
    }

    func testExampleKeysDistinguishQuotedCallsAndCapitalizedLibraries() {
        let vocabulary = LoomScreenExampleVocabulary(components: ["Text"], libraries: ["Demo"])
        let line = #"Text("Demo.skip()").transition("softGrow").onTap { Demo.run() }"#
        XCTAssertEqual(LoomScreenExamples.uses(in: line, vocabulary: vocabulary).map(\.key), ["Text", ".transition", ".transition:softGrow", "Demo.run"])
    }

    func testExamplesOfAFolderKeepTheirLinesWithWindowsLineEnds() throws {
        let vocabulary = LoomScreenExampleVocabulary(components: ["Text", "Card"], libraries: [])
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("loom-examples-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data("// Card()\r\nCard {\r\n    Text(\"a\")\r\n}\r\n".utf8).write(to: folder.appendingPathComponent("demo.loom"))
        let file = try LoomScreenExamples.build(folder: folder, target: "Demo", vocabulary: vocabulary)
        XCTAssertEqual(file.lines, ["Card {", "Text(\"a\")"])
        XCTAssertEqual(file.uses["Card"]?.shown, [[0, 2, 0, 1]])
        XCTAssertEqual(file.uses["Text"]?.shown, [[0, 3, 1, 1]])
    }

    func testAScreenOutsideTheFamiliesCompilesWithTheCoreOnly() throws {
        guard bundle != nil else { throw XCTSkip("the prelude is not split in this tree") }
        let prepared = try LoomCompiler.PreparedPrelude(LoomPrelude.telegram)
        XCTAssertEqual(prepared.families(referencing: ["SettingsScreen { Label(text: \"x\") }"]).map(\.name), [])
        XCTAssertEqual(prepared.families(referencing: ["GiftTransferHeaderRibbon(h: [:])"]).map(\.name), ["stars"])
        XCTAssertNoThrow(try LoomCompiler.compile("SettingsScreen { Label(text: \"x\") }", prelude: prepared))
    }
}
