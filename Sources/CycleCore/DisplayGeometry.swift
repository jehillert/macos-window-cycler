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

/// Returns the other displays in the order to visit them: left to right from
/// the current one, then around from the far left.
public func displaysAfter(_ current: Int, among displays: [CGRect]) -> [Int] {
    let leftToRight = displays.indices.sorted {
        (displays[$0].minX, displays[$0].minY) < (displays[$1].minX, displays[$1].minY)
    }
    guard let position = leftToRight.firstIndex(of: current) else { return leftToRight }
    return Array(leftToRight[(position + 1)...] + leftToRight[..<position])
}
