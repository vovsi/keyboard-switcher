# KeyboardSwitcher

A tiny macOS menu bar utility that fixes the classic "typed a Russian word
while the keyboard was still in English mode" (or vice versa) mistake —
automatically, as you type.

If you finish typing a word and it isn't a real word in the language your
current keyboard layout produces, but reading the *same physical keys*
under the other layout gives a real word, KeyboardSwitcher assumes you
forgot to switch layout. It then:

1. switches the system keyboard layout for you (English ⇄ Russian), and
2. deletes what you just typed and retypes it correctly, in the layout you meant.

If your layout was already correct, it does nothing.

## Install

A ready-to-run build is in [`dist/KeyboardSwitcher.app`](dist/KeyboardSwitcher.app).

1. Move `KeyboardSwitcher.app` to `/Applications`.
2. It is not notarized/signed by an Apple Developer ID (this is a personal
   tool), so the first time you open it, **right-click → Open** instead of
   double-clicking, then confirm in the Gatekeeper dialog. After that it
   opens normally.
3. On first launch macOS will ask for **Accessibility** permission — this
   is required for the app to see keystrokes system-wide and to correct
   them. Grant it in System Settings → Privacy & Security → Accessibility,
   then relaunch the app (or wait a couple of seconds — it retries
   automatically).
4. Make sure a Russian input source is actually added: System Settings →
   Keyboard → Input Sources → Edit… → add "Russian". KeyboardSwitcher only
   switches between layouts you already have enabled; it can't invent one.
5. You'll see a keyboard icon in the menu bar. That's it — just type
   normally in any app.

The app has no dock icon or window; everything is in the menu bar icon
(enable/disable, last correction made, quick links to the relevant System
Settings panes, quit).

## How it works

Every physical key has a fixed position (e.g. the key that types `t` in
English types `е` in the standard Russian ЙЦУКЕН layout — same key,
different mapping). KeyboardSwitcher's background helper:

- watches raw key codes system-wide (not the characters actually inserted),
- buffers the keys typed since the last space/punctuation/enter as "the
  current word",
- on word boundary, renders that key sequence both as English and as
  Russian text,
- looks both readings up in bundled dictionaries (~30k common words each,
  from the open [hermitdave/FrequencyWords](https://github.com/hermitdave/FrequencyWords)
  frequency lists, MIT licensed),
- if the reading matching your *current* layout isn't a real word but the
  *other* reading is, it switches the system input source and retypes the
  word as literal Unicode text (so the correction doesn't depend on which
  layout ends up active).

## Limitations

- Purely dictionary-based: very short (1-letter) or unusual/slang words may
  not trigger a fix, and in rare cases a real short word in one language
  that's also incidentally a "word" in the other won't be touched (by
  design — that's the safe default).
- Password / secure text fields are never seen by the app — macOS itself
  blocks system-wide keystroke taps during secure input, so this is not a
  workaround, it's the OS protecting you.
- The correction assumes each keystroke inserted exactly one character. An
  app with its own autocomplete/autocorrect (Notes, Mail, some editors)
  that changes text as you type can throw this off occasionally.
- Correction is applied per finished word, not while you're still typing it.

## Rebuilding from source

Requires only Xcode Command Line Tools (no Xcode project, no App Store):

```bash
./Scripts/build_app.sh
```

This produces `dist/KeyboardSwitcher.app`, ad-hoc signed and ready to move
to `/Applications`. Source is plain SwiftPM (`Package.swift` +
`Sources/KeyboardSwitcher`); the two dictionaries live in `Resources/`.

## Uninstall

Quit from the menu bar → delete `KeyboardSwitcher.app` from `/Applications`.
Optionally remove its entry under System Settings → Privacy & Security →
Accessibility.
