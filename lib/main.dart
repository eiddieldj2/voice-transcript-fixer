import 'dart:convert';
import 'dart:html' as html;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 语音转录修正器
/// 粘贴被语音识别搞乱的转录 → 本地词典修正 → 复制走。
/// 无登录、无后端。内置词典只收无歧义的长词条（档 1），
/// 2 字短词条口述验证后再加，宁可少修不可错修。
/// 用户可添加自己的词条，存在浏览器 localStorage，不上传。
void main() => runApp(const FixerApp());

/// 误识别写法 → 正确术语。同一术语的多个候选写法都保留，
/// 哪个被真实转录命中就留哪个。
const Map<String, String> kDictionary = {
  '弗拉特': 'Flutter',
  '福拉特': 'Flutter',
  '威吉特': 'widget',
  '吉特哈布': 'GitHub',
  '哥特哈布': 'GitHub',
  '吉哈布': 'GitHub',
  '盖特哈伯': 'GitHub',
  '扣密特': 'commit',
  '布兰奇': 'branch',
  '沃克特瑞': 'worktree',
  '沃克垂': 'worktree',
  '扣得克斯': 'Codex',
  '考德克斯': 'Codex',
  '安提格拉维蒂': 'Antigravity',
  '安替格拉维蒂': 'Antigravity',
  '欧朋艾': 'OpenAI',
  '欧盆AI': 'OpenAI',
  '查特吉皮提': 'ChatGPT',
  '杰米奈': 'Gemini',
  '杰米尼': 'Gemini',
  '普朗普特': 'prompt',
  '埃金特': 'agent',
  '泰尔斯凯尔': 'Tailscale',
  '泰斯克尔': 'Tailscale',
  '威二瑞': 'v2ray',
  '埃克斯瑞': 'Xray',
  '威皮恩': 'VPN',
  '迪恩埃斯': 'DNS',
  '埃斯埃斯艾池': 'SSH',
  '艾皮艾': 'API',
  '哈特普': 'HTTP',
  '埃斯迪凯': 'SDK',
  '迪普罗伊': 'deploy',
  '里纳克斯': 'Linux',
  '乌班图': 'Ubuntu',
  '麦克欧斯': 'macOS',
  '艾欧斯': 'iOS',
  '瑞斯特': 'Rust',
  '泰普斯克瑞普特': 'TypeScript',
  '杰瓦斯克瑞普特': 'JavaScript',
  '瑞艾克特': 'React',
  '艾迪伊': 'IDE',
  '威爱斯扣的': 'VS Code',
  '维埃斯扣德': 'VS Code',
  '科特林': 'Kotlin',
  '格拉德尔': 'Gradle',
  '克劳德弗莱尔': 'Cloudflare',
  '奥拉克尔': 'Oracle',
  '维莱斯': 'VLESS',
  '影子火箭': 'Shadowrocket',
  '麦克迷你': 'Mac mini',
};

const String _kCustomTermsKey = 'custom_terms_v1';

Map<String, String> loadCustomTerms() {
  try {
    final raw = html.window.localStorage[_kCustomTermsKey];
    if (raw == null || raw.isEmpty) return {};
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return decoded.map((k, v) => MapEntry(k, v.toString()));
  } catch (_) {
    return {};
  }
}

void saveCustomTerms(Map<String, String> terms) {
  try {
    html.window.localStorage[_kCustomTermsKey] = jsonEncode(terms);
  } catch (_) {
    // localStorage 不可用时静默失败，本次会话内仍然生效。
  }
}

class FixChange {
  FixChange(this.from, this.to);
  final String from;
  final String to;
  int count = 0;
}

class FixResult {
  FixResult(this.output, this.hits, this.changes);
  final String output;
  final int hits;
  final List<FixChange> changes;
}

/// 最长词条优先的单趟扫描替换。
/// 坑：「吉特哈布」包含「吉特」、「威吉特」也含「吉特」，
/// 必须先匹配长词条，否则会出「Git哈布」「威Git特」。
/// 单趟扫描还保证替换后的文本不会被二次匹配。
FixResult fixTranscript(String input, Map<String, String> dictionary) {
  final keys = dictionary.keys.toList()
    ..sort((a, b) => b.length.compareTo(a.length));
  final buffer = StringBuffer();
  final changeMap = <String, FixChange>{};
  var hits = 0;
  var i = 0;
  while (i < input.length) {
    String? matched;
    for (final key in keys) {
      if (input.startsWith(key, i)) {
        matched = key;
        break;
      }
    }
    if (matched == null) {
      buffer.write(input[i]);
      i++;
    } else {
      final key = matched;
      final to = dictionary[key]!;
      buffer.write(to);
      hits++;
      changeMap.putIfAbsent(key, () => FixChange(key, to)).count++;
      i += key.length;
    }
  }
  return FixResult(buffer.toString(), hits, changeMap.values.toList());
}

const String kDemoSentence =
    '我用弗拉特写页面，扣得克斯负责写代码，泰尔斯凯尔连回家里的机器，'
    '代码推到吉特哈布，用沃克特瑞开分支。';

class FixerApp extends StatelessWidget {
  const FixerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '语音转录修正器',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const FixerPage(),
    );
  }
}

class FixerPage extends StatefulWidget {
  const FixerPage({super.key});

  @override
  State<FixerPage> createState() => _FixerPageState();
}

class _FixerPageState extends State<FixerPage> {
  final _input = TextEditingController();
  final _customFrom = TextEditingController();
  final _customTo = TextEditingController();
  FixResult? _result;
  final List<String> _recent = [];
  Map<String, String> _customTerms = {};

  @override
  void initState() {
    super.initState();
    _customTerms = loadCustomTerms();
  }

  Map<String, String> get _dictionary => {...kDictionary, ..._customTerms};

  void _fix() {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    final result = fixTranscript(text, _dictionary);
    setState(() {
      _result = result;
      _recent.insert(0, result.output);
      if (_recent.length > 5) _recent.removeLast();
    });
  }

  void _addCustomTerm() {
    final from = _customFrom.text.trim();
    final to = _customTo.text.trim();
    if (from.isEmpty || to.isEmpty || from == to) return;
    setState(() {
      _customTerms = {..._customTerms, from: to};
      _customFrom.clear();
      _customTo.clear();
    });
    saveCustomTerms(_customTerms);
  }

  void _removeCustomTerm(String from) {
    setState(() {
      _customTerms = {..._customTerms}..remove(from);
    });
    saveCustomTerms(_customTerms);
  }

  Future<void> _copy() async {
    final result = _result;
    if (result == null) return;
    await Clipboard.setData(ClipboardData(text: result.output));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('已复制修正后的文本')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return Scaffold(
      appBar: AppBar(title: const Text('语音转录修正器')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '粘贴被语音识别搞乱的转录，一键修正技术术语。'
                  '内置词典 ${kDictionary.length} 条'
                  '${_customTerms.isEmpty ? '' : '，我的词条 ${_customTerms.length} 条'}。',
                  style: const TextStyle(fontSize: 15),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _input,
                  minLines: 4,
                  maxLines: 8,
                  decoration: const InputDecoration(
                    hintText: '把转录文本粘贴到这里…',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    FilledButton.icon(
                      onPressed: _fix,
                      icon: const Icon(Icons.auto_fix_high),
                      label: const Text('修正'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () =>
                          setState(() => _input.text = kDemoSentence),
                      child: const Text('填入示例'),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () => setState(() {
                        _input.clear();
                        _result = null;
                      }),
                      child: const Text('清空'),
                    ),
                  ],
                ),
                if (result != null) ...[
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Chip(label: Text('命中 ${result.hits} 处')),
                      const Spacer(),
                      FilledButton.tonalIcon(
                        onPressed: _copy,
                        icon: const Icon(Icons.copy),
                        label: const Text('复制结果'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: SelectableText(
                      result.output,
                      style: const TextStyle(fontSize: 16, height: 1.5),
                    ),
                  ),
                  if (result.changes.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final c in result.changes)
                          Chip(
                            label: Text(
                              '${c.from} → ${c.to}'
                              '${c.count > 1 ? ' ×${c.count}' : ''}',
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
                const SizedBox(height: 24),
                const Text(
                  '我的词条',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                const Text(
                  '把你常被转录搞乱的词加进来，存在这台设备的浏览器里，不上传。',
                  style: TextStyle(fontSize: 13, color: Colors.grey),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _customFrom,
                        decoration: const InputDecoration(
                          hintText: '误识别写法，如 扣密特',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Icon(Icons.arrow_forward, size: 18),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _customTo,
                        decoration: const InputDecoration(
                          hintText: '正确术语，如 commit',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        onSubmitted: (_) => _addCustomTerm(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonal(
                      onPressed: _addCustomTerm,
                      child: const Text('添加'),
                    ),
                  ],
                ),
                if (_customTerms.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final e in _customTerms.entries)
                        Chip(
                          label: Text('${e.key} → ${e.value}'),
                          onDeleted: () => _removeCustomTerm(e.key),
                        ),
                    ],
                  ),
                ],
                if (_recent.length > 1) ...[
                  const SizedBox(height: 24),
                  const Text(
                    '最近修正',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  for (final r in _recent.skip(1))
                    ListTile(
                      dense: true,
                      title: Text(
                        r,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.copy, size: 18),
                        onPressed: () =>
                            Clipboard.setData(ClipboardData(text: r)),
                      ),
                    ),
                ],
                const SizedBox(height: 24),
                const Text(
                  '词典只修无歧义的技术术语；同音词等需要上下文判断的，'
                  '留给 AI 润色。被转录搞乱过的词，欢迎反馈补充。',
                  style: TextStyle(fontSize: 13, color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
