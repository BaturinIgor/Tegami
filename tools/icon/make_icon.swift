// Renders the app icon (light, dark, tinted) at 1024 px: a cream envelope with a vermilion hanko seal (手, from 手紙
// "tegami", letter) on deep indigo. Reads at 60 px: one big shape, one bright dot of colour.
// Usage: swift tools/icon/make_icon.swift <output dir>
import AppKit

func c(_ h: UInt32) -> NSColor {
    NSColor(srgbRed: CGFloat(h >> 16 & 255) / 255, green: CGFloat(h >> 8 & 255) / 255, blue: CGFloat(h & 255) / 255, alpha: 1)
}

struct Look { let bg, bg2, paper, fold, seal, mark: UInt32 }
let looks: [(String, Look)] = [
    ("icon-1024.png", Look(bg: 0x2E4A8C, bg2: 0x1E3366, paper: 0xFBF6EC, fold: 0xE6DCC8, seal: 0xD13D33, mark: 0xFFFFFF)),
    ("icon-1024-dark.png", Look(bg: 0x121A30, bg2: 0x0A0F1E, paper: 0xD9D3C6, fold: 0xB5AE9F, seal: 0xE0473C, mark: 0xFFFFFF)),
    ("icon-1024-tinted.png", Look(bg: 0x000000, bg2: 0x000000, paper: 0xFFFFFF, fold: 0xBDBDBD, seal: 0x6E6E6E, mark: 0xFFFFFF)),
]

func draw(_ k: Look) {
    let full = NSRect(x: 0, y: 0, width: 1024, height: 1024)
    NSGradient(starting: c(k.bg), ending: c(k.bg2))!.draw(in: full, angle: -90)

    // Envelope, slightly tilted.
    NSGraphicsContext.saveGraphicsState()
    let t = NSAffineTransform(); t.translateX(by: 512, yBy: 470); t.rotate(byDegrees: -6); t.concat()
    let w: CGFloat = 700, h: CGFloat = 470
    let body = NSRect(x: -w / 2, y: -h / 2, width: w, height: h)
    let shadow = NSShadow(); shadow.shadowColor = NSColor.black.withAlphaComponent(0.25)
    shadow.shadowOffset = NSSize(width: 0, height: -14); shadow.shadowBlurRadius = 30; shadow.set()
    c(k.paper).setFill(); NSBezierPath(roundedRect: body, xRadius: 36, yRadius: 36).fill()
    NSShadow().set()
    let flap = NSBezierPath()
    flap.move(to: NSPoint(x: -w / 2 + 24, y: h / 2 - 20))
    flap.line(to: NSPoint(x: 0, y: -30))
    flap.line(to: NSPoint(x: w / 2 - 24, y: h / 2 - 20))
    flap.lineWidth = 22; flap.lineJoinStyle = .round; flap.lineCapStyle = .round
    c(k.fold).setStroke(); flap.stroke()
    NSGraphicsContext.restoreGraphicsState()

    // Hanko seal over the flap tip.
    let center = NSPoint(x: 512 + 40, y: 400)
    let r: CGFloat = 175
    c(k.seal).setFill()
    NSBezierPath(ovalIn: NSRect(x: center.x - r, y: center.y - r, width: 2 * r, height: 2 * r)).fill()
    let ring = NSBezierPath(ovalIn: NSRect(x: center.x - r * 0.84, y: center.y - r * 0.84, width: 2 * r * 0.84, height: 2 * r * 0.84))
    ring.lineWidth = 14; c(k.mark).setStroke(); ring.stroke()
    let font = NSFont(name: "Hiragino Mincho ProN W6", size: 190) ?? NSFont.boldSystemFont(ofSize: 190)
    let text = NSAttributedString(string: "手", attributes: [.font: font, .foregroundColor: c(k.mark)])
    let size = text.size()
    text.draw(at: NSPoint(x: center.x - size.width / 2, y: center.y - size.height / 2 + 6))
}

let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."
for (name, look) in looks {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024, bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    draw(look)
    NSGraphicsContext.restoreGraphicsState()
    // App Store icons must be opaque: drop alpha.
    let cg = rep.cgImage!
    let ctx = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    ctx.draw(cg, in: CGRect(x: 0, y: 0, width: 1024, height: 1024))
    let opaque = NSBitmapImageRep(cgImage: ctx.makeImage()!)
    try! opaque.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(out)/\(name)"))
    print("wrote \(out)/\(name)")
}
