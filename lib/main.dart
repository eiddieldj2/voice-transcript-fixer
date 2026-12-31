import 'dart:convert';
import 'dart:html' as html;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'fixer.dart';

/// 语音转录修正器
/// 粘贴被语音识别搞乱的转录 → 本地词典修正 → 复制走。
/// 无登录、无后端。内置词典只收无歧义的长词条（档 1），
/// 2 字短词条口述验证后再加，宁可少修不可错修。
/// 用户可添加自己的词条，存在浏览器 localStorage，不上传。
void main() => runApp(const FixerApp());

const String _kCustomTermsKey = 'custom_terms_v1';
const String _kDraftKey = 'draft_input_v1';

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

/// 输入草稿：粘贴的转录自动存 localStorage，刷新/误关页面不丢失；
/// 点「清空」时输入变空，草稿随之删除。只存本机，不上传。
String loadDraft() {
  try {
    return html.window.localStorage[_kDraftKey] ?? '';
  } catch (_) {
    return '';
  }
}

void saveDraft(String text) {
  try {
    if (text.isEmpty) {
      html.window.localStorage.remove(_kDraftKey);
    } else {
      html.window.localStorage[_kDraftKey] = text;
    }
  } catch (_) {
    // localStorage 不可用时静默失败，本次会话内仍然生效。
  }
}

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
    _input.text = loadDraft();
    _input.addListener(() => saveDraft(_input.text));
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


  Future<void> _exportCustomTerms() async {
    if (_customTerms.isEmpty) return;
    await Clipboard.setData(
      ClipboardData(text: encodeCustomTerms(_customTerms)),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('已复制 ${_customTerms.length} 条自定义词条（JSON）')),
    );
  }

  Future<void> _importCustomTerms() async {
    final controller = TextEditingController();
    final raw = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('导入自定义词条'),
        content: TextField(
          controller: controller,
          minLines: 4,
          maxLines: 8,
          decoration: const InputDecoration(
            hintText: '粘贴导出的 JSON，如 {"扣密特": "commit"}',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('导入'),
          ),
        ],
      ),
    );
    if (raw == null || !mounted) return;
    final parsed = parseCustomTerms(raw);
    if (parsed == null || parsed.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('没解析出词条，请检查 JSON 格式')),
      );
      return;
    }
    setState(() {
      _customTerms = {..._customTerms, ...parsed};
    });
    saveCustomTerms(_customTerms);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('已导入 ${parsed.length} 条自定义词条')),
    );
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
                    child: SelectableText.rich(
                      TextSpan(
                        children: [
                          for (final segment in result.segments)
                            TextSpan(
                              text: segment.text,
                              style: segment.isCorrection
                                  ? TextStyle(
                                      fontWeight: FontWeight.bold,
                                      backgroundColor: Theme.of(context)
                                          .colorScheme
                                          .primaryContainer,
                                    )
                                  : null,
                            ),
                        ],
                      ),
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
                    OutlinedButton.icon(
                      onPressed:
                          _customTerms.isEmpty ? null : _exportCustomTerms,
                      icon: const Icon(Icons.upload, size: 18),
                      label: const Text('导出'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: _importCustomTerms,
                      icon: const Icon(Icons.download, size: 18),
                      label: const Text('导入'),
                    ),
                  ],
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
