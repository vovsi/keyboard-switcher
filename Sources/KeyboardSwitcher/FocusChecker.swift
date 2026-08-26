import ApplicationServices

/// Checks whether the system's currently focused UI element is an editable
/// text control, so word buffering/correction can be skipped everywhere
/// else (lists, buttons, canvases, ...).
enum FocusChecker {
    /// Roles that identify a text-editing control across AppKit, Electron,
    /// and web content (Chrome/Safari expose text inputs as AXTextField too).
    private static let editableRoles: Set<String> = [
        kAXTextFieldRole as String,
        kAXTextAreaRole as String,
        kAXComboBoxRole as String,
        "AXSearchField",
    ]

    static func isFocusedElementEditable() -> Bool {
        let systemWide = AXUIElementCreateSystemWide()
        var focusedRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(systemWide, kAXFocusedUIElementAttribute as CFString, &focusedRef) == .success,
              let focused = focusedRef else {
            return false
        }
        let element = focused as! AXUIElement

        var roleRef: CFTypeRef?
        if AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &roleRef) == .success,
           let role = roleRef as? String, editableRoles.contains(role) {
            return true
        }

        // Fallback for controls that don't report a standard role but do
        // expose a caret/selection, which only editable text controls have.
        var rangeRef: CFTypeRef?
        return AXUIElementCopyAttributeValue(element, kAXSelectedTextRangeAttribute as CFString, &rangeRef) == .success
    }
}
