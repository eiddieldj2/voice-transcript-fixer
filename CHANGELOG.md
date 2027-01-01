# Changelog

All notable changes to this project are documented here.
Format follows [Keep a Changelog](https://keepachangelog.com/).

## [Unreleased]

### Added

- 8 dictionary entries (67 → 75): PostgreSQL, Elasticsearch, Terraform,
  Webpack, ESLint, Prettier, Svelte, Angular — all unambiguous long
  forms, following 宁可少修不可错修； a new unit test covers the
  frontend-tooling entries (Webpack/ESLint/Prettier/Svelte)
- Draft autosave: the input transcript is persisted to `localStorage`
  on every change and restored on page load, so a refresh or accidental
  tab close doesn't lose the pasted text; 清空 (Clear) removes the draft
- Static analysis setup: `analysis_options.yaml` including the official
  `flutter_lints` rule set (new dev dependency), with `avoid_print` and
  `prefer_final_locals` enabled and missing-param/return promoted to
  errors — run `flutter analyze` before pushing
- 8 dictionary entries (59 → 67): WebSocket, GraphQL, Prisma, Laravel,
  Spring Boot, MySQL, SQLite, FastAPI — all unambiguous long forms,
  following 宁可少修不可错修； a new unit test locks the FastAPI/API
  longest-match overlap （法斯特艾皮艾 contains 艾皮艾）
- Custom-term import/export: export copies your terms as sorted JSON to
  the clipboard; import pastes JSON back (merged over existing terms,
  invalid entries dropped). Pure `encodeCustomTerms`/`parseCustomTerms`
  in `lib/fixer.dart` with unit tests (round-trip, invalid input,
  filtering)
- README examples section: three more verified dictation sentences
  (backend/infra, AI tools, mobile/OS — 4/4/5 hits) with before/after,
  plus a direct link to the dictionary-sample issue template from
  Contributing; the feature list now also mentions inline highlighting

- Dictionary-sample issue template
  (`.github/ISSUE_TEMPLATE/dictionary-sample.yml`): a structured form
  collecting 误识别写法 / 正确术语 / 原句 / 来源， so real garbled samples
  arrive with the context needed to judge false-positive risk
- Inline highlighting of corrected terms in the result: `fixTranscript`
  now also returns `segments` (untouched text vs. corrected terms), and
  the UI renders corrected terms bold on a highlighted background so
  changes are visible in place, not only in the chips below
- 8 dictionary entries (51 → 59): GitLab, Kubernetes, Redis, MongoDB,
  Tailwind, Node.js, Next.js, Supabase — all unambiguous long forms,
  following 宁可少修不可错修
- Unit tests for the replacement logic (`test/fixer_test.dart`): demo
  sentence (5 hits), longest-match guard for 威吉特/吉特哈布 (2 hits),
  untouched ordinary text (0 hits), and custom-term merge/override

### Changed

- Extracted the dictionary and `fixTranscript` into `lib/fixer.dart`, a
  pure Dart library with no Flutter/web imports, so the logic is testable
  off the web; the UI in `lib/main.dart` is unchanged

## [1.1.0] - 2026-12-14

### Added

- Professional bilingual README with live demo, features, and roadmap
- MIT license
- CONTRIBUTING guide (dictionary rules: real samples only, 宁可少修不可错修）

## [1.0.0] - 2026-12-12

### Added

- One-screen paste → fix → copy flow
- Built-in dictionary with 51 entries (Flutter/Dart, Git/GitHub, AI tools,
  networking, common dev vocabulary)
- Longest-match-first, single-pass replacement with transparent
  correction chips and hit count
- Example sentence button and recent-fix history
- Custom terms: add/delete your own mis-recognition → correct-term pairs,
  stored in browser `localStorage`, merged over the built-in dictionary
- Dictionary size shown on the page
- GitHub Actions deploy to GitHub Pages (base-href auto-derived)
