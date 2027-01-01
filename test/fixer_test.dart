import 'package:flutter_test/flutter_test.dart';
import 'package:voice_transcript_fixer/fixer.dart';

void main() {
  group('fixTranscript with the built-in dictionary', () {
    test('demo sentence fixes 5 terms', () {
      final result = fixTranscript(kDemoSentence, kDictionary);

      expect(result.hits, 5);
      expect(
        result.output,
        '我用Flutter写页面，Codex负责写代码，Tailscale连回家里的机器，'
        '代码推到GitHub，用worktree开分支。',
      );
    });

    test('longest match wins: 威吉特 and 吉特哈布 are not split', () {
      // Both contain 吉特 (Git); shortest-first matching would produce
      // 威Git特 / Git哈布.
      final result = fixTranscript('威吉特推到吉特哈布', kDictionary);

      expect(result.hits, 2);
      expect(result.output, 'widget推到GitHub');
    });

    test('ordinary Chinese text is left untouched (0 hits)', () {
      const input = '今天天气不错，我们下午去公园散步，顺便买点水果。';
      final result = fixTranscript(input, kDictionary);

      expect(result.hits, 0);
      expect(result.output, input);
      expect(result.changes, isEmpty);
    });

    test('newer long entries fix GitLab/Kubernetes/Redis/Node.js', () {
      final result = fixTranscript(
        '代码在吉特拉布，库伯内特斯里跑瑞迪斯，诺德杰艾斯写接口',
        kDictionary,
      );

      expect(result.hits, 4);
      expect(
        result.output,
        '代码在GitLab，Kubernetes里跑Redis，Node.js写接口',
      );
    });

    test('segments join back to output and mark corrections', () {
      final result = fixTranscript(kDemoSentence, kDictionary);

      expect(result.segments.map((s) => s.text).join(), result.output);
      final corrected =
          result.segments.where((s) => s.isCorrection).toList();
      expect(corrected, hasLength(result.hits));
      expect(
        corrected.map((s) => s.text),
        ['Flutter', 'Codex', 'Tailscale', 'GitHub', 'worktree'],
      );
    });

    test('untouched text is a single plain segment', () {
      const input = '今天天气不错，我们下午去公园散步。';
      final result = fixTranscript(input, kDictionary);

      expect(result.segments, hasLength(1));
      expect(result.segments.single.text, input);
      expect(result.segments.single.isCorrection, isFalse);
    });

    test('repeated terms count every hit but one change entry', () {
      final result = fixTranscript('弗拉特和弗拉特', kDictionary);

      expect(result.hits, 2);
      expect(result.changes, hasLength(1));
      expect(result.changes.single.count, 2);
    });
  });

  group('custom terms', () {
    test('custom terms merge over the built-in dictionary', () {
      final dictionary = {...kDictionary, '我的项目': 'MyProject'};
      final result = fixTranscript('打开我的项目，用弗拉特写', dictionary);

      expect(result.hits, 2);
      expect(result.output, '打开MyProject，用Flutter写');
    });

    test('a custom term overrides a built-in entry', () {
      final dictionary = {...kDictionary, '弗拉特': 'Flutter (custom)'};
      final result = fixTranscript('用弗拉特写页面', dictionary);

      expect(result.output, '用Flutter (custom)写页面');
    });
  });

  test('built-in dictionary stays at the documented size', () {
    // README documents 75 entries; update both together.
    expect(kDictionary.length, 75);
  });

  test('backend/database entries fix, FastAPI wins over API substring', () {
    // 法斯特艾皮艾 contains 艾皮艾 (API); longest-match-first must
    // produce FastAPI, not 法斯特API.
    final result = fixTranscript(
      '后端用法斯特艾皮艾加迈艾斯丘艾尔，本地缓存用埃斯丘艾尔艾特，'
      '实时消息走韦伯索克特',
      kDictionary,
    );

    expect(result.hits, 4);
    expect(
      result.output,
      '后端用FastAPI加MySQL，本地缓存用SQLite，实时消息走WebSocket',
    );
  });

  test('frontend-tooling entries fix Webpack/ESLint/Prettier/Svelte', () {
    final result = fixTranscript(
      '打包用韦伯派克，检查靠埃斯林特，格式化交给普雷提尔，页面是斯维尔特写的',
      kDictionary,
    );

    expect(result.hits, 4);
    expect(
      result.output,
      '打包用Webpack，检查靠ESLint，格式化交给Prettier，页面是Svelte写的',
    );
  });

  group('custom term import/export', () {
    test('encode then parse round-trips', () {
      const terms = {'扣密特': 'commit', '我的项目': 'MyProject'};
      expect(parseCustomTerms(encodeCustomTerms(terms)), terms);
    });

    test('invalid JSON or non-object returns null', () {
      expect(parseCustomTerms('not json'), isNull);
      expect(parseCustomTerms('[1, 2]'), isNull);
    });

    test('empty, identical and non-string entries are dropped', () {
      final parsed = parseCustomTerms(
        '{"扣密特": "commit", "": "x", "同": "同", "数": 1, " 空 ": " y "}',
      );
      expect(parsed, {'扣密特': 'commit', '空': 'y'});
    });
  });
}
