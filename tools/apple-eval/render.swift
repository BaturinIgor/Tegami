// Renders letters/*.txt into letter-like images: a clean scan and a rough "phone photo" (tilted, shaded, JPEG).
// swift render.swift <letters dir> <out dir>
import AppKit
import CoreText

let args = CommandLine.arguments
let inDir = URL(fileURLWithPath: args[1]), outDir = URL(fileURLWithPath: args[2])
try? FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)

func page(_ text: String) -> CGImage {
    let w = 1240, h = 1754
    let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.setFillColor(.white); ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
    let lines = text.components(separatedBy: "\n")
    let body = NSMutableAttributedString()
    for (i, line) in lines.enumerated() {
        let isTitle = i == 0
        let font = NSFont(name: isTitle ? "HiraMinProN-W6" : "HiraMinProN-W3", size: isTitle ? 40 : 27)!
        let style = NSMutableParagraphStyle(); style.lineSpacing = 9
        if isTitle { style.alignment = .center; style.paragraphSpacing = 24 }
        body.append(NSAttributedString(string: line + "\n", attributes: [.font: font, .paragraphStyle: style, .foregroundColor: NSColor.black]))
    }
    let frame = CTFramesetterCreateFrame(CTFramesetterCreateWithAttributedString(body), CFRange(),
                                         CGPath(rect: CGRect(x: 110, y: 90, width: w - 220, height: h - 200), transform: nil), nil)
    CTFrameDraw(frame, ctx)
    return ctx.makeImage()!
}

func photo(_ img: CGImage) -> CGImage {
    let w = 1500, h = 2000
    let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.setFillColor(CGColor(red: 0.45, green: 0.38, blue: 0.3, alpha: 1)); ctx.fill(CGRect(x: 0, y: 0, width: w, height: h)) // table
    ctx.translateBy(x: CGFloat(w) / 2, y: CGFloat(h) / 2); ctx.rotate(by: 0.04)
    ctx.draw(img, in: CGRect(x: -620, y: -877, width: 1240, height: 1754))
    ctx.rotate(by: -0.04); ctx.translateBy(x: -CGFloat(w) / 2, y: -CGFloat(h) / 2)
    let shade = CGGradient(colorsSpace: nil, colors: [CGColor(gray: 0, alpha: 0.28), CGColor(gray: 0, alpha: 0)] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(shade, start: CGPoint(x: w, y: 0), end: CGPoint(x: w / 3, y: h / 2), options: [])
    return ctx.makeImage()!
}

func save(_ img: CGImage, _ url: URL, jpeg: Bool) {
    let rep = NSBitmapImageRep(cgImage: img)
    let data = jpeg ? rep.representation(using: .jpeg, properties: [.compressionFactor: 0.55])! : rep.representation(using: .png, properties: [:])!
    try! data.write(to: url)
}

for file in try FileManager.default.contentsOfDirectory(at: inDir, includingPropertiesForKeys: nil) where file.pathExtension == "txt" {
    let name = file.deletingPathExtension().lastPathComponent
    let clean = page(try String(contentsOf: file, encoding: .utf8))
    save(clean, outDir.appendingPathComponent("\(name)__scan.png"), jpeg: false)
    save(photo(clean), outDir.appendingPathComponent("\(name)__photo.jpg"), jpeg: true)
}
print("rendered to", outDir.path)
