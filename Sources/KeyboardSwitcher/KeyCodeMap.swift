import Foundation

/// Describes how one physical key (identified by its hardware-independent
/// macOS virtual keycode) is interpreted under the US QWERTY layout and
/// under the standard Russian (ЙЦУКЕН) layout. The mapping is positional:
/// it reflects which character each layout assigns to the same physical
/// key, which is exactly what a person typing "blind" with the wrong
/// layout selected actually produces.
struct KeyMapping {
    let lower: Character
    let upper: Character
    /// Whether Caps Lock affects this key (true for letters, false for
    /// punctuation-like keys that only respond to Shift).
    let isAlphabetic: Bool
}

enum KeyCodeMap {

    /// Physical keys that can be part of a word, mapped to their English and
    /// Russian character. Keycodes are the standard macOS ANSI virtual
    /// keycodes (HIToolbox), which identify a physical key position and are
    /// independent of the currently active input source.
    static let english: [Int64: KeyMapping] = [
        0x00: KeyMapping(lower: "a", upper: "A", isAlphabetic: true),
        0x01: KeyMapping(lower: "s", upper: "S", isAlphabetic: true),
        0x02: KeyMapping(lower: "d", upper: "D", isAlphabetic: true),
        0x03: KeyMapping(lower: "f", upper: "F", isAlphabetic: true),
        0x04: KeyMapping(lower: "h", upper: "H", isAlphabetic: true),
        0x05: KeyMapping(lower: "g", upper: "G", isAlphabetic: true),
        0x06: KeyMapping(lower: "z", upper: "Z", isAlphabetic: true),
        0x07: KeyMapping(lower: "x", upper: "X", isAlphabetic: true),
        0x08: KeyMapping(lower: "c", upper: "C", isAlphabetic: true),
        0x09: KeyMapping(lower: "v", upper: "V", isAlphabetic: true),
        0x0B: KeyMapping(lower: "b", upper: "B", isAlphabetic: true),
        0x0C: KeyMapping(lower: "q", upper: "Q", isAlphabetic: true),
        0x0D: KeyMapping(lower: "w", upper: "W", isAlphabetic: true),
        0x0E: KeyMapping(lower: "e", upper: "E", isAlphabetic: true),
        0x0F: KeyMapping(lower: "r", upper: "R", isAlphabetic: true),
        0x10: KeyMapping(lower: "y", upper: "Y", isAlphabetic: true),
        0x11: KeyMapping(lower: "t", upper: "T", isAlphabetic: true),
        0x1E: KeyMapping(lower: "]", upper: "}", isAlphabetic: false),
        0x1F: KeyMapping(lower: "o", upper: "O", isAlphabetic: true),
        0x20: KeyMapping(lower: "u", upper: "U", isAlphabetic: true),
        0x21: KeyMapping(lower: "[", upper: "{", isAlphabetic: false),
        0x22: KeyMapping(lower: "i", upper: "I", isAlphabetic: true),
        0x23: KeyMapping(lower: "p", upper: "P", isAlphabetic: true),
        0x25: KeyMapping(lower: "l", upper: "L", isAlphabetic: true),
        0x26: KeyMapping(lower: "j", upper: "J", isAlphabetic: true),
        0x27: KeyMapping(lower: "'", upper: "\"", isAlphabetic: false),
        0x28: KeyMapping(lower: "k", upper: "K", isAlphabetic: true),
        0x29: KeyMapping(lower: ";", upper: ":", isAlphabetic: false),
        0x2B: KeyMapping(lower: ",", upper: "<", isAlphabetic: false),
        0x2D: KeyMapping(lower: "n", upper: "N", isAlphabetic: true),
        0x2E: KeyMapping(lower: "m", upper: "M", isAlphabetic: true),
        0x2F: KeyMapping(lower: ".", upper: ">", isAlphabetic: false),
        0x32: KeyMapping(lower: "`", upper: "~", isAlphabetic: false),
    ]

    /// Same physical keys, interpreted through the standard Mac "Russian"
    /// (ЙЦУКЕН) keyboard layout.
    static let russian: [Int64: KeyMapping] = [
        0x00: KeyMapping(lower: "ф", upper: "Ф", isAlphabetic: true),
        0x01: KeyMapping(lower: "ы", upper: "Ы", isAlphabetic: true),
        0x02: KeyMapping(lower: "в", upper: "В", isAlphabetic: true),
        0x03: KeyMapping(lower: "а", upper: "А", isAlphabetic: true),
        0x04: KeyMapping(lower: "р", upper: "Р", isAlphabetic: true),
        0x05: KeyMapping(lower: "п", upper: "П", isAlphabetic: true),
        0x06: KeyMapping(lower: "я", upper: "Я", isAlphabetic: true),
        0x07: KeyMapping(lower: "ч", upper: "Ч", isAlphabetic: true),
        0x08: KeyMapping(lower: "с", upper: "С", isAlphabetic: true),
        0x09: KeyMapping(lower: "м", upper: "М", isAlphabetic: true),
        0x0B: KeyMapping(lower: "и", upper: "И", isAlphabetic: true),
        0x0C: KeyMapping(lower: "й", upper: "Й", isAlphabetic: true),
        0x0D: KeyMapping(lower: "ц", upper: "Ц", isAlphabetic: true),
        0x0E: KeyMapping(lower: "у", upper: "У", isAlphabetic: true),
        0x0F: KeyMapping(lower: "к", upper: "К", isAlphabetic: true),
        0x10: KeyMapping(lower: "н", upper: "Н", isAlphabetic: true),
        0x11: KeyMapping(lower: "е", upper: "Е", isAlphabetic: true),
        0x1E: KeyMapping(lower: "ъ", upper: "Ъ", isAlphabetic: true),
        0x1F: KeyMapping(lower: "щ", upper: "Щ", isAlphabetic: true),
        0x20: KeyMapping(lower: "г", upper: "Г", isAlphabetic: true),
        0x21: KeyMapping(lower: "х", upper: "Х", isAlphabetic: true),
        0x22: KeyMapping(lower: "ш", upper: "Ш", isAlphabetic: true),
        0x23: KeyMapping(lower: "з", upper: "З", isAlphabetic: true),
        0x25: KeyMapping(lower: "д", upper: "Д", isAlphabetic: true),
        0x26: KeyMapping(lower: "о", upper: "О", isAlphabetic: true),
        0x27: KeyMapping(lower: "э", upper: "Э", isAlphabetic: true),
        0x28: KeyMapping(lower: "л", upper: "Л", isAlphabetic: true),
        0x29: KeyMapping(lower: "ж", upper: "Ж", isAlphabetic: true),
        0x2B: KeyMapping(lower: "б", upper: "Б", isAlphabetic: true),
        0x2D: KeyMapping(lower: "т", upper: "Т", isAlphabetic: true),
        0x2E: KeyMapping(lower: "ь", upper: "Ь", isAlphabetic: true),
        0x2F: KeyMapping(lower: "ю", upper: "Ю", isAlphabetic: true),
        0x32: KeyMapping(lower: "ё", upper: "Ё", isAlphabetic: true),
    ]

    /// Keycodes that count as "part of a word" for buffering purposes.
    static let wordKeycodes: Set<Int64> = Set(english.keys)

    // MARK: - Boundary keys

    static let space: Int64 = 0x31
    static let returnKey: Int64 = 0x24
    static let tab: Int64 = 0x30
    static let delete: Int64 = 0x33
    static let forwardDelete: Int64 = 0x75
    static let enterNumpad: Int64 = 0x4C
    static let escape: Int64 = 0x35
}
