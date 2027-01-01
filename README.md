# Voice Transcript Fixer · 语音转录修正器

**Fix garbled technical terms in Chinese voice transcripts — paste, fix, copy.**
**粘贴被语音识别搞乱的转录，一键修正技术术语，复制走。**

[![Live Demo](https://img.shields.io/badge/demo-live-brightgreen)](https://eiddieldj2.github.io/voice-transcript-fixer/)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Flutter Web](https://img.shields.io/badge/Flutter-Web-02569B?logo=flutter)](https://flutter.dev)

👉 **Try it now: https://eiddieldj2.github.io/voice-transcript-fixer/**

No sign-up, no backend, no tracking. Everything runs locally in your browser.
无登录、无后端、无追踪，全部在浏览器本地运行。

## The problem

Chinese developers dictate a lot — to AI coding agents, in meeting notes, in
chat. Speech recognition mangles English technical terms into Chinese
sound-alikes:

> 我用**弗拉特**写页面，**扣得克斯**负责写代码，**泰尔斯凯尔**连回家里的机器，代码推到**吉特哈布**，用**沃克特瑞**开分支。

Every fix is manual, and it breaks your flow dozens of times a day.

## What it does

Paste the transcript, hit **修正 (Fix)**, copy the result:

> 我用**Flutter**写页面，**Codex**负责写代码，**Tailscale**连回家里的机器，代码推到**GitHub**，用**worktree**开分支。

- **Transparent corrections** — corrected terms are highlighted inline in
  the result and also listed as chips (`弗拉特 → Flutter`), never a silent
  edit. You see exactly what changed, and where.
- **Hit count** — tells you how many terms were fixed.
- **Custom terms** — add your own mis-recognition → correct-term pairs.
  They are stored in your browser's `localStorage`, never uploaded, and
  merged over the built-in dictionary. Export them as JSON to the
  clipboard and import on another device.
- **Draft autosave** — the pasted transcript is saved to your browser's
  `localStorage` as you type, so a refresh or accidental tab close doesn't
  lose it. Hitting 清空 (Clear) deletes the draft too.
- **Recent history** — your last few fixes, one click to re-copy.
- **Built-in dictionary** — 75 entries covering Flutter/Dart, Git/GitHub/
  GitLab, AI tools (Codex, ChatGPT, Gemini, OpenAI…), networking
  (Tailscale, VPN, DNS, SSH…), and common dev vocabulary (Kubernetes,
  Redis, MongoDB, Tailwind, Node.js, Next.js, Supabase, WebSocket,
  GraphQL, Prisma, Laravel, Spring Boot, MySQL, SQLite, FastAPI,
  PostgreSQL, Elasticsearch, Terraform, Webpack, ESLint, Prettier,
  Svelte, Angular…).

## Examples 示例

More dictation sentences the built-in dictionary fixes today (hit counts
verified against the replacement logic; ordinary Chinese text is left
untouched — 0 hits):

| Garbled transcript 误识别原文 | Fixed 修正后 | Hits |
| --- | --- | --- |
| 把服务**迪普罗伊**到**库伯内特斯**，缓存用**瑞迪斯**，数据库用**蒙哥迪比**。 | 把服务 **deploy** 到 **Kubernetes**，缓存用 **Redis**，数据库用 **MongoDB**。 | 4 |
| 让**埃金特**先写**普朗普特**，再用**查特吉皮提**和**杰米奈**对比一下。 | 让 **agent** 先写 **prompt**，再用 **ChatGPT** 和 **Gemini** 对比一下。 | 4 |
| **科特林**和**格拉德尔**在**乌班图**上跑，**麦克欧斯**上调**艾欧斯**的包。 | **Kotlin** 和 **Gradle** 在 **Ubuntu** 上跑，**macOS** 上调 **iOS** 的包。 | 5 |

Heard a term get mangled differently? That real sample is exactly what the
dictionary needs — see [Contributing](#contributing) below.
你听到的误识别写法不一样？那正是词典需要的真实样本，见下方 Contributing。

## How it works

A local dictionary plus **longest-match-first, single-pass replacement**.

The ordering matters: `吉特哈布` (GitHub) contains `吉特` (Git), and `威吉特`
(widget) contains it too. Matching shortest-first would produce `Git哈布`
and `威Git特`. The scanner walks the text once, always trying the longest
dictionary entry first, and never re-scans replaced text — so corrections
can't cascade into each other.

### Dictionary philosophy: 宁可少修，不可错修

*Better to miss a fix than to make a wrong one.*

- Only **unambiguous long entries** are built in. Two-character entries
  (e.g. `吉特` → Git) are false-positive risks in normal Chinese text and
  are only added after real voice verification.
- Names and already-correct terms are excluded.
- Homophones that need context are left for an AI polish pass, not guessed.

## Contributing

The dictionary grows from **real samples**. If voice transcription has
mangled a term for you,
[open a dictionary-sample issue](../../issues/new?template=dictionary-sample.yml)
with:

1. The garbled text as recognized （误识别写法）
2. The term you actually said （正确术语）
3. Which app/engine produced it, if you know

Real samples go straight into the dictionary. See
[CONTRIBUTING.md](CONTRIBUTING.md) for details.

## Run locally

```bash
flutter pub get
flutter run -d chrome
flutter test   # replacement-logic unit tests
```

## Deploy

Pushing to `main` builds and publishes to GitHub Pages via GitHub Actions
(Settings → Pages → Source: GitHub Actions). The workflow derives the
`--base-href` from the repository name automatically.

## Roadmap

- [ ] More dictionary entries from real user samples
- [ ] Optional AI polish pass (bring your own API key) for homophones
- [x] Import/export custom terms (clipboard JSON)
- [ ] PWA install support

## License

[MIT](LICENSE) © 2026 eid liu
