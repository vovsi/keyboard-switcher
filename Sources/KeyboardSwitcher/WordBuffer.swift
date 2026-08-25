import Foundation

/// One recorded keystroke that is part of the word currently being typed.
struct BufferedKey {
    let keycode: Int64
    let shift: Bool
    let capsLock: Bool
}

/// Accumulates the physical keys typed for the word currently in progress
/// and can render that sequence under either layout.
final class WordBuffer {
    private(set) var keys: [BufferedKey] = []

    var isEmpty: Bool { keys.isEmpty }
    var count: Int { keys.count }
    /// False for a buffer made up entirely of non-alphabetic keys (e.g. two
    /// quote-key presses in a row). Such a "word" is never a real word in
    /// either language and should never be auto-corrected.
    var hasAlphabetic: Bool { keys.contains { KeyCodeMap.english[$0.keycode]?.isAlphabetic == true } }

    func append(_ key: BufferedKey) {
        keys.append(key)
    }

    func removeLast() {
        if !keys.isEmpty { keys.removeLast() }
    }

    func reset() {
        keys.removeAll(keepingCapacity: true)
    }

    /// Renders the buffered keystrokes as text under the given layout map,
    /// respecting the Shift/Caps Lock state recorded for each key.
    func render(using map: [Int64: KeyMapping]) -> String {
        var result = ""
        result.reserveCapacity(keys.count)
        for key in keys {
            guard let mapping = map[key.keycode] else { continue }
            let isUpper = mapping.isAlphabetic ? (key.shift != key.capsLock) : key.shift
            result.append(isUpper ? mapping.upper : mapping.lower)
        }
        return result
    }

    var englishText: String { render(using: KeyCodeMap.english) }
    var russianText: String { render(using: KeyCodeMap.russian) }
}
