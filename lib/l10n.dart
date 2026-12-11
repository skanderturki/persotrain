/// English / Arabic.
///
/// Strings are written in English in the code and wrapped in `context.tr`.
/// The English text is the key into the Arabic table (l10n_ar.dart); a
/// missing key falls back to English, and a test checks that every key
/// used in lib/ has a translation.
library;

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import 'l10n_ar.dart';
import 'training_log.dart';

/// The user's choice; [system] follows the phone language.
enum AppLanguage { system, en, ar }

/// Current choice; the app rebuilds when it changes (set from About).
final appLanguage = ValueNotifier(AppLanguage.system);

const supportedLocales = [Locale('en'), Locale('ar')];

/// Picks Arabic for an Arabic phone, English otherwise.
Locale resolveLocale(AppLanguage choice, Locale? device) => switch (choice) {
  AppLanguage.en => const Locale('en'),
  AppLanguage.ar => const Locale('ar'),
  AppLanguage.system =>
    device?.languageCode == 'ar' ? const Locale('ar') : const Locale('en'),
};

/// [en] in language [lang], with `{name}` placeholders filled from [args].
String translate(
  String lang,
  String en, [
  Map<String, Object?> args = const {},
]) {
  var s = lang == 'ar' ? (arStrings[en] ?? en) : en;
  args.forEach((k, v) => s = s.replaceAll('{$k}', '$v'));
  return lang == 'ar' ? ltrNumbers(arabicCounts(s)) : s;
}

/// Arabic nouns after a whole number: 1 → "دقيقة واحدة", 2 → dual,
/// 3–10 → plural, 11 and more → singular ("45 دقيقة"). Each key is the
/// form the Arabic table writes after a number.
const _arCounted = {
  'دقيقة': ('دقيقة واحدة', 'دقيقتان', 'دقائق', 'دقيقة'),
  'أيام': ('يوم واحد', 'يومان', 'أيام', 'يومًا'),
  'تمارين': ('تمرين واحد', 'تمرينان', 'تمارين', 'تمرينًا'),
  'مجموعات': ('مجموعة واحدة', 'مجموعتان', 'مجموعات', 'مجموعة'),
  'جولات': ('جولة واحدة', 'جولتان', 'جولات', 'جولة'),
};

final _arCount = RegExp(
  '(?<![\\d.,])(\\d+) (${_arCounted.keys.join('|')})(?![\\p{L}])',
  unicode: true,
);

String arabicCounts(String s) => s.replaceAllMapped(_arCount, (m) {
  final n = int.parse(m[1]!);
  final (one, two, few, many) = _arCounted[m[2]]!;
  if (n == 1) return one;
  if (n == 2) return two;
  return '$n ${n <= 10 ? few : many}';
});

/// Keeps number ranges and codes ("8–12", "18–39", "1-2-3-1", "3b-3") in
/// left-to-right order inside Arabic text, where they would otherwise be
/// shown reversed ("12–8").
String ltrNumbers(String s) => s.replaceAllMapped(
  RegExp(r'\d[\d.b]*(?:[-–]\d[\d.b]*)+'),
  (m) => '\u2066${m[0]}\u2069',
);

extension Tr on BuildContext {
  String get lang => Localizations.localeOf(this).languageCode;
  bool get isArabic => lang == 'ar';

  /// `context.tr('Round {n}', {'n': 3})`.
  String tr(String en, [Map<String, Object?> args = const {}]) =>
      translate(lang, en, args);

  /// Rest or hold time: "45 s", "1.5 min".
  String restText(int seconds) {
    if (seconds < 60) return tr('{n} s', {'n': seconds});
    final m = seconds / 60;
    final n = m == m.roundToDouble() ? '${m.round()}' : m.toStringAsFixed(1);
    return tr('{n} min', {'n': n});
  }

  /// Reps as stored ("8–12", "45 s", "30 s per side") in this language.
  String repsText(String reps) => isArabic
      ? ltrNumbers(
          reps
              .replaceAll(' s per side', ' ث لكل جانب')
              .replaceAll(RegExp(r' s$'), ' ث'),
        )
      : reps;

  /// "42.5 kg", "132.3 lb", or "Bodyweight" for 0.
  String weightText(double kg, {bool lb = false}) => kg == 0
      ? tr('Bodyweight')
      : '${formatNumber(lb ? kgToLb(kg) : kg)} ${tr(lb ? 'lb' : 'kg')}';

  /// The effort cue a program sets on an exercise (Prescription.effort).
  String effortText(String note) {
    final m = RegExp(r'^Stop (\d+) reps before failure$').firstMatch(note);
    if (m != null) return tr('Stop {n} reps before failure', {'n': m[1]});
    return tr(note);
  }

  /// The tip shown before a logged exercise (see [advise]).
  String adviceText(Advice a) {
    final base = switch (a.kind) {
      AdviceKind.first => tr(
        'First time: pick a weight you could lift 2–3 more times at the '
        'end of each set.',
      ),
      AdviceKind.addWeight =>
        a.kg == 0
            ? tr(
                'You reached the top of the range: hold a light weight or '
                'lower more slowly.',
              )
            : tr('You reached the top of the range on every set: add weight.'),
      AdviceKind.addRep => tr(
        'Same weight: aim for one more rep than last time.',
      ),
      AdviceKind.keep => tr(
        'Below the range last time: keep this weight, or go a bit lighter.',
      ),
      AdviceKind.hold => tr('Hold steady with good form.'),
    };
    return a.stalled
        ? '$base ${tr('No progress for 3 sessions: an easier week with half the sets can help.')}'
        : base;
  }

  /// Dates in this language, always with Western digits.
  String date(DateTime d, String pattern) =>
      westernDigits(DateFormat(pattern, lang).format(d));
}

/// Arabic-Indic and Persian digits → 0–9.
String westernDigits(String s) {
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  final b = StringBuffer();
  for (final r in s.runes) {
    final c = String.fromCharCode(r);
    final i = arabic.indexOf(c);
    final j = persian.indexOf(c);
    b.write(i >= 0 ? '$i' : (j >= 0 ? '$j' : c));
  }
  return b.toString();
}
