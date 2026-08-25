import Foundation
import Carbon

/// Wraps the Text Input Sources (TIS) APIs used to read and switch the
/// system's active keyboard layout.
final class InputSourceManager {

    /// True if the currently active input source types Russian text.
    func isCurrentSourceRussian() -> Bool {
        guard let source = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue() else {
            return false
        }
        return languages(of: source).contains(where: { $0.hasPrefix("ru") })
    }

    /// Switches to the first enabled, selectable keyboard input source that
    /// types Russian. Returns false if none is enabled.
    @discardableResult
    func switchToRussian() -> Bool {
        switchToInputSource { $0.hasPrefix("ru") }
    }

    /// Switches to the first enabled, selectable keyboard input source that
    /// types English/Latin text. Returns false if none is enabled.
    @discardableResult
    func switchToEnglish() -> Bool {
        switchToInputSource { $0.hasPrefix("en") }
    }

    private func switchToInputSource(matching predicate: (String) -> Bool) -> Bool {
        guard let list = TISCreateInputSourceList(nil, false)?.takeRetainedValue() as? [TISInputSource] else {
            return false
        }
        for source in list {
            guard isSelectableKeyboardLayout(source) else { continue }
            if languages(of: source).contains(where: predicate) {
                TISSelectInputSource(source)
                return true
            }
        }
        return false
    }

    private func isSelectableKeyboardLayout(_ source: TISInputSource) -> Bool {
        guard let categoryPtr = TISGetInputSourceProperty(source, kTISPropertyInputSourceCategory) else {
            return false
        }
        let category = Unmanaged<CFString>.fromOpaque(categoryPtr).takeUnretainedValue()
        guard category == kTISCategoryKeyboardInputSource else { return false }

        guard let selectablePtr = TISGetInputSourceProperty(source, kTISPropertyInputSourceIsSelectCapable) else {
            return false
        }
        let selectable = Unmanaged<CFBoolean>.fromOpaque(selectablePtr).takeUnretainedValue()
        return CFBooleanGetValue(selectable)
    }

    private func languages(of source: TISInputSource) -> [String] {
        guard let langsPtr = TISGetInputSourceProperty(source, kTISPropertyInputSourceLanguages) else {
            return []
        }
        let langs = Unmanaged<CFArray>.fromOpaque(langsPtr).takeUnretainedValue() as? [String]
        return langs ?? []
    }
}
