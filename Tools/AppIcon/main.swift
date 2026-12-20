import AppKit

// Draws the app icon: the menu bar icon in white on a blue tile.
// Usage: app-icon <output.iconset>

/// Apple's macOS icon grid: an 824-point tile centered on a 1024-point canvas.
let canvas = NSRect(x: 0, y: 0, width: 1024, height: 1024)
let tile = canvas.insetBy(dx: 100, dy: 100)
let tileCornerRadius: CGFloat = 185
let glyph = canvas.insetBy(dx: 212, dy: 212)

func drawAppIcon() {
    let background = NSBezierPath(roundedRect: tile, xRadius: tileCornerRadius, yRadius: tileCornerRadius)
    let top = NSColor(srgbRed: 0.36, green: 0.66, blue: 1.0, alpha: 1)
    let bottom = NSColor(srgbRed: 0.08, green: 0.36, blue: 0.88, alpha: 1)
    NSGradient(starting: top, ending: bottom)!.draw(in: background, angle: -90)
    StatusIcon.draw(in: glyph, color: .white)
}

func pngData(pixels: Int) -> Data {
    let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    )!
    let context = NSGraphicsContext(bitmapImageRep: bitmap)!
    NSGraphicsContext.current = context
    let scale = CGFloat(pixels) / canvas.width
    context.cgContext.scaleBy(x: scale, y: scale)
    drawAppIcon()
    return bitmap.representation(using: .png, properties: [:])!
}

let iconset = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
// Smaller sizes are left out on purpose: macOS 26 doesn't recognize the tile shape
// in them and adds a second tile around it. It scales these down cleanly instead.
for points in [128, 256, 512] {
    try pngData(pixels: points).write(to: iconset.appending(path: "icon_\(points)x\(points).png"))
    try pngData(pixels: points * 2).write(to: iconset.appending(path: "icon_\(points)x\(points)@2x.png"))
}
