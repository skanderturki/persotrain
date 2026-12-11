/// Logged sets and the "what to lift next time" advice (double progression).
/// See docs/program_design.md, section 4. Pure Dart, no Flutter.
library;

const kgPerLb = 0.45359237;

double lbToKg(double lb) => lb * kgPerLb;
double kgToLb(double kg) => kg / kgPerLb;

/// "42.5", "40", "132.3": at most one decimal, no trailing ".0".
String formatNumber(double v) {
  final r = (v * 10).round() / 10;
  return r == r.roundToDouble() ? '${r.round()}' : r.toStringAsFixed(1);
}

String formatWeight(double kg, {bool lb = false}) => kg == 0
    ? 'Bodyweight'
    : '${formatNumber(lb ? kgToLb(kg) : kg)} ${lb ? 'lb' : 'kg'}';

/// Smallest usual weight step: 2.5 kg / 5 lb for the upper body,
/// 5 kg / 10 lb for the lower body. Returned in kg.
double weightStep({required bool lower, required bool lb}) =>
    lb ? lbToKg(lower ? 10 : 5) : (lower ? 5 : 2.5);

class LoggedSet {
  /// Weight in kg; 0 = bodyweight only.
  final double kg;

  /// Reps, or seconds for timed holds.
  final int reps;

  /// The weight was entered in lb (so steps and prefill use lb).
  final bool lb;

  const LoggedSet(this.kg, this.reps, {this.lb = false});

  Map<String, dynamic> toJson() => {'kg': kg, 'reps': reps, if (lb) 'lb': true};

  factory LoggedSet.fromJson(Map<String, dynamic> j) => LoggedSet(
    (j['kg'] as num).toDouble(),
    j['reps'] as int,
    lb: j['lb'] as bool? ?? false,
  );
}

/// The sets of one exercise in one session.
class ExerciseLog {
  final String exercise;

  /// Start of the session: identifies it.
  final DateTime session;
  final List<LoggedSet> sets;

  const ExerciseLog(this.exercise, this.session, this.sets);

  double get topKg => sets.fold(0.0, (m, s) => s.kg > m ? s.kg : m);

  Map<String, dynamic> toJson() => {
    'exercise': exercise,
    'session': session.toIso8601String(),
    'sets': [for (final s in sets) s.toJson()],
  };

  factory ExerciseLog.fromJson(Map<String, dynamic> j) => ExerciseLog(
    j['exercise'] as String,
    DateTime.parse(j['session'] as String),
    [
      for (final s in j['sets'] as List)
        LoggedSet.fromJson(s as Map<String, dynamic>),
    ],
  );
}

class TrainingLog {
  final List<ExerciseLog> entries;
  TrainingLog([List<ExerciseLog>? entries]) : entries = entries ?? [];

  /// Oldest first.
  List<ExerciseLog> historyOf(String exercise) =>
      entries.where((e) => e.exercise == exercise && e.sets.isNotEmpty).toList()
        ..sort((a, b) => a.session.compareTo(b.session));

  /// The latest session before [before] (so the current one is ignored).
  ExerciseLog? lastOf(String exercise, {DateTime? before}) {
    final h = historyOf(exercise)
        .where((e) => before == null || e.session.isBefore(before));
    return h.isEmpty ? null : h.last;
  }

  /// Adds or replaces the sets of [exercise] in [session].
  void put(ExerciseLog log) {
    entries.removeWhere(
      (e) => e.exercise == log.exercise && e.session == log.session,
    );
    if (log.sets.isNotEmpty) entries.add(log);
  }

  List<dynamic> toJson() => [for (final e in entries) e.toJson()];

  factory TrainingLog.fromJson(List<dynamic> j) => TrainingLog([
    for (final e in j) ExerciseLog.fromJson(e as Map<String, dynamic>),
  ]);
}

/// What the program asks for on one exercise.
class SetTarget {
  final int sets;
  final int minReps;
  final int maxReps;

  /// Timed hold: nothing to load or count.
  final bool hold;

  /// Lower-body lift (bigger weight steps).
  final bool lower;

  const SetTarget({
    required this.sets,
    required this.minReps,
    required this.maxReps,
    this.hold = false,
    this.lower = false,
  });
}

enum AdviceKind { first, addWeight, addRep, keep, hold }

class Advice {
  final AdviceKind kind;

  /// Suggested weight (kg); null = the user picks.
  final double? kg;

  /// Suggested unit for entering the weight.
  final bool lb;

  /// Reps to aim for in the first set.
  final int reps;

  /// No weight progress for 3 sessions in a row.
  final bool stalled;

  const Advice(
    this.kind, {
    this.kg,
    this.lb = false,
    required this.reps,
    this.stalled = false,
  });

  String get text {
    final base = switch (kind) {
      AdviceKind.first =>
        'First time: pick a weight you could lift 2–3 more times at the '
            'end of each set.',
      AdviceKind.addWeight =>
        kg == 0
            ? 'You reached the top of the range: hold a light weight or '
                  'lower more slowly.'
            : 'You reached the top of the range on every set: add weight.',
      AdviceKind.addRep => 'Same weight: aim for one more rep than last time.',
      AdviceKind.keep =>
        'Below the range last time: keep this weight, or go a bit lighter.',
      AdviceKind.hold => 'Hold steady with good form.',
    };
    return stalled
        ? '$base No progress for 3 sessions: an easier week with half the '
              'sets can help.'
        : base;
  }
}

/// Double progression: work up to the top of the rep range on every set,
/// then add the smallest weight step and start again at the bottom.
Advice advise(SetTarget t, List<ExerciseLog> history) {
  if (t.hold) return Advice(AdviceKind.hold, reps: t.minReps);
  if (history.isEmpty) return Advice(AdviceKind.first, reps: t.minReps);

  final last = history.last;
  final lb = last.sets.last.lb;
  final kg = last.topKg;
  final atTop = last.sets.where((s) => s.kg >= kg).toList();
  final stalled =
      history.length >= 3 &&
      history.reversed.take(3).every((e) => (e.topKg - kg).abs() < 1e-6) &&
      !history.reversed
          .take(3)
          .any(
            (e) =>
                e.sets.length >= t.sets &&
                e.sets.every((s) => s.reps >= t.maxReps),
          );

  if (last.sets.length >= t.sets &&
      last.sets.every((s) => s.reps >= t.maxReps)) {
    return Advice(
      AdviceKind.addWeight,
      kg: kg == 0 ? 0 : kg + weightStep(lower: t.lower, lb: lb),
      lb: lb,
      reps: t.minReps,
    );
  }
  if (atTop.any((s) => s.reps < t.minReps)) {
    return Advice(
      AdviceKind.keep,
      kg: kg,
      lb: lb,
      reps: t.minReps,
      stalled: stalled,
    );
  }
  final firstReps = atTop.isEmpty ? t.minReps : atTop.first.reps;
  return Advice(
    AdviceKind.addRep,
    kg: kg,
    lb: lb,
    reps: (firstReps + 1).clamp(t.minReps, t.maxReps),
    stalled: stalled,
  );
}
