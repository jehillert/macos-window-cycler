import AppKit
import ApplicationServices

/// One window of any app, controlled through the Accessibility API.
struct AccessibilityWindow: Hashable {
    let element: AXUIElement
    let processID: pid_t

    /// Keeps an unresponsive app from freezing the hotkey. Call once at launch.
    static func limitWaitingForApps() {
        // Setting this on the system-wide element applies it to every element.
        AXUIElementSetMessagingTimeout(AXUIElementCreateSystemWide(), 0.25)
    }

    /// The standard windows and dialogs of an app, usually front to back.
    static func windows(of processID: pid_t) -> [AccessibilityWindow] {
        let elements = AXUIElementCreateApplication(processID).value(kAXWindowsAttribute) as? [AXUIElement] ?? []
        return elements
            .map { AccessibilityWindow(element: $0, processID: processID) }
            .filter(\.isNormalWindow)
    }

    static func focusedWindow(of processID: pid_t) -> AccessibilityWindow? {
        let application = AXUIElementCreateApplication(processID)
        guard let value = application.value(kAXFocusedWindowAttribute) ?? application.value(kAXMainWindowAttribute),
              CFGetTypeID(value) == AXUIElementGetTypeID()
        else { return nil }
        return AccessibilityWindow(element: value as! AXUIElement, processID: processID)
    }

    var frame: CGRect? {
        var origin = CGPoint.zero
        var size = CGSize.zero
        guard let position = element.value(kAXPositionAttribute), CFGetTypeID(position) == AXValueGetTypeID(),
              let extent = element.value(kAXSizeAttribute), CFGetTypeID(extent) == AXValueGetTypeID(),
              AXValueGetValue(position as! AXValue, .cgPoint, &origin),
              AXValueGetValue(extent as! AXValue, .cgSize, &size)
        else { return nil }
        return CGRect(origin: origin, size: size)
    }

    /// Brings only this window to the front and gives it the keyboard.
    /// Returns `false` if the window refuses.
    func activate() -> Bool {
        AXUIElementSetAttributeValue(element, kAXMainAttribute as CFString, kCFBooleanTrue)
        let raised = AXUIElementPerformAction(element, kAXRaiseAction as CFString)
        // A busy app times out with `cannotComplete` but still raises the window
        // once it catches up, so that does not count as refusing.
        if raised != .success { PressLog.note("raise returned \(raised.rawValue)") }
        guard raised == .success || raised == .cannotComplete else { return false }

        // Don't use the Accessibility "frontmost" attribute here: it brings all of
        // the app's windows forward, on every display.
        return NSRunningApplication(processIdentifier: processID)?.activate() ?? false
    }

    private var isNormalWindow: Bool {
        let subrole = element.value(kAXSubroleAttribute) as? String
        return subrole == kAXStandardWindowSubrole || subrole == kAXDialogSubrole
    }
}

private extension AXUIElement {
    func value(_ attribute: String) -> CFTypeRef? {
        var value: CFTypeRef?
        return AXUIElementCopyAttributeValue(self, attribute as CFString, &value) == .success ? value : nil
    }
}
