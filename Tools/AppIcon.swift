import AppKit

let output = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
let image = NSImage(size: NSSize(width: 1024, height: 1024), flipped: false) { _ in
    let tile = NSBezierPath(roundedRect: NSRect(x: 88, y: 88, width: 848, height: 848), xRadius: 205, yRadius: 205)
    NSGradient(starting: NSColor(srgbRed: 0.10, green: 0.20, blue: 0.29, alpha: 1),
               ending: NSColor(srgbRed: 0.04, green: 0.07, blue: 0.12, alpha: 1))?.draw(in: tile, angle: 290)
    NSColor(srgbRed: 0.22, green: 0.34, blue: 0.43, alpha: 1).setStroke()
    tile.lineWidth = 9
    tile.stroke()

    let accent = NSColor(srgbRed: 0.35, green: 0.9, blue: 0.77, alpha: 1)
    let ring = NSBezierPath()
    ring.appendArc(withCenter: NSPoint(x: 512, y: 477), radius: 213, startAngle: 136, endAngle: 426)
    ring.lineWidth = 34
    ring.lineCapStyle = .round
    accent.setStroke()
    ring.stroke()
    let hand = NSBezierPath()
    hand.move(to: NSPoint(x: 512, y: 477))
    hand.line(to: NSPoint(x: 512, y: 601))
    hand.move(to: NSPoint(x: 464, y: 752))
    hand.line(to: NSPoint(x: 560, y: 752))
    hand.lineWidth = 34
    hand.lineCapStyle = .round
    hand.stroke()
    return true
}

for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = size * scale
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
                                   bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                   colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        image.draw(in: NSRect(x: 0, y: 0, width: pixels, height: pixels))
        NSGraphicsContext.restoreGraphicsState()
        let suffix = scale == 2 ? "@2x" : ""
        let name = "icon_\(size)x\(size)\(suffix).png"
        try rep.representation(using: .png, properties: [:])!.write(to: output.appendingPathComponent(name))
    }
}
