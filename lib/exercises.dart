import 'dart:math';

import 'exercise_info.dart';

class Exercise {
  final String name;
  final String part;
  final int sets;
  final String reps; // e.g. "12", "8–12" or "45 s"

  /// Rest between sets set by a program; otherwise derived from the reps.
  final int? rest;

  /// Effort cue from a program, e.g. "Stop 2 reps before failure".
  final String? note;

  const Exercise(
    this.name,
    this.part,
    this.sets,
    this.reps, {
    this.rest,
    this.note,
  });

  String get prescription => '$sets × $reps';

  bool get isHold => reps.endsWith(' s') || reps.endsWith('side');
  int get _repCount => int.tryParse(reps) ?? 12;

  /// Rest between sets (seconds): heavy, low-rep work needs the longest.
  int get restBetweenSets {
    if (rest != null) return rest!;
    if (isHold) return 45;
    final r = _repCount;
    if (r <= 6) return 150;
    if (r <= 8) return 120;
    if (r <= 12) return 90;
    return 60;
  }

  /// Rest after the last set, before moving to the next exercise.
  int get restAfter => restBetweenSets + 60;
}

/// "45 s", "1 min", "1.5 min", "2 min".
String formatRest(int seconds) {
  if (seconds < 60) return '$seconds s';
  final m = seconds / 60;
  return m == m.roundToDouble()
      ? '${m.round()} min'
      : '${m.toStringAsFixed(1)} min';
}

const bodyParts = [
  'Chest',
  'Back',
  'Shoulders',
  'Biceps',
  'Triceps',
  'Legs',
  'Glutes',
  'Core',
];

const exerciseLibrary = <Exercise>[
  // Chest
  Exercise('Bench Press', 'Chest', 4, '8'),
  Exercise('Incline Dumbbell Press', 'Chest', 3, '10'),
  Exercise('Dumbbell Fly', 'Chest', 3, '12'),
  Exercise('Cable Crossover', 'Chest', 3, '12'),
  Exercise('Push-Ups', 'Chest', 3, '15'),
  Exercise('Chest Dips', 'Chest', 3, '10'),
  Exercise('Machine Chest Press', 'Chest', 3, '12'),
  // Back
  Exercise('Pull-Ups', 'Back', 4, '8'),
  Exercise('Lat Pulldown', 'Back', 3, '10'),
  Exercise('Barbell Row', 'Back', 4, '8'),
  Exercise('Seated Cable Row', 'Back', 3, '12'),
  Exercise('One-Arm Dumbbell Row', 'Back', 3, '10'),
  Exercise('Deadlift', 'Back', 4, '5'),
  Exercise('Face Pulls', 'Back', 3, '15'),
  // Shoulders
  Exercise('Overhead Press', 'Shoulders', 4, '8'),
  Exercise('Dumbbell Shoulder Press', 'Shoulders', 3, '10'),
  Exercise('Lateral Raise', 'Shoulders', 3, '15'),
  Exercise('Front Raise', 'Shoulders', 3, '12'),
  Exercise('Rear Delt Fly', 'Shoulders', 3, '15'),
  Exercise('Arnold Press', 'Shoulders', 3, '10'),
  Exercise('Upright Row', 'Shoulders', 3, '12'),
  // Biceps
  Exercise('Barbell Curl', 'Biceps', 3, '10'),
  Exercise('Dumbbell Curl', 'Biceps', 3, '12'),
  Exercise('Hammer Curl', 'Biceps', 3, '12'),
  Exercise('Preacher Curl', 'Biceps', 3, '10'),
  Exercise('Cable Curl', 'Biceps', 3, '12'),
  Exercise('Concentration Curl', 'Biceps', 3, '10'),
  // Triceps
  Exercise('Tricep Pushdown', 'Triceps', 3, '12'),
  Exercise('Skull Crushers', 'Triceps', 3, '10'),
  Exercise('Overhead Tricep Extension', 'Triceps', 3, '12'),
  Exercise('Close-Grip Bench Press', 'Triceps', 3, '8'),
  Exercise('Bench Dips', 'Triceps', 3, '15'),
  Exercise('Tricep Kickback', 'Triceps', 3, '12'),
  // Legs
  Exercise('Back Squat', 'Legs', 4, '8'),
  Exercise('Leg Press', 'Legs', 3, '12'),
  Exercise('Walking Lunges', 'Legs', 3, '12'),
  Exercise('Leg Extension', 'Legs', 3, '15'),
  Exercise('Leg Curl', 'Legs', 3, '12'),
  Exercise('Romanian Deadlift', 'Legs', 3, '10'),
  Exercise('Standing Calf Raise', 'Legs', 4, '15'),
  Exercise('Goblet Squat', 'Legs', 3, '12'),
  // Glutes
  Exercise('Hip Thrust', 'Glutes', 4, '10'),
  Exercise('Glute Bridge', 'Glutes', 3, '15'),
  Exercise('Bulgarian Split Squat', 'Glutes', 3, '10'),
  Exercise('Cable Kickback', 'Glutes', 3, '15'),
  Exercise('Step-Ups', 'Glutes', 3, '12'),
  Exercise('Sumo Deadlift', 'Glutes', 3, '8'),
  // Core
  Exercise('Plank', 'Core', 3, '45 s'),
  Exercise('Crunches', 'Core', 3, '20'),
  Exercise('Hanging Leg Raise', 'Core', 3, '12'),
  Exercise('Russian Twist', 'Core', 3, '20'),
  Exercise('Cable Crunch', 'Core', 3, '15'),
  Exercise('Ab Wheel Rollout', 'Core', 3, '10'),
  Exercise('Side Plank', 'Core', 3, '30 s'),
  // Home, balance and power (used by the weekly program)
  Exercise('Bodyweight Squat', 'Legs', 3, '15'),
  Exercise('Split Squat', 'Legs', 3, '10'),
  Exercise('Single-Leg Romanian Deadlift', 'Legs', 3, '10'),
  Exercise('Inverted Row', 'Back', 3, '10'),
  Exercise('Band Row', 'Back', 3, '15'),
  Exercise('Band Pulldown', 'Back', 3, '15'),
  Exercise('Pike Push-Up', 'Shoulders', 3, '8'),
  Exercise('Incline Push-Up', 'Chest', 3, '12'),
  Exercise('Band Pull-Apart', 'Shoulders', 3, '15'),
  Exercise('Diamond Push-Up', 'Triceps', 3, '10'),
  Exercise('Band Curl', 'Biceps', 3, '15'),
  Exercise('Fast Sit-to-Stand', 'Legs', 3, '5'),
  Exercise('Fast Step-Up', 'Legs', 3, '5'),
  Exercise('Single-Leg Stand', 'Core', 2, '30 s'),
  Exercise('Heel-to-Toe Walk', 'Core', 2, '30 s'),
];

/// Exercises the quick workout picks from: power and balance moves are
/// only used by the weekly program.
Iterable<Exercise> get quickLibrary => exerciseLibrary.where((e) {
  final m = exerciseInfo[e.name]?.move;
  return m != Move.power && m != Move.balance;
});

/// Picks [count] exercises spread as evenly as possible across [parts].
List<Exercise> pickWorkout(Set<String> parts, {int count = 10, Random? rng}) {
  rng ??= Random();
  final ordered = bodyParts.where(parts.contains).toList();
  final pools = {
    for (final p in ordered)
      p: quickLibrary.where((e) => e.part == p).toList()..shuffle(rng),
  };
  final total = pools.values.fold<int>(0, (n, l) => n + l.length);
  final target = min(count, total);

  // Round-robin across parts so each one gets a fair share.
  final picked = <Exercise>[];
  var i = 0;
  while (picked.length < target) {
    final pool = pools[ordered[i % ordered.length]]!;
    if (pool.isNotEmpty) picked.add(pool.removeLast());
    i++;
  }
  sortForSession(picked);
  return picked;
}

/// Multi-joint lifts first (they gain most when done early, ACSM 2026),
/// then single-joint and core work; body-part order within each group.
void sortForSession(List<Exercise> list) {
  int rank(Exercise e) {
    final info = exerciseInfo[e.name];
    if (info == null) return 1;
    if (info.move == Move.core) return 2;
    return info.compound ? 0 : 1;
  }

  // List.sort is not stable; break ties by original position.
  final pos = {for (var i = 0; i < list.length; i++) list[i]: i};
  list.sort((a, b) {
    final r = rank(a) - rank(b);
    if (r != 0) return r;
    final p = bodyParts.indexOf(a.part) - bodyParts.indexOf(b.part);
    return p != 0 ? p : pos[a]! - pos[b]!;
  });
}

/// A random exercise to swap in for [workout][index]: same body part if
/// possible, otherwise any of [parts]; never one already in the workout.
/// Returns null when there is nothing left to swap in.
Exercise? replacementFor(
  List<Exercise> workout,
  int index,
  Set<String> parts, {
  Random? rng,
}) {
  rng ??= Random();
  final used = workout.map((e) => e.name).toSet();
  final current = workout[index];
  bool free(Exercise e) => !used.contains(e.name);
  var pool = quickLibrary
      .where((e) => e.part == current.part && free(e))
      .toList();
  if (pool.isEmpty) {
    pool = quickLibrary
        .where((e) => parts.contains(e.part) && free(e))
        .toList();
  }
  return pool.isEmpty ? null : pool[rng.nextInt(pool.length)];
}
