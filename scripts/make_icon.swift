// Draws the app icon (open book with a lock badge) to a 1024x1024 PNG.
// Usage: swift scripts/make_icon.swift assets/icon.png
import AppKit

let size: CGFloat = 1024
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "assets/icon.png"

func symbol(_ name: String, points: CGFloat, weight: NSFont.Weight, color: NSColor) -> NSImage {
    let config = NSImage.SymbolConfiguration(pointSize: points, weight: weight)
        .applying(.init(paletteColors: [color]))
    return NSImage(systemSymbolName: name, accessibilityDescription: nil)!.withSymbolConfiguration(config)!
}

func draw(_ image: NSImage, centeredAt c: NSPoint, height: CGFloat) {
    let w = height * image.size.width / image.size.height
    image.draw(in: NSRect(x: c.x - w / 2, y: c.y - height / 2, width: w, height: height))
}

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size),
                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
rep.size = NSSize(width: size, height: size)
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

// Rounded square with ~10% transparent margin, as macOS icons expect.
let inset: CGFloat = 100
let tile = NSRect(x: inset, y: inset, width: size - 2 * inset, height: size - 2 * inset)
let path = NSBezierPath(roundedRect: tile, xRadius: 185, yRadius: 185)

NSGraphicsContext.saveGraphicsState()
let shadow = NSShadow()
shadow.shadowColor = NSColor.black.withAlphaComponent(0.35)
shadow.shadowBlurRadius = 24
shadow.shadowOffset = NSSize(width: 0, height: -12)
shadow.set()
NSColor(white: 0.1, alpha: 1).setFill()
path.fill()
NSGraphicsContext.restoreGraphicsState()

NSGradient(colors: [NSColor(red: 0.20, green: 0.22, blue: 0.30, alpha: 1),
                    NSColor(red: 0.07, green: 0.08, blue: 0.12, alpha: 1)])!
    .draw(in: path, angle: -90)

// Open book.
let book = symbol("book.fill", points: 520, weight: .regular, color: NSColor(white: 0.96, alpha: 1))
draw(book, centeredAt: NSPoint(x: size / 2, y: size / 2 + 20), height: 420)

// Lock badge on the lower right of the book.
let badgeCenter = NSPoint(x: 690, y: 330)
let badge = NSBezierPath(ovalIn: NSRect(x: badgeCenter.x - 125, y: badgeCenter.y - 125, width: 250, height: 250))
NSColor(red: 0.30, green: 0.52, blue: 1.0, alpha: 1).setFill()
badge.fill()
NSColor(red: 0.07, green: 0.08, blue: 0.12, alpha: 1).setStroke()
badge.lineWidth = 16
badge.stroke()
let lock = symbol("lock.fill", points: 200, weight: .semibold, color: .white)
draw(lock, centeredAt: badgeCenter, height: 140)

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("Wrote \(out)")
