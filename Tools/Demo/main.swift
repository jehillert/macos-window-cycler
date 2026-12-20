import AppKit
import ImageIO
import UniformTypeIdentifiers

// Draws the animation in the README: two displays, their windows, and the hotkeys.
// Usage: demo <output.gif>

let canvas = NSSize(width: 720, height: 400)
let pixelScale: CGFloat = 2

/// What one frame of the animation shows.
struct Scene {
    /// Each display's windows, front to back.
    var displays = [["A", "B"], ["C", "D", "E"]]
    var activeDisplay = 0
    var pressedKey: Int?
    var caption = ""
}

// MARK: Story

var scene = Scene()
var frames: [(image: CGImage, seconds: Double)] = []

func show(for seconds: Double) {
    frames.append((render(scene), seconds))
}

func press(_ key: Int, caption: String) {
    scene.caption = caption
    scene.pressedKey = key
    show(for: 0.25)
    scene.pressedKey = nil
}

/// Raises the window whose turn it is: the letters go round in order.
func nextWindow() {
    let windows = scene.displays[scene.activeDisplay]
    let letters = windows.sorted()
    let next = letters[(letters.firstIndex(of: windows[0])! + 1) % letters.count]
    scene.displays[scene.activeDisplay] = [next] + windows.filter { $0 != next }
    show(for: 0.9)
}

func nextDisplay() {
    scene.activeDisplay = 1 - scene.activeDisplay
    show(for: 1.3)
}

show(for: 1)
for _ in 1...2 {
    press(1, caption: "Hotkey 1: next window")
    nextWindow()
}
press(2, caption: "Hotkey 2: next display")
nextDisplay()
for _ in 1...3 {
    press(1, caption: "Hotkey 1: next window")
    nextWindow()
}
press(1, caption: "Double-press hotkey 1: next display")
show(for: 0.12)
press(1, caption: "Double-press hotkey 1: next display")
nextDisplay()

// MARK: Drawing

func render(_ scene: Scene) -> CGImage {
    let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: Int(canvas.width * pixelScale), pixelsHigh: Int(canvas.height * pixelScale),
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
        bytesPerRow: 0, bitsPerPixel: 0
    )!
    let context = NSGraphicsContext(bitmapImageRep: bitmap)!
    NSGraphicsContext.current = context
    context.cgContext.scaleBy(x: pixelScale, y: pixelScale)
    NSColor.white.setFill()
    NSRect(origin: .zero, size: canvas).fill()

    for (index, windows) in scene.displays.enumerated() {
        let frame = NSRect(x: 30 + CGFloat(index) * 340, y: 140, width: 320, height: 230)
        drawDisplay(frame, windows: windows, isActive: index == scene.activeDisplay)
    }
    drawKey("1", at: NSPoint(x: 30, y: 26), isPressed: scene.pressedKey == 1)
    drawKey("2", at: NSPoint(x: 92, y: 26), isPressed: scene.pressedKey == 2)
    drawText(scene.caption, size: 20, color: .black, at: NSPoint(x: 162, y: 39))
    return bitmap.cgImage!
}

func drawDisplay(_ frame: NSRect, windows: [String], isActive: Bool) {
    NSColor.black.set()
    NSRect(x: frame.midX - 22, y: frame.minY - 18, width: 44, height: 18).fill()
    NSBezierPath(roundedRect: NSRect(x: frame.midX - 55, y: frame.minY - 24, width: 110, height: 7), xRadius: 3, yRadius: 3).fill()
    drawBox(frame, radius: 12, lineWidth: isActive ? 6 : 2, fill: .white)

    for (depth, letter) in windows.enumerated().reversed() {
        // Each window keeps its own place, so only the stacking changes.
        let slot = CGFloat(windows.sorted().firstIndex(of: letter)!)
        let window = NSRect(x: frame.minX + 28 + slot * 42, y: frame.maxY - 142 - slot * 34, width: 178, height: 116)
        drawWindow(window, letter: letter, isFocused: isActive && depth == 0)
    }
}

func drawWindow(_ frame: NSRect, letter: String, isFocused: Bool) {
    drawBox(frame, radius: 8, lineWidth: 2, fill: .white)
    let titleBar = NSRect(x: frame.minX, y: frame.maxY - 22, width: frame.width, height: 22)
    NSGraphicsContext.saveGraphicsState()
    NSBezierPath(roundedRect: frame, xRadius: 8, yRadius: 8).addClip()
    (isFocused ? NSColor.black : NSColor(white: 0.85, alpha: 1)).setFill()
    titleBar.fill()
    NSGraphicsContext.restoreGraphicsState()
    let color = isFocused ? NSColor.black : NSColor(white: 0.6, alpha: 1)
    drawText(letter, size: 44, color: color, centeredIn: NSRect(x: frame.minX, y: frame.minY, width: frame.width, height: frame.height - 22))
}

func drawKey(_ label: String, at origin: NSPoint, isPressed: Bool) {
    let frame = NSRect(x: origin.x, y: origin.y, width: 50, height: 50)
    drawBox(frame, radius: 10, lineWidth: 3, fill: isPressed ? .black : .white)
    drawText(label, size: 24, color: isPressed ? .white : .black, centeredIn: frame)
}

func drawBox(_ frame: NSRect, radius: CGFloat, lineWidth: CGFloat, fill: NSColor) {
    let path = NSBezierPath(roundedRect: frame, xRadius: radius, yRadius: radius)
    path.lineWidth = lineWidth
    fill.setFill()
    NSColor.black.setStroke()
    path.fill()
    path.stroke()
}

func styled(_ text: String, size: CGFloat, color: NSColor) -> NSAttributedString {
    NSAttributedString(string: text, attributes: [
        .font: NSFont.systemFont(ofSize: size, weight: .semibold), .foregroundColor: color,
    ])
}

func drawText(_ text: String, size: CGFloat, color: NSColor, at origin: NSPoint) {
    styled(text, size: size, color: color).draw(at: origin)
}

func drawText(_ text: String, size: CGFloat, color: NSColor, centeredIn frame: NSRect) {
    let string = styled(text, size: size, color: color)
    let bounds = string.size()
    string.draw(at: NSPoint(x: frame.midX - bounds.width / 2, y: frame.midY - bounds.height / 2))
}

// MARK: Output

let output = URL(fileURLWithPath: CommandLine.arguments[1])
let gif = CGImageDestinationCreateWithURL(output as CFURL, UTType.gif.identifier as CFString, frames.count, nil)!
CGImageDestinationSetProperties(gif, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
for frame in frames {
    let timing = [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFUnclampedDelayTime: frame.seconds]]
    CGImageDestinationAddImage(gif, frame.image, timing as CFDictionary)
}
guard CGImageDestinationFinalize(gif) else { fatalError("Could not write \(output.path)") }
