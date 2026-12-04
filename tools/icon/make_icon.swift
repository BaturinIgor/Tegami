// Renders the app icon (light, dark, tinted) at 1024 px: a Japanese notice (通知書, title and text lines) on deep
// indigo with a vermilion speech bubble and a white check: "a Japanese letter, understood". Chosen over the earlier
// envelope with a 手 seal because it says what the app does without a caption, even at 60 px.
// Usage: swift tools/icon/make_icon.swift <output dir>
import AppKit

func c(_ h: UInt32) -> NSColor {
    NSColor(srgbRed: CGFloat(h >> 16 & 255) / 255, green: CGFloat(h >> 8 & 255) / 255, blue: CGFloat(h & 255) / 255, alpha: 1)
}

struct Look { let bg, bg2, paper, ink, lines, bubble, mark: UInt32 }
let looks: [(String, Look)] = [
    ("icon-1024.png", Look(bg: 0x3557A8, bg2: 0x1D3269, paper: 0xFBF6EC, ink: 0x2B2B2B, lines: 0xCFC4AE, bubble: 0xD13D33, mark: 0xFFFFFF)),
    ("icon-1024-dark.png", Look(bg: 0x14203F, bg2: 0x0A1022, paper: 0xD9D3C6, ink: 0x2B2B2B, lines: 0xAFA592, bubble: 0xE0473C, mark: 0xFFFFFF)),
    ("icon-1024-tinted.png", Look(bg: 0x000000, bg2: 0x000000, paper: 0xFFFFFF, ink: 0x3A3A3A, lines: 0xBDBDBD, bubble: 0x8A8A8A, mark: 0xFFFFFF)),
]

func draw(_ k: Look) {
    NSGradient(starting: c(k.bg), ending: c(k.bg2))!.draw(in: NSRect(x: 0, y: 0, width: 1024, height: 1024), angle: -90)

    // The notice, slightly tilted.
    NSGraphicsContext.saveGraphicsState()
    let t = NSAffineTransform(); t.translateX(by: 430, yBy: 540); t.rotate(byDegrees: 6); t.concat()
    let shadow = NSShadow(); shadow.shadowColor = NSColor.black.withAlphaComponent(0.28)
    shadow.shadowOffset = NSSize(width: 0, height: -14); shadow.shadowBlurRadius = 30; shadow.set()
    c(k.paper).setFill(); NSBezierPath(roundedRect: NSRect(x: -270, y: -350, width: 540, height: 700), xRadius: 34, yRadius: 34).fill()
    NSShadow().set()
    let font = NSFont(name: "Hiragino Mincho ProN W6", size: 120) ?? NSFont.boldSystemFont(ofSize: 120)
    NSAttributedString(string: "通知書", attributes: [.font: font, .foregroundColor: c(k.ink)]).draw(at: NSPoint(x: -200, y: 170))
    c(k.lines).setFill()
    for (i, len) in [400, 360, 400, 300, 380].enumerated() {
        NSBezierPath(roundedRect: NSRect(x: -200, y: 90 - CGFloat(i) * 70, width: CGFloat(len), height: 30), xRadius: 15, yRadius: 15).fill()
    }
    NSGraphicsContext.restoreGraphicsState()

    // Speech bubble with a check.
    let bubble = NSBezierPath(roundedRect: NSRect(x: 520, y: 150, width: 380, height: 320), xRadius: 150, yRadius: 150)
    let tail = NSBezierPath()
    tail.move(to: NSPoint(x: 590, y: 210)); tail.line(to: NSPoint(x: 520, y: 120)); tail.line(to: NSPoint(x: 680, y: 170)); tail.close()
    NSGraphicsContext.saveGraphicsState()
    let s2 = NSShadow(); s2.shadowColor = NSColor.black.withAlphaComponent(0.3)
    s2.shadowOffset = NSSize(width: 0, height: -10); s2.shadowBlurRadius = 24; s2.set()
    c(k.bubble).setFill(); bubble.fill(); tail.fill()
    NSGraphicsContext.restoreGraphicsState()
    let check = NSBezierPath()
    check.move(to: NSPoint(x: 625, y: 315)); check.line(to: NSPoint(x: 695, y: 245)); check.line(to: NSPoint(x: 810, y: 375))
    check.lineWidth = 46; check.lineCapStyle = .round; check.lineJoinStyle = .round
    c(k.mark).setStroke(); check.stroke()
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
