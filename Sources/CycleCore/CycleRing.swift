/// Remembers the order in which one display's windows take turns at the front.
///
/// macOS has no supported way to send another app's window to the back, so the
/// real stack drifts from the order we want. The ring keeps the wanted order.
public struct CycleRing<ID: Hashable> {
    private var order: [ID] = []

    public init() {}

    /// Moves the front window to the bottom and returns the new front window.
    ///
    /// - Parameters:
    ///   - stack: The display's windows as they are on screen, front to back.
    ///   - trustRing: Pass `true` when `stack` may still show the old front
    ///     window: right after a previous press, or when a window refused to come forward.
    /// - Returns: The window to raise, or `nil` if there is nothing to cycle.
    public mutating func next(stack: [ID], trustRing: Bool = false) -> ID? {
        guard stack.count > 1 else {
            order = []
            return nil
        }
        let sameWindows = Set(order) == Set(stack)
        let sameFront = order.first == stack.first
        if !sameWindows || !(sameFront || trustRing) {
            order = stack
        }
        order.append(order.removeFirst())
        return order.first
    }
}
