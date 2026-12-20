import CoreGraphics

/// Returns the index of the display showing the largest part of `window`,
/// or `nil` if no display shows any of it.
public func bestDisplay(for window: CGRect, among displays: [CGRect]) -> Int? {
    func visibleArea(_ display: CGRect) -> CGFloat {
        let overlap = display.intersection(window)
        return overlap.isNull ? 0 : overlap.width * overlap.height
    }
    let best = displays.indices.max { visibleArea(displays[$0]) < visibleArea(displays[$1]) }
    return best.flatMap { visibleArea(displays[$0]) > 0 ? $0 : nil }
}
