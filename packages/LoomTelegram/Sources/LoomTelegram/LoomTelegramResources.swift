import Foundation

enum LoomTelegramResources {
    static let bundle: Bundle = Bundle.main.resourceURL.flatMap { Bundle(url: $0.appendingPathComponent("LoomTelegram_LoomTelegram.bundle")) } ?? Bundle.module
    static let layoutResources = Bundle.main.executableURL?.lastPathComponent == "loomc-telegram"
        ? ProcessInfo.processInfo.environment["LOOM_LAYOUT_RESOURCES"].map { URL(fileURLWithPath: $0) } : nil
    static let source = layoutResources ?? URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Resources")
    static func candidates(_ name: String, _ ext: String, folder: String? = nil) -> [URL] {
        let bundled = bundle.url(forResource: name, withExtension: ext, subdirectory: folder).map { [$0] } ?? []
        #if !DEBUG
        if ["app", "appex"].contains(Bundle.main.bundleURL.pathExtension) { return bundled }
        #endif
        let written = [source.appendingPathComponent(folder ?? "").appendingPathComponent(name + "." + ext)]
        #if !DEBUG && !canImport(Darwin)
        if layoutResources == nil { return bundled + written }
        #endif
        return written + bundled
    }

    static func normalized(_ text: String) -> String {
        replacing([("\r\n", "\n")], in: text)
    }

    static func replacing(_ changes: [(old: String, new: String)], in text: String) -> String {
        let changes = changes.map { (old: Array($0.old.utf8), new: Array($0.new.utf8)) }.filter { !$0.old.isEmpty }
        guard !changes.isEmpty else { return text }
        let starts = (0 ... UInt8.max).map { byte in changes.contains { $0.old[0] == byte } }, bytes = Array(text.utf8)
        var result: [UInt8] = [], index = 0, copied = 0
        while index < bytes.count {
            if starts[Int(bytes[index])], let change = changes.first(where: { bytes[index...].starts(with: $0.old) }) {
                result += bytes[copied..<index]
                result += change.new
                index += change.old.count
                copied = index
            } else {
                index += 1
            }
        }
        return copied == 0 ? text : String(decoding: result + bytes[copied...], as: UTF8.self)
    }

    static func markdown(_ name: String) -> String? {
        if let url = bundle.url(forResource: name, withExtension: "md"), let text = try? String(contentsOf: url, encoding: .utf8) { return normalized(text) }
        return (try? String(contentsOf: source.appendingPathComponent(name + ".md"), encoding: .utf8)).map(normalized)
    }
}
