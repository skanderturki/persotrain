import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:persotrain/about_page.dart';
import 'package:persotrain/boxing.dart';
import 'package:persotrain/exercises.dart';
import 'package:persotrain/l10n.dart';
import 'package:persotrain/l10n_ar.dart';
import 'package:persotrain/program.dart';
import 'package:persotrain/program_page.dart';
import 'package:persotrain/tips.dart';

import 'program_test.dart' show allProfiles;

/// Adjacent Dart string literals ('a' 'b' or "a"), joined.
const _lit = r"""(?:'(?:[^'\\]|\\.)*'|"(?:[^"\\]|\\.)*")""";
final _seq = '((?:$_lit\\s*)+)';

String _join(String seq) =>
    RegExp(_lit)
        .allMatches(seq)
        .map((m) => m[0]!.substring(1, m[0]!.length - 1))
        .join()
        .replaceAll(r"\'", "'")
        .replaceAll(r'\n', '\n');

/// The argument text of the call whose "(" is at [open] (balanced, with
/// string contents skipped).
String _args(String src, int open) {
  var depth = 0;
  for (var i = open; i < src.length; i++) {
    final c = src[i];
    if (c == "'" || c == '"') {
      i++;
      while (i < src.length && src[i] != c) {
        if (src[i] == r'\'[0]) i++;
        i++;
      }
    } else if ('([{'.contains(c)) {
      depth++;
    } else if (')]}'.contains(c)) {
      depth--;
      if (depth == 0) return src.substring(open + 1, i);
    }
  }
  return '';
}

/// The first top-level argument (a, b → a).
String _first(String args) {
  var depth = 0;
  for (var i = 0; i < args.length; i++) {
    final c = args[i];
    if (c == "'" || c == '"') {
      i++;
      while (i < args.length && args[i] != c) {
        if (args[i] == r'\'[0]) i++;
        i++;
      }
    } else if ('([{'.contains(c)) {
      depth++;
    } else if (')]}'.contains(c)) {
      depth--;
    } else if (c == ',' && depth == 0) {
      return args.substring(0, i);
    }
  }
  return args;
}

/// English keys written in the code: every literal (or each branch of a
/// condition, each item of a list) in the text argument of tr(…), the
/// About helpers, the wizard title(…), ProgramNote(…), plus named
/// `title:` / `label:` strings and lock-screen messages.
Set<String> keysInCode() {
  final calls = {
    RegExp(r'\btr\('): true,
    RegExp(r'\b_P\('): true,
    RegExp(r'\b_H\('): true,
    RegExp(r'\b_Bullet\('): true,
    RegExp(r'\bProgramNote\('): true,
    RegExp(r'\btitle\('): false, // both arguments
  };
  final named = [
    RegExp("title: $_seq"),
    RegExp("label: $_seq"),
    RegExp('_message = $_seq'),
  ];
  final keys = <String>{};
  for (final f in Directory('lib').listSync().whereType<File>()) {
    if (!f.path.endsWith('.dart') || f.path.contains('l10n_ar')) continue;
    final src = f.readAsStringSync();
    calls.forEach((re, firstOnly) {
      for (final m in re.allMatches(src)) {
        var a = _args(src, m.end - 1);
        if (firstOnly) a = _first(a);
        // Skip the {…} argument maps: their values are not keys.
        a = a.replaceAll(RegExp(r'\{[^{}]*\}\s*$'), '');
        for (final lit in RegExp(_seq).allMatches(a)) {
          keys.add(_join(lit[1]!));
        }
      }
    });
    for (final p in named) {
      for (final m in p.allMatches(src)) {
        keys.add(_join(m[1]!));
      }
    }
  }
  return keys;
}

/// English shown from data: exercises, drills, punches, program parts.
Set<String> keysInData() {
  final days = <String>{};
  final labels = <String>{};
  for (final p in allProfiles()) {
    for (final d in generateProgram(p).days) {
      days.add(d.name);
      labels.addAll(d.missing.map((s) => s.label));
    }
  }
  return {
    for (final e in exerciseLibrary) ...[e.name, e.part],
    ...bodyParts,
    for (final d in boxingDrills) ...[d.name, d.tip],
    for (final m in punchMoves) ...[m.name, m.how],
    for (final (a, b) in goalText.values) ...[a, b],
    for (final (a, b) in experienceText.values) ...[a, b],
    for (final (a, b) in equipmentText.values) ...[a, b],
    ...ageText.values,
    ...areaText.values,
    ...muscleText.values,
    ...healthQuestions,
    ...tipNames.values,
    for (final r in references) r.usedFor,
    ...days,
    ...labels,
    ...moveLabel.values,
    for (final m in muscleText.keys) '${m.name} isolation',
    'Move fast; stop before you slow down',
    'Steady, controlled',
    'slip',
    'roll',
    'pull',
  };
}

/// Strings with no letters ("18–39", "{n} bpm" aside) need no translation.
bool _needsTranslation(String s) =>
    RegExp(r'[A-Za-z]').hasMatch(s.replaceAll(RegExp(r'\{\w+\}'), '')) &&
    s != 'PersoTrain';

void main() {
  test('every English string has an Arabic translation', () {
    final keys = {...keysInCode(), ...keysInData()}.where(_needsTranslation);
    final missing = keys.where((k) => !arStrings.containsKey(k)).toList()
      ..sort();
    if (missing.isNotEmpty) {
      File('build/l10n_missing.txt')
        ..createSync(recursive: true)
        ..writeAsStringSync(missing.join('\n---\n'));
    }
    expect(missing, isEmpty, reason: '${missing.length} missing');
  });

  test('Arabic keeps the placeholders of the English text', () {
    final re = RegExp(r'\{\w+\}');
    arStrings.forEach((en, ar) {
      final a = re.allMatches(en).map((m) => m[0]).toSet();
      final b = re.allMatches(ar).map((m) => m[0]).toSet();
      expect(b, a, reason: en);
    });
  });

  test('Arabic counting: 1, 2, 3–10 and 11+', () {
    String min(int n) => translate('ar', '{n} min', {'n': n});
    expect(min(1), 'دقيقة واحدة');
    expect(min(2), 'دقيقتان');
    expect(min(4), '4 دقائق');
    expect(min(45), '45 دقيقة');
    expect(translate('ar', '{n} min', {'n': '1.5'}), '1.5 دقيقة');
    expect(translate('ar', '{n} days', {'n': 2}), 'يومان');
    expect(translate('ar', '{n} days', {'n': 5}), '5 أيام');
    expect(
      translate('ar', '{n} exercises · about {m} min', {'n': 6, 'm': 42}),
      '6 تمارين · حوالي 42 دقيقة',
    );
    expect(
      translate('ar', '{n} rounds of {t}', {'n': 12, 't': '3:00'}),
      '12 جولة × 3:00',
    );
    // Not a count: "per minute" after a slash.
    expect(translate('ar', '{n} bpm', {'n': 150}), '150 نبضة/دقيقة');
  });

  test('number codes stay left to right inside Arabic', () {
    expect(ltrNumbers('تعني 1-2-3-1 هنا'), 'تعني \u20661-2-3-1\u2069 هنا');
    expect(ltrNumbers('3b-3'), '\u20663b-3\u2069');
    expect(ltrNumbers('تفادٍ-2'), 'تفادٍ-2');
    expect(ltrNumbers('8–12'), '\u20668–12\u2069');
    expect(
      translate('ar', 'Moderate (50–70 %)'),
      'معتدل (\u206650–70\u2069 %)',
    );
  });

  test('translate fills placeholders and falls back to English', () {
    expect(translate('en', 'Round {n}', {'n': 3}), 'Round 3');
    expect(translate('ar', 'not a key {n}', {'n': 1}), 'not a key 1');
    expect(westernDigits('١٢ ديسمبر ٢٠٢٦'), '12 ديسمبر 2026');
  });
}
