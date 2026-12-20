/// Tells one press of a hotkey from two quick ones.
///
/// A single press is reported only after the wait, because until then a second
/// press may still come.
@MainActor
public final class DoublePressDetector {
    private let onSingle: () -> Void
    private let onDouble: () -> Void
    private var pendingSingle: Task<Void, Never>?

    public init(onSingle: @escaping () -> Void, onDouble: @escaping () -> Void) {
        self.onSingle = onSingle
        self.onDouble = onDouble
    }

    public func press(waiting wait: Duration) {
        if let pendingSingle {
            pendingSingle.cancel()
            self.pendingSingle = nil
            onDouble()
            return
        }
        pendingSingle = Task {
            try? await Task.sleep(for: wait, tolerance: .milliseconds(5))
            guard !Task.isCancelled else { return }
            pendingSingle = nil
            onSingle()
        }
    }
}
