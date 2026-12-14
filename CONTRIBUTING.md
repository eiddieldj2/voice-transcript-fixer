# Contributing

Thanks for helping make voice transcripts less painful for Chinese developers.

## The most valuable contribution: real garbled samples

The dictionary is built from real mis-recognitions, not guesses. If speech
recognition mangled a technical term for you, open an issue with:

1. **误识别写法** — the garbled text exactly as recognized (e.g. `弗拉特`)
2. **正确术语** — the term you actually said (e.g. `Flutter`)
3. **来源** — which app/engine produced it (WeChat, iOS dictation,
   Whisper, …), if you know

### Dictionary rules

- **宁可少修，不可错修** — better to miss a fix than make a wrong one.
- Long, unambiguous entries are welcome. Two-character entries are risky
  (they appear inside normal Chinese words) and need evidence they don't
  false-positive.
- Don't add names of people, or terms that are already correct in Chinese.
- Multiple sound-alike spellings of the same term are fine — whichever one
  real transcripts hit stays.

## Code contributions

The app is a single-file Flutter Web app (`lib/main.dart`), no third-party
dependencies. Keep it that way unless there's a strong reason.

```bash
flutter pub get
flutter run -d chrome
flutter analyze
```

- Replacement logic must stay **longest-match-first, single-pass**
  (`吉特哈布` contains `吉特`; shortest-first breaks it).
- Test with the demo sentence (5 hits), a widget sentence (2 hits), and a
  plain-Chinese control sentence (0 hits) before opening a PR.
- User data (custom terms) stays in `localStorage`. No backend, no
  tracking, no uploads.

## Pull requests

- One change per PR, with a clear description of what and why.
- Dictionary PRs: cite the real sample the entry came from.
