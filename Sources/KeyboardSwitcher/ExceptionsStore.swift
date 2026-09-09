import Foundation

/// A user-defined override: whenever the finished word (in whichever layout
/// reading is currently active) equals `from`, replace it with `to`
/// unconditionally, bypassing the dictionary/rank logic entirely. Covers
/// words the frequency dictionary doesn't reliably flip on its own.
struct ForcedCorrection: Codable, Equatable {
    let from: String
    let to: String
}

/// Words that should never be auto-corrected away, keyed by which language's
/// reading is being protected. Covers cases the frequency dictionary doesn't
/// know (informal/technical loanwords, jargon, names) that would otherwise
/// get "corrected" to the other layout's reading.
///
/// Two tiers: a built-in list shipped with the app
/// (`Resources/exceptions_ru.txt`, `exceptions_en.txt`) that everyone gets and
/// nobody can remove, plus a per-user list added from Settings and persisted
/// in `UserDefaults`. Matching uses both; only the user tier is editable.
final class ExceptionsStore {
    static let shared = ExceptionsStore()

    private let russianKey = "exceptions.russian"
    private let englishKey = "exceptions.english"
    private let forcedCorrectionsKey = "exceptions.forcedCorrections"
    private let defaults = UserDefaults.standard

    /// Shipped with the app — same for every install, not user-removable.
    let builtinRussianWords: [String]
    let builtinEnglishWords: [String]

    private(set) var userRussianWords: [String]
    private(set) var userEnglishWords: [String]
    private(set) var forcedCorrections: [ForcedCorrection]

    /// Built-in words first, then the user's own (minus anything already
    /// built in, so lists carried over from older versions don't duplicate).
    var russianWords: [String] { builtinRussianWords + userRussianWords.filter { !builtinRussianWords.contains($0) } }
    var englishWords: [String] { builtinEnglishWords + userEnglishWords.filter { !builtinEnglishWords.contains($0) } }

    private init() {
        builtinRussianWords = Self.loadBuiltin("exceptions_ru")
        builtinEnglishWords = Self.loadBuiltin("exceptions_en")
        userRussianWords = defaults.stringArray(forKey: russianKey) ?? []
        userEnglishWords = defaults.stringArray(forKey: englishKey) ?? []
        if let data = defaults.data(forKey: forcedCorrectionsKey),
           let decoded = try? JSONDecoder().decode([ForcedCorrection].self, from: data) {
            forcedCorrections = decoded
        } else {
            forcedCorrections = []
        }
    }

    func forcedCorrection(for word: String) -> ForcedCorrection? {
        forcedCorrections.first { $0.from == word.lowercased() }
    }

    @discardableResult
    func addForcedCorrection(from: String, to: String) -> Bool {
        let normalizedFrom = from.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        let normalizedTo = to.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalizedFrom.isEmpty, !normalizedTo.isEmpty,
              !forcedCorrections.contains(where: { $0.from == normalizedFrom }) else { return false }
        forcedCorrections.append(ForcedCorrection(from: normalizedFrom, to: normalizedTo))
        saveForcedCorrections()
        return true
    }

    func removeForcedCorrection(_ correction: ForcedCorrection) {
        forcedCorrections.removeAll { $0 == correction }
        saveForcedCorrections()
    }

    private func saveForcedCorrections() {
        guard let data = try? JSONEncoder().encode(forcedCorrections) else { return }
        defaults.set(data, forKey: forcedCorrectionsKey)
    }

    func containsRussian(_ word: String) -> Bool {
        let normalized = word.lowercased()
        return builtinRussianWords.contains(normalized) || userRussianWords.contains(normalized)
    }

    func containsEnglish(_ word: String) -> Bool {
        let normalized = word.lowercased()
        return builtinEnglishWords.contains(normalized) || userEnglishWords.contains(normalized)
    }

    @discardableResult
    func addRussian(_ word: String) -> Bool {
        add(word, to: &userRussianWords, builtin: builtinRussianWords, key: russianKey)
    }

    @discardableResult
    func addEnglish(_ word: String) -> Bool {
        add(word, to: &userEnglishWords, builtin: builtinEnglishWords, key: englishKey)
    }

    func removeRussian(_ word: String) {
        userRussianWords.removeAll { $0 == word }
        defaults.set(userRussianWords, forKey: russianKey)
    }

    func removeEnglish(_ word: String) {
        userEnglishWords.removeAll { $0 == word }
        defaults.set(userEnglishWords, forKey: englishKey)
    }

    private func add(_ word: String, to list: inout [String], builtin: [String], key: String) -> Bool {
        let normalized = word.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalized.isEmpty, !list.contains(normalized), !builtin.contains(normalized) else { return false }
        list.append(normalized)
        defaults.set(list, forKey: key)
        return true
    }

    /// Reads a bundled exception list: one lowercase word per line, `#`
    /// comments and blank lines ignored.
    private static func loadBuiltin(_ resource: String) -> [String] {
        guard let url = Bundle.main.url(forResource: resource, withExtension: "txt"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return [] }
        return text.split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
            .filter { !$0.isEmpty && !$0.hasPrefix("#") }
    }
}
