import AppKit
import Foundation

/// Loads bundled word-frequency lists and answers "is this a real word, and
/// how common is it?" lookups. Rank is the word's line number in the source
/// list (0 = most frequent); lower is more common.
final class WordDictionary {
    /// Fraction of each list, from the bottom, treated as noise rather than
    /// real words: frequency-list tails are dominated by chat slang,
    /// abbreviations, and one-off tokens ("ye", "lf") that technically
    /// appear but would otherwise block a correction against an actually
    /// common word in the other language.
    private let noiseCutoffFraction = 0.85

    private var englishRanks: [String: Int] = [:]
    private var russianRanks: [String: Int] = [:]
    private var englishCutoff = Int.max
    private var russianCutoff = Int.max

    init() {
        englishRanks = Self.loadRanks(resource: "en_words")
        russianRanks = Self.loadRanks(resource: "ru_words")
        englishCutoff = Int(Double(englishRanks.count) * noiseCutoffFraction)
        russianCutoff = Int(Double(russianRanks.count) * noiseCutoffFraction)
        if englishRanks.isEmpty || russianRanks.isEmpty {
            NSLog("KeyboardSwitcher: word list(s) failed to load — dictionary-based checks are disabled.")
        }
    }

    private static func loadRanks(resource: String) -> [String: Int] {
        guard let url = Bundle.main.url(forResource: resource, withExtension: "txt"),
              let contents = try? String(contentsOf: url, encoding: .utf8) else {
            return [:]
        }
        var ranks: [String: Int] = [:]
        for (index, line) in contents.split(separator: "\n").enumerated() {
            ranks[String(line)] = index
        }
        return ranks
    }

    /// The word's frequency rank, or nil if it isn't in the list at all or
    /// only appears in the noise tail. A word entirely absent from the
    /// 30k-word list (common with Russian's large inflection paradigms —
    /// e.g. "поправь" is missing even though "поправить"/"поправился" are
    /// present) falls back to the system spell checker, which knows far
    /// more word forms; such a word is given a rank right at the cutoff
    /// boundary, since it's confirmed real but not known to be common.
    func englishRank(of word: String) -> Int? {
        rank(of: word, in: englishRanks, cutoff: englishCutoff, languageCode: "en")
    }

    func russianRank(of word: String) -> Int? {
        rank(of: word, in: russianRanks, cutoff: russianCutoff, languageCode: "ru")
    }

    private func rank(of word: String, in ranks: [String: Int], cutoff: Int, languageCode: String) -> Int? {
        if let rank = ranks[word.lowercased()] {
            return rank < cutoff ? rank : nil
        }
        return isValidSpelling(word, languageCode: languageCode) ? cutoff : nil
    }

    private func isValidSpelling(_ word: String, languageCode: String) -> Bool {
        let misspelling = NSSpellChecker.shared.checkSpelling(
            of: word, startingAt: 0, language: languageCode,
            wrap: false, inSpellDocumentWithTag: 0, wordCount: nil
        )
        return misspelling.location == NSNotFound
    }
}
