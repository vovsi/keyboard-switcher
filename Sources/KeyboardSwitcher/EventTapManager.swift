import Foundation
import CoreGraphics
import AppKit

/// Owns the global CGEventTap that observes every keystroke system-wide,
/// feeds letter keys into a `WordBuffer`, and hands finished words to a
/// `LayoutFixer`.
final class EventTapManager {
    private let buffer = WordBuffer()
    let fixer = LayoutFixer()

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?

    var isEnabled = true {
        didSet { fixer.isEnabled = isEnabled }
    }

    /// Starts the tap. Returns false if Accessibility permission has not
    /// been granted yet. Does not itself trigger the system permission
    /// prompt — call `AppDelegate`'s one-time prompt for that; this just
    /// checks the current state, so it's safe to call repeatedly (e.g.
    /// from a polling timer) without re-showing the dialog.
    @discardableResult
    func start() -> Bool {
        guard AXIsProcessTrusted() else { return false }

        let mask = (1 << CGEventType.keyDown.rawValue)
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: CGEventMask(mask),
            callback: { proxy, type, event, refcon in
                guard let refcon = refcon else { return Unmanaged.passRetained(event) }
                let manager = Unmanaged<EventTapManager>.fromOpaque(refcon).takeUnretainedValue()
                return manager.handle(proxy: proxy, type: type, event: event)
            },
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            return false
        }

        eventTap = tap
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        runLoopSource = source
        CFRunLoopAddSource(CFRunLoopGetCurrent(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        return true
    }

    private func handle(proxy: CGEventTapProxy, type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        // Re-enable the tap if the system disabled it (e.g. after a timeout).
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap = eventTap { CGEvent.tapEnable(tap: tap, enable: true) }
            return Unmanaged.passRetained(event)
        }

        // Ignore our own synthetic delete/retype events.
        if event.getIntegerValueField(.eventSourceUserData) == synthiticEventMarker {
            return Unmanaged.passRetained(event)
        }

        guard isEnabled, type == .keyDown else {
            return Unmanaged.passRetained(event)
        }

        let keycode = event.getIntegerValueField(.keyboardEventKeycode)
        let flags = event.flags

        // Command/Control combinations are shortcuts, not text; don't let
        // them count as word content or boundaries.
        if flags.contains(.maskCommand) || flags.contains(.maskControl) {
            return Unmanaged.passRetained(event)
        }

        if keycode == KeyCodeMap.delete || keycode == KeyCodeMap.forwardDelete {
            buffer.removeLast()
            return Unmanaged.passRetained(event)
        }

        if KeyCodeMap.wordKeycodes.contains(keycode) {
            // Only start tracking a new word if the cursor is actually in an
            // editable text field; checked once per word (not per keystroke)
            // to avoid hammering the Accessibility API on every key.
            if buffer.isEmpty && !FocusChecker.isFocusedElementEditable() {
                return Unmanaged.passRetained(event)
            }
            let shift = flags.contains(.maskShift)
            let capsLock = flags.contains(.maskAlphaShift)
            buffer.append(BufferedKey(keycode: keycode, shift: shift, capsLock: capsLock))
            return Unmanaged.passRetained(event)
        }

        // Any other key (space, return, tab, arrows, digits, punctuation not
        // in our map, ...) ends the current word.
        if !buffer.isEmpty {
            let corrected = fixer.wordFinished(buffer)
            buffer.reset()
            if corrected {
                // Swallow this boundary key and replay it ourselves after
                // the correction's delete+retype has posted, so it can't
                // race those synthetic events (see wordFinished's doc).
                fixer.replacer.replayKey(keycode: CGKeyCode(keycode), flags: flags)
                return nil
            }
        }
        return Unmanaged.passRetained(event)
    }
}
