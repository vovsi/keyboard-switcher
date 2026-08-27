import Foundation

/// A user-defined override: whenever the finished word (in whichever layout
/// reading is currently active) equals `from`, replace it with `to`
/// unconditionally, bypassing the dictionary/rank logic entirely. Covers
/// words the frequency dictionary doesn't reliably flip on its own.
struct ForcedCorrection: Codable, Equatable {
    let from: String
    let to: String
}

/// Persists user-defined words that should never be auto-corrected away,
/// keyed by which language's reading is being protected. Covers cases the
/// frequency dictionary doesn't know (informal/technical loanwords, jargon,
/// names) that would otherwise get "corrected" to the other layout's
/// reading. Editable from Settings.
final class ExceptionsStore {
    static let shared = ExceptionsStore()

    private let russianKey = "exceptions.russian"
    private let englishKey = "exceptions.english"
    private let forcedCorrectionsKey = "exceptions.forcedCorrections"
    private let defaults = UserDefaults.standard

    private(set) var russianWords: [String]
    private(set) var englishWords: [String]
    private(set) var forcedCorrections: [ForcedCorrection]

    private init() {
        defaults.register(defaults: [russianKey: ["фтп"], englishKey: []])
        russianWords = defaults.stringArray(forKey: russianKey) ?? []
        englishWords = defaults.stringArray(forKey: englishKey) ?? []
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
        russianWords.contains(word.lowercased())
    }

    func containsEnglish(_ word: String) -> Bool {
        englishWords.contains(word.lowercased())
    }

    @discardableResult
    func addRussian(_ word: String) -> Bool {
        add(word, to: &russianWords, key: russianKey)
    }

    @discardableResult
    func addEnglish(_ word: String) -> Bool {
        add(word, to: &englishWords, key: englishKey)
    }

    func removeRussian(_ word: String) {
        russianWords.removeAll { $0 == word }
        defaults.set(russianWords, forKey: russianKey)
    }

    func removeEnglish(_ word: String) {
        englishWords.removeAll { $0 == word }
        defaults.set(englishWords, forKey: englishKey)
    }

    private func add(_ word: String, to list: inout [String], key: String) -> Bool {
        let normalized = word.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalized.isEmpty, !list.contains(normalized) else { return false }
        list.append(normalized)
        defaults.set(list, forKey: key)
        return true
    }
}
