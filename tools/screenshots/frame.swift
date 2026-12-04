// Puts a caption above a raw simulator screenshot: 1320×2868, App Store 6.9".
// swift frame.swift <raw.png> <caption> <out.png>
import AppKit

let a = CommandLine.arguments
let raw = NSImage(contentsOfFile: a[1])!, caption = a[2], out = a[3]
let W: CGFloat = 1320, H: CGFloat = 2868
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(W), pixelsHigh: Int(H), bitsPerSample: 8, samplesPerPixel: 4,
                           hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
// Washi-paper background with an ink-blue band behind the caption.
NSColor(srgbRed: 0.97, green: 0.95, blue: 0.91, alpha: 1).setFill(); NSRect(x: 0, y: 0, width: W, height: H).fill()
let top: CGFloat = 640
NSColor(srgbRed: 0.16, green: 0.22, blue: 0.43, alpha: 1).setFill(); NSRect(x: 0, y: H - top, width: W, height: top).fill()
// Hanko dot.
NSColor(srgbRed: 0.82, green: 0.24, blue: 0.20, alpha: 1).setFill()
NSBezierPath(ovalIn: NSRect(x: W / 2 - 22, y: H - 120, width: 44, height: 44)).fill()

let style = NSMutableParagraphStyle(); style.alignment = .center; style.lineBreakMode = .byWordWrapping
var size: CGFloat = 112
var attrs: [NSAttributedString.Key: Any] = [:]
var box = NSRect.zero
repeat {
    attrs = [.font: NSFont.systemFont(ofSize: size, weight: .heavy), .foregroundColor: NSColor.white, .paragraphStyle: style]
    box = (caption as NSString).boundingRect(with: NSSize(width: W - 160, height: 10_000), options: [.usesLineFragmentOrigin], attributes: attrs)
    size -= 4
} while box.height > top - 220 && size > 48
let textY = H - 160 - (top - 220 + box.height) / 2 - (top - 220 - box.height) / 2
(caption as NSString).draw(with: NSRect(x: 80, y: H - 150 - box.height - max(0, (top - 220 - box.height) / 2), width: W - 160, height: box.height + 10),
                           options: [.usesLineFragmentOrigin], attributes: attrs)
_ = textY

// The phone screen, scaled, rounded, with a soft shadow; it runs off the bottom edge.
let scale: CGFloat = 0.86
let sw = W * scale, sh = H * scale
let rect = NSRect(x: (W - sw) / 2, y: H - top - sh + 140, width: sw, height: sh)
let path = NSBezierPath(roundedRect: rect, xRadius: 90, yRadius: 90)
NSGraphicsContext.saveGraphicsState()
let shadow = NSShadow(); shadow.shadowBlurRadius = 60; shadow.shadowOffset = NSSize(width: 0, height: -20)
shadow.shadowColor = NSColor.black.withAlphaComponent(0.35); shadow.set()
NSColor.black.setFill(); path.fill()
NSGraphicsContext.restoreGraphicsState()
NSGraphicsContext.saveGraphicsState()
path.addClip()
raw.draw(in: rect)
NSGraphicsContext.restoreGraphicsState()
NSColor.black.setStroke(); path.lineWidth = 16; path.stroke()
NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
