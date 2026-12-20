import AppKit

/// The menu bar icon: three stacked windows. The app icon uses the same drawing.
enum StatusIcon {
    /// A template image, so macOS colors it to match the other menu bar icons.
    static func make() -> NSImage {
        let image = NSImage(size: gridSize, flipped: false) { bounds in
            draw(in: bounds, color: .black)
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "macos-window-cycler"
        return image
    }

    static func draw(in bounds: NSRect, color: NSColor) {
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }

        let transform = NSAffineTransform()
        transform.translateX(by: bounds.minX, yBy: bounds.minY)
        transform.scaleX(by: bounds.width / gridSize.width, yBy: bounds.height / gridSize.height)
        transform.concat()

        color.set()
        drawFrontWindow(NSRect(x: 1.75, y: 2.75, width: 10.5, height: 8.5))
        drawWindowBehind(left: 4.75, bottom: 5.25, right: 14.25, top: 13.25)
        drawWindowBehind(left: 6.75, bottom: 7.25, right: 16.25, top: 15.25)
    }

    /// The menu bar size the shapes below are laid out on.
    private static let gridSize = NSSize(width: 18, height: 18)
    private static let lineWidth: CGFloat = 1.25
    private static let cornerRadius: CGFloat = 1.75

    /// A window outline with a solid title bar.
    private static func drawFrontWindow(_ frame: NSRect) {
        let outline = NSBezierPath(roundedRect: frame, xRadius: cornerRadius, yRadius: cornerRadius)
        outline.lineWidth = lineWidth
        outline.stroke()

        NSGraphicsContext.saveGraphicsState()
        outline.addClip()
        NSRect(x: frame.minX, y: frame.maxY - 2.75, width: frame.width, height: 2.75).fill()
        NSGraphicsContext.restoreGraphicsState()
    }

    /// The top and right edges that peek out from behind the window in front.
    private static func drawWindowBehind(left: CGFloat, bottom: CGFloat, right: CGFloat, top: CGFloat) {
        let edge = NSBezierPath()
        edge.move(to: NSPoint(x: left, y: top))
        edge.appendArc(
            from: NSPoint(x: right, y: top), to: NSPoint(x: right, y: bottom), radius: cornerRadius
        )
        edge.line(to: NSPoint(x: right, y: bottom))
        edge.lineWidth = lineWidth
        edge.lineCapStyle = .round
        edge.stroke()
    }
}
