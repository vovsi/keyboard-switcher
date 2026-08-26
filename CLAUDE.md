# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

A macOS menu bar utility (plain SwiftPM, no Xcode project) that detects when the
user typed a word under the wrong keyboard layout (English ⇄ Russian, same
physical keys) and auto-corrects it: switches the system input source, deletes
the mistyped word, and retypes it in the intended language.

## Commands

Build and run (from repo root):

```bash
swift build
.build/debug/KeyboardSwitcher
```

Build the distributable `.app` bundle (release, ad-hoc signed):

```bash
./Scripts/build_app.sh
```

Produces `dist/KeyboardSwitcher.app`. No test suite exists in this repo.

Since the app requires Accessibility permission and taps live system-wide
keystrokes, it can't be meaningfully exercised headlessly — verify behavior by
running the built app and typing in a real text field.

After making code changes, rebuild the `.app` and relaunch it automatically
(kill any running instance, `./Scripts/build_app.sh`, `open dist/KeyboardSwitcher.app`)
without waiting to be asked.

## Architecture

Pipeline, one file per stage, all in `Sources/KeyboardSwitcher/`:

1. **`EventTapManager`** — owns a global `CGEventTap` (requires Accessibility
   permission) that observes every keyDown system-wide. Routes letter/punctuation
   keys into a `WordBuffer`, delete keys to `buffer.removeLast()`, and any other
   key (space/return/tab/...) as a word boundary that triggers
   `LayoutFixer.wordFinished`. Ignores its own synthetic events (tagged via
   `synthiticEventMarker`) and Cmd/Ctrl combos.

2. **`WordBuffer`** — accumulates raw keycodes (+ shift/caps state) for the word
   in progress; can render that same keystroke sequence as text under either
   layout via `KeyCodeMap`.

3. **`KeyCodeMap`** — static positional mapping: each physical macOS virtual
   keycode → the character it produces under the English layout and under the
   Russian (ЙЦУКЕН) layout. This positional mapping is the core trick that makes
   layout correction possible (same key, different meaning depending on layout).

4. **`LayoutFixer`** — given a finished word, renders it both ways, looks up
   both readings in `WordDictionary`, and decides whether to correct: not a real
   word in the current layout's reading, or the other reading is dramatically
   more common (`ambiguousRankFactor`). 1-2 letter words use a curated whitelist
   instead of dictionary rank (frequency-list tails are noisy for short strings).
   On correction: switches layout via `InputSourceManager`, then retypes via
   `TextReplacer`.

5. **`WordDictionary`** — loads bundled frequency word lists
   (`Resources/en_words.txt`, `ru_words.txt`, ~30k words each, from
   hermitdave/FrequencyWords). Rank = line number (lower = more common). Bottom
   15% of each list (`noiseCutoffFraction`) is treated as noise, not real words.
   Words absent from the list but valid per `NSSpellChecker` get a rank right at
   the cutoff (handles Russian's large inflection paradigms not fully covered by
   the frequency list).

6. **`InputSourceManager`** — wraps Carbon TIS APIs to read/switch the active
   keyboard input source.

7. **`TextReplacer`** — posts synthetic CGEvents to delete the mistyped word
   (N backspaces) and retype it as literal Unicode text (bypasses whatever
   layout ends up active). Synthetic events are tagged with
   `synthiticEventMarker` so `EventTapManager` doesn't re-buffer its own output.
   Includes `replayKey` to replay a swallowed boundary key (space/tab/return)
   *after* the delete+retype sequence, avoiding a race where the boundary event
   would otherwise land ahead of the synthetic backspaces.

8. **`AppDelegate`** — menu bar UI (status item, enable/disable toggle, last-fix
   display, links to relevant System Settings panes), one-time Accessibility
   permission prompt, and a polling retry (`tryStart`) if the tap couldn't start
   because permission isn't granted yet.

Data flow: `EventTapManager` → `WordBuffer` → `LayoutFixer` (uses `KeyCodeMap`,
`WordDictionary`, `InputSourceManager`) → `TextReplacer` → synthetic CGEvents
back through the same tap (marked to be ignored).

## Key constraints to keep in mind when editing

- Correction only happens on a completed word (word-boundary key), never mid-word.
- The event tap sees raw keycodes, not typed characters — layout-independent by design.
- Any change to synthetic event timing (`syntheticEventGapMicroseconds`,
  `settleGapMicroseconds` in `TextReplacer`) affects reliability across apps
  (web content/Electron are more sensitive to too-fast event bursts).
- Password/secure text fields are never seen — macOS blocks event taps during
  secure input; no special-casing needed or possible.
