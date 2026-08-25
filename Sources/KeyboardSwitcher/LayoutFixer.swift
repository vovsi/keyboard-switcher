import Foundation
import os

private let logger = Logger(subsystem: "com.keyboardswitcher.app", category: "LayoutFixer")

/// Decides whether a just-finished word was typed in the wrong keyboard
/// layout and, if so, switches the layout and retypes the word correctly.
final class LayoutFixer {
    /// Words shorter than this are never auto-corrected: too easy to
    /// misfire on short strings that happen to collide in both alphabets.
    /// 1 lets through real single-letter words ("я", "у", "а", "I", "a");
    /// those are checked against `oneLetterEnglishWords`/`oneLetterRussianWords`
    /// below rather than the frequency dictionaries, since single-character
    /// "words" in those lists are mostly chat-speak noise ("b", "c", "r"...)
    /// with misleadingly low (common) ranks.
    private let minWordLength = 1

    private let oneLetterEnglishWords: Set<String> = ["a", "i"]
    private let oneLetterRussianWords: Set<String> = ["а", "и", "в", "к", "о", "с", "у", "я"]

    /// Frequency-list tails are full of abbreviations and one-off tokens
    /// (e.g. "lf") that technically match but aren't real words. When both
    /// readings of a word are in their respective dictionaries, only
    /// correct if the other-language reading is at least this many times
    /// more common than the current-language one — otherwise leave it
    /// alone, since the current reading is more likely the real word.
    private let ambiguousRankFactor = 3

    private let dictionary = WordDictionary()
    private let inputSource = InputSourceManager()
    let replacer = TextReplacer()

    var isEnabled = true
    /// Called after a correction is made, with a human-readable description.
    var onCorrection: ((String) -> Void)?

    /// Returns true if a correction was made. The caller must then swallow
    /// the boundary key (space/tab/return) that ended the word and replay it
    /// itself via `replacer.replayKey` — forwarding it immediately would
    /// otherwise sometimes land it ahead of the delete+retype sequence this
    /// method just posted (CGEventPost re-enters the HID pipeline behind the
    /// already in-flight boundary event), and one of the backspaces would
    /// eat the boundary character instead of a letter of the mistyped word.
    @discardableResult
    func wordFinished(_ buffer: WordBuffer) -> Bool {
        guard isEnabled, buffer.count >= minWordLength, buffer.hasAlphabetic else { return false }

        let english = buffer.englishText
        let russian = buffer.russianText
        guard !english.isEmpty, !russian.isEmpty else { return false }

        let englishRank: Int?
        let russianRank: Int?
        if buffer.count == 1 {
            englishRank = oneLetterEnglishWords.contains(english) ? 0 : nil
            russianRank = oneLetterRussianWords.contains(russian) ? 0 : nil
        } else {
            englishRank = dictionary.englishRank(of: english)
            russianRank = dictionary.russianRank(of: russian)
        }
        let currentIsRussian = inputSource.isCurrentSourceRussian()
        logger.notice("wordFinished: keys=\(buffer.count, privacy: .public) english=\"\(english, privacy: .public)\"(rank:\(englishRank ?? -1, privacy: .public)) russian=\"\(russian, privacy: .public)\"(rank:\(russianRank ?? -1, privacy: .public)) currentIsRussian=\(currentIsRussian, privacy: .public)")

        if currentIsRussian {
            // The field currently contains `russian`. Correct to English if
            // that's not a real Russian word, or if the English reading is
            // a dramatically more common word (see `ambiguousRankFactor`).
            guard shouldCorrect(from: russianRank, to: englishRank) else { return false }
            guard inputSource.switchToEnglish() else { return false }
            replacer.replace(keystrokeCount: buffer.count, with: english)
            onCorrection?("\(russian) → \(english)")
            return true
        } else {
            // The field currently contains `english`. Correct to Russian if
            // that's not a real English word, or if the Russian reading is
            // a dramatically more common word.
            guard shouldCorrect(from: englishRank, to: russianRank) else { return false }
            guard inputSource.switchToRussian() else { return false }
            replacer.replace(keystrokeCount: buffer.count, with: russian)
            onCorrection?("\(english) → \(russian)")
            return true
        }
    }

    private func shouldCorrect(from: Int?, to: Int?) -> Bool {
        guard let to = to else { return false }
        guard let from = from else { return true }
        return to * ambiguousRankFactor < from
    }
}
