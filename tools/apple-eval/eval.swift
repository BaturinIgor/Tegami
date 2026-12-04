// Compares Apple's models on test letters. Builds with the app's own AppleExplainer.swift and Explanation.swift:
//   ./run.sh <images dir> [engines] [languages]
// Prints a score table and writes every explanation as JSON next to it.
import CoreGraphics
import Foundation
import ImageIO

/// deadline: the accepted dates, empty when the answer must have none. allowed: amounts that may appear besides the required ones.
struct Expected: Decodable { var urgency: [String]; var deadline: [String]; var amounts: [Int]; var phone: String; var allowed: [Int]? }

@main struct Eval {
    static func main() async throws {
        let args = CommandLine.arguments
        let imagesDir = URL(fileURLWithPath: args[1])
        let engines = args.count > 2 ? args[2].split(separator: ",").compactMap { AppleEngine(rawValue: String($0)) } : AppleEngine.allCases
        let languages = args.count > 3 ? args[3].split(separator: ",").map(String.init) : ["en", "vi"]
        let names = ["en": "English", "vi": "Vietnamese (Tiếng Việt)", "ne": "Nepali (नेपाली)", "ru": "Russian (Русский)",
                     "zh-Hans": "Chinese (Simplified)", "id": "Indonesian", "ko": "Korean (한국어)", "pt-BR": "Portuguese (Brazil)"]
        let here = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        let expected = try JSONDecoder().decode([String: Expected].self, from: Data(contentsOf: here.appendingPathComponent("letters/expected.json")))
        let outDir = imagesDir.appendingPathComponent("results")
        try? FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)

        let files = try FileManager.default.contentsOfDirectory(at: imagesDir, includingPropertiesForKeys: nil)
            .filter { ["png", "jpg", "jpeg", "heic"].contains($0.pathExtension.lowercased()) }.sorted { $0.path < $1.path }

        let useFacts = ProcessInfo.processInfo.environment["FACTS"] != "0"
        let tag = useFacts ? "" : "__nofacts"
        print("engine\tlang\tletter\tsec\turgency\tdeadline\tamounts\tphone\tinvented\tnote")
        for engine in engines {
            if let reason = AppleExplainer.availability(engine) { print("\(engine.rawValue)\tunavailable: \(reason)"); continue }
            for lang in languages {
                for file in files {
                    let name = file.deletingPathExtension().lastPathComponent
                    let key = String(name.split(separator: "_", maxSplits: 0).first.map { _ in name.components(separatedBy: "__")[0] } ?? name)
                    guard let src = CGImageSourceCreateWithURL(file as CFURL, nil), let image = CGImageSourceCreateImageAtIndex(src, 0, nil) else { continue }
                    do {
                        let r = try await AppleExplainer.explain(images: [image], engine: engine, languageName: names[lang] ?? lang,
                                                                 languageCode: lang, today: "2026-12-04", useFacts: useFacts)
                        let e = r.explanation
                        let data = try JSONEncoder.pretty.encode(e)
                        try data.write(to: outDir.appendingPathComponent("\(name)__\(engine.rawValue)__\(lang)\(tag).json"))
                        if let ocr = r.ocrText { try? ocr.write(to: outDir.appendingPathComponent("\(name)__ocr.txt"), atomically: true, encoding: .utf8) }
                        var cols = [String]()
                        if let x = expected[key] {
                            cols.append(x.urgency.contains(e.urgency.rawValue) ? "ok" : "✗ \(e.urgency.rawValue)")
                            cols.append(x.deadline.isEmpty ? (e.deadline.date == nil ? "ok" : "✗ \(e.deadline.date!)")
                                        : (x.deadline.contains(e.deadline.date ?? "") ? "ok" : "✗ \(e.deadline.date ?? "-")"))
                            let got = Set(e.amounts.map(\.yen))
                            let missing = x.amounts.filter { !got.contains($0) }
                            cols.append(missing.isEmpty ? "ok" : "✗ missing \(missing)")
                            cols.append(x.phone.isEmpty ? "-" : (e.contact.phone == x.phone ? "ok" : "✗ \(e.contact.phone ?? "-")"))
                            let invented = got.filter { yen in !x.amounts.contains(yen) && !(x.allowed ?? []).contains(yen) }
                            cols.append(invented.isEmpty ? "ok" : "✗ \(invented.sorted())")
                        } else { cols = ["?", "?", "?", "?", "?"] }
                        print("\(engine.rawValue)\t\(lang)\t\(name)\t\(String(format: "%.0f", r.seconds))\t\(cols.joined(separator: "\t"))\t")
                    } catch {
                        print("\(engine.rawValue)\t\(lang)\t\(name)\t-\t\t\t\t\t\tERROR \(error)")
                    }
                }
            }
        }
        print("JSON in \(outDir.path)")
    }
}

extension JSONEncoder {
    static let pretty: JSONEncoder = {
        let e = JSONEncoder(); e.outputFormatting = [.prettyPrinted, .withoutEscapingSlashes, .sortedKeys]; e.keyEncodingStrategy = .convertToSnakeCase; return e
    }()
}
