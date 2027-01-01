/// Pure correction logic for the voice transcript fixer.
///
/// This library has no Flutter or web dependencies so it can be unit
/// tested on any platform (see `test/fixer_test.dart`). The UI in
/// `main.dart` imports it; custom-term persistence stays in `main.dart`.
library;

import 'dart:convert';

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
  '吉特拉布': 'GitLab',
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
  '库伯内特斯': 'Kubernetes',
  '瑞迪斯': 'Redis',
  '蒙哥迪比': 'MongoDB',
  '泰尔文德': 'Tailwind',
  '诺德杰艾斯': 'Node.js',
  '尼克斯特杰艾斯': 'Next.js',
  '苏帕贝斯': 'Supabase',
  '韦伯索克特': 'WebSocket',
  '格拉夫丘艾尔': 'GraphQL',
  '普里斯马': 'Prisma',
  '拉拉维尔': 'Laravel',
  '斯普林布特': 'Spring Boot',
  '迈艾斯丘艾尔': 'MySQL',
  '埃斯丘艾尔艾特': 'SQLite',
  '法斯特艾皮艾': 'FastAPI',
  '波斯特格瑞斯丘艾尔': 'PostgreSQL',
  '伊拉斯提克瑟奇': 'Elasticsearch',
  '泰拉福姆': 'Terraform',
  '韦伯派克': 'Webpack',
  '埃斯林特': 'ESLint',
  '普雷提尔': 'Prettier',
  '斯维尔特': 'Svelte',
  '安古拉': 'Angular',
};

class FixChange {
  FixChange(this.from, this.to);
  final String from;
  final String to;
  int count = 0;
}

/// One piece of the corrected output: either untouched text or a
/// corrected term. Joining every segment's [text] reproduces
/// [FixResult.output]; the UI highlights segments where
/// [isCorrection] is true so users can spot what changed inline.
class FixSegment {
  FixSegment(this.text, {this.isCorrection = false});
  final String text;
  final bool isCorrection;
}

class FixResult {
  FixResult(this.output, this.hits, this.changes, this.segments);
  final String output;
  final int hits;
  final List<FixChange> changes;
  final List<FixSegment> segments;
}

/// 最长词条优先的单趟扫描替换。
/// 坑：「吉特哈布」包含「吉特」、「威吉特」也含「吉特」，
/// 必须先匹配长词条，否则会出「Git哈布」「威Git特」。
/// 单趟扫描还保证替换后的文本不会被二次匹配。
FixResult fixTranscript(String input, Map<String, String> dictionary) {
  final keys = dictionary.keys.toList()
    ..sort((a, b) => b.length.compareTo(a.length));
  final buffer = StringBuffer();
  final plain = StringBuffer();
  final segments = <FixSegment>[];
  final changeMap = <String, FixChange>{};
  var hits = 0;
  var i = 0;

  void flushPlain() {
    if (plain.isEmpty) return;
    segments.add(FixSegment(plain.toString()));
    plain.clear();
  }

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
      plain.write(input[i]);
      i++;
    } else {
      final key = matched;
      final to = dictionary[key]!;
      buffer.write(to);
      flushPlain();
      segments.add(FixSegment(to, isCorrection: true));
      hits++;
      changeMap.putIfAbsent(key, () => FixChange(key, to)).count++;
      i += key.length;
    }
  }
  flushPlain();
  return FixResult(
    buffer.toString(),
    hits,
    changeMap.values.toList(),
    segments,
  );
}

const String kDemoSentence =
    '我用弗拉特写页面，扣得克斯负责写代码，泰尔斯凯尔连回家里的机器，'
    '代码推到吉特哈布，用沃克特瑞开分支。';

/// 自定义词条导出：按键排序的 JSON，方便存档或换设备时导入。
String encodeCustomTerms(Map<String, String> terms) {
  final keys = terms.keys.toList()..sort();
  final sorted = {for (final k in keys) k: terms[k]};
  return const JsonEncoder.withIndent('  ').convert(sorted);
}

/// 解析导入的自定义词条 JSON。格式不对（不是 JSON 对象）返回 null；
/// 空键、空值、键值相同、非字符串值的条目直接丢弃，宁可少导不可错导。
Map<String, String>? parseCustomTerms(String raw) {
  Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } catch (_) {
    return null;
  }
  if (decoded is! Map) return null;
  final terms = <String, String>{};
  for (final entry in decoded.entries) {
    final from = entry.key.toString().trim();
    final value = entry.value;
    if (value is! String) continue;
    final to = value.trim();
    if (from.isEmpty || to.isEmpty || from == to) continue;
    terms[from] = to;
  }
  return terms;
}
