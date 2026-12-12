# 语音转录修正器

粘贴被语音识别搞乱的转录文本，一键修正技术术语，复制走。
无登录、纯本地词典。

试一句（应命中 5 处）：

> 我用弗拉特写页面，扣得克斯负责写代码，泰尔斯凯尔连回家里的机器，
> 代码推到吉特哈布，用沃克特瑞开分支。

修正后：

> 我用Flutter写页面，Codex负责写代码，Tailscale连回家里的机器，
> 代码推到GitHub，用worktree开分支。

## 原理

本地词典 + 最长词条优先的单趟扫描替换（「吉特哈布」包含「吉特」，
必须先匹配长词条，否则出「Git哈布」）。词典只收无歧义的长词条；
2 字短词条口述验证后才加，宁可少修不可错修。同音词等需要上下文
判断的，留给 AI 润色。

你被语音转录搞乱过的词，欢迎提 issue 补充，真实样本直接进词典。

## 本地跑

```bash
flutter pub get
flutter run -d chrome
```

## 部署

推 `main` 分支，GitHub Actions 自动构建并发布到 GitHub Pages
（仓库 Settings → Pages → Source 选 GitHub Actions）。
