/// Weekly program generator. Pure Dart, no Flutter.
/// Rules and sources: docs/program_design.md, section 3.
library;

import 'dart:math';

import 'exercise_info.dart';
import 'exercises.dart';
import 'training_log.dart';

enum Goal { health, muscle, strength, function }

enum Experience { beginner, some, experienced }

enum Equipment { gym, dumbbells, bodyweight }

enum AgeBand { under40, from40, from60, from70 }

class UserProfile {
  final Goal goal;
  final int days; // 2–5
  final int minutes; // 30, 45, 60
  final Experience experience;
  final Equipment equipment;
  final bool pullUpBar;
  final AgeBand age;
  final Set<Area> avoid;

  const UserProfile({
    required this.goal,
    required this.days,
    required this.minutes,
    required this.experience,
    required this.equipment,
    required this.age,
    this.pullUpBar = false,
    this.avoid = const {},
  });

  bool get older => age.index >= AgeBand.from60.index;

  /// Power and balance work: the daily-movement goal, or age 60+.
  bool get addsFunction => goal == Goal.function || older;

  /// Full-body sessions only, at most 3 days.
  bool get fullBodyOnly => goal == Goal.function || age == AgeBand.from70;

  int get maxLevel =>
      age == AgeBand.from70 ? min(experience.index, 1) : experience.index;

  Set<Equip> get available => switch (equipment) {
    Equipment.gym => Equip.values.toSet(),
    Equipment.dumbbells => {
      Equip.dumbbell,
      Equip.bodyweight,
      if (pullUpBar) Equip.bar,
    },
    Equipment.bodyweight => {
      Equip.bodyweight,
      Equip.band,
      if (pullUpBar) Equip.bar,
    },
  };

  Map<String, dynamic> toJson() => {
    'goal': goal.name,
    'days': days,
    'minutes': minutes,
    'experience': experience.name,
    'equipment': equipment.name,
    'pullUpBar': pullUpBar,
    'age': age.name,
    'avoid': [for (final a in avoid) a.name],
  };

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
    goal: Goal.values.byName(j['goal'] as String),
    days: j['days'] as int,
    minutes: j['minutes'] as int,
    experience: Experience.values.byName(j['experience'] as String),
    equipment: Equipment.values.byName(j['equipment'] as String),
    pullUpBar: j['pullUpBar'] as bool? ?? false,
    age: AgeBand.values.byName(j['age'] as String),
    avoid: {
      for (final a in (j['avoid'] as List? ?? const [])) Area.values.byName(a),
    },
  );
}

/// Session order: power first, balance last.
enum Role { power, main, second, accessory, core, balance }

class Slot {
  final Move move;
  final Role role;

  /// For isolation slots: the muscle it must train as prime mover.
  final Muscle? muscle;

  const Slot(this.move, this.role, [this.muscle]);
  const Slot.iso(Muscle m) : this(Move.isolation, Role.accessory, m);
  const Slot.core() : this(Move.core, Role.core);

  String get label =>
      muscle != null ? '${muscle!.name} isolation' : moveLabel[move]!;
}

const moveLabel = {
  Move.squat: 'squat',
  Move.hinge: 'hip hinge',
  Move.singleLeg: 'single-leg',
  Move.hPush: 'horizontal push',
  Move.vPush: 'overhead push',
  Move.hPull: 'horizontal pull',
  Move.vPull: 'vertical pull',
  Move.isolation: 'isolation',
  Move.core: 'core',
  Move.balance: 'balance',
  Move.power: 'quick-step power',
};

class Prescription {
  final int sets;
  final int minReps;
  final int maxReps;

  /// Timed holds (seconds); null for rep-based work.
  final int? hold;
  final bool perSide;

  /// Reps to keep in reserve (stop this many before failure).
  final int rir;
  final int rest;

  /// Power work: move as fast as possible with control.
  final bool fast;

  /// Sets for the first two weeks (beginners start lower).
  final int introSets;

  const Prescription({
    required this.sets,
    this.minReps = 0,
    this.maxReps = 0,
    this.hold,
    this.perSide = false,
    required this.rir,
    required this.rest,
    this.fast = false,
    int? introSets,
  }) : introSets = introSets ?? sets;

  Prescription withSets(int n) => Prescription(
    sets: n,
    minReps: minReps,
    maxReps: maxReps,
    hold: hold,
    perSide: perSide,
    rir: rir,
    rest: rest,
    fast: fast,
    introSets: min(introSets, n),
  );

  Prescription withRest(int seconds) => Prescription(
    sets: sets,
    minReps: minReps,
    maxReps: maxReps,
    hold: hold,
    perSide: perSide,
    rir: rir,
    rest: seconds,
    fast: fast,
    introSets: introSets,
  );

  int setsInWeek(int week) => week <= 2 ? introSets : sets;

  /// Seconds of work per set.
  int get work => hold != null ? hold! * (perSide ? 2 : 1) : (fast ? 20 : 40);

  String get label {
    if (hold != null) return '$sets × $hold s${perSide ? ' per side' : ''}';
    final reps = minReps == maxReps ? '$minReps' : '$minReps–$maxReps';
    return '$sets × $reps';
  }

  String get effort => fast
      ? 'Move fast; stop before you slow down'
      : hold != null
      ? 'Steady, controlled'
      : 'Stop $rir reps before failure';
}

class PlannedExercise {
  final Exercise exercise;
  final Slot slot;
  Prescription rx;

  PlannedExercise(this.exercise, this.slot, this.rx);

  ExerciseInfo get info => exerciseInfo[exercise.name]!;

  /// Sets plus rests, and half a minute to change over.
  double get minutes => rx.sets * (rx.work + rx.rest) / 60 + 0.5;
}

class ProgramDay {
  final String name;
  final List<PlannedExercise> exercises = [];

  /// Slots no exercise could fill (equipment, level or joints to avoid).
  final List<Slot> missing = [];

  ProgramDay(this.name);

  double minutes(UserProfile p) =>
      warmUpMinutes(p) + exercises.fold(0.0, (t, x) => t + x.minutes);
}

/// 5 minutes; for 60+ the quick-step power exercise that follows adds to it.
int warmUpMinutes(UserProfile p) => 5;

class Program {
  final UserProfile profile;
  final int seed;
  final List<ProgramDay> days;
  final List<ProgramNote> notes;

  Program(this.profile, this.seed, this.days, this.notes);

  Map<Muscle, double> get weeklySets => weeklySetsOf(days);
}

/// A note shown above the program. [text] is English with `{name}`
/// placeholders filled from [args]; [items] (slot labels) are translated
/// one by one and joined into `{items}`.
class ProgramNote {
  final String text;
  final Map<String, Object> args;
  final List<String> items;
  const ProgramNote(this.text, [this.args = const {}, this.items = const []]);

  /// English, for tests and logs.
  @override
  String toString() {
    var s = text.replaceAll('{items}', items.join(', '));
    args.forEach((k, v) => s = s.replaceAll('{$k}', '$v'));
    return s;
  }
}

/// Muscles that must reach the weekly targets.
const majorMuscles = [
  Muscle.chest,
  Muscle.back,
  Muscle.shoulders,
  Muscle.biceps,
  Muscle.triceps,
  Muscle.quads,
  Muscle.hamstrings,
  Muscle.glutes,
];

/// Most weekly sets per muscle; more adds little (ACSM 2026).
const maxWeeklySets = 20.0;

/// Weekly sets per muscle for the "build muscle" goal (≥10, ACSM 2026).
double muscleTarget(Experience e) => const [10.0, 12.0, 14.0][e.index];

/// Hard sets per muscle. Light, fast power work and balance holds are not
/// the hard sets the weekly targets refer to, so they are not counted.
Map<Muscle, double> weeklySetsOf(List<ProgramDay> days) {
  final w = <Muscle, double>{};
  for (final d in days) {
    for (final x in d.exercises) {
      if (x.slot.role == Role.power || x.slot.role == Role.balance) continue;
      x.info.muscles.forEach((m, f) => w[m] = (w[m] ?? 0) + f * x.rx.sets);
    }
  }
  return w;
}

// ---------------------------------------------------------------- templates

const _fullA = [
  Slot(Move.squat, Role.main),
  Slot(Move.hPush, Role.main),
  Slot(Move.hPull, Role.second),
  Slot(Move.hinge, Role.second),
  Slot(Move.vPush, Role.accessory),
  Slot.iso(Muscle.biceps),
  Slot.core(),
];
const _fullB = [
  Slot(Move.hinge, Role.main),
  Slot(Move.vPull, Role.main),
  Slot(Move.hPush, Role.second),
  Slot(Move.singleLeg, Role.second),
  Slot.iso(Muscle.shoulders),
  Slot.iso(Muscle.triceps),
  Slot.core(),
];
const _fullC = [
  Slot(Move.singleLeg, Role.main),
  Slot(Move.hPush, Role.main),
  Slot(Move.vPull, Role.second),
  Slot(Move.hinge, Role.second),
  Slot.iso(Muscle.shoulders),
  Slot.iso(Muscle.biceps),
  Slot.iso(Muscle.calves),
];

/// Strength: day C repeats the squat and bench pattern (practise the lifts
/// twice a week; specificity).
const _fullCStrength = [
  Slot(Move.squat, Role.main),
  Slot(Move.hPush, Role.main),
  Slot(Move.vPull, Role.second),
  Slot(Move.hinge, Role.second),
  Slot.iso(Muscle.shoulders),
  Slot.iso(Muscle.biceps),
  Slot.iso(Muscle.calves),
];
const _upper = [
  Slot(Move.hPush, Role.main),
  Slot(Move.hPull, Role.main),
  Slot(Move.vPush, Role.second),
  Slot(Move.vPull, Role.second),
  Slot.iso(Muscle.shoulders),
  Slot.iso(Muscle.biceps),
  Slot.iso(Muscle.triceps),
];
const _lower = [
  Slot(Move.squat, Role.main),
  Slot(Move.hinge, Role.main),
  Slot(Move.singleLeg, Role.second),
  Slot.iso(Muscle.hamstrings),
  Slot.iso(Muscle.calves),
  Slot.core(),
];
const _push = [
  Slot(Move.vPush, Role.main),
  Slot(Move.hPush, Role.second),
  Slot.iso(Muscle.chest),
  Slot.iso(Muscle.shoulders),
  Slot.iso(Muscle.triceps),
];
const _pull = [
  Slot(Move.vPull, Role.main),
  Slot(Move.hPull, Role.second),
  Slot.iso(Muscle.shoulders),
  Slot.iso(Muscle.biceps),
  Slot.core(),
];
const _legs = [
  Slot(Move.hinge, Role.main),
  Slot(Move.squat, Role.second),
  Slot(Move.singleLeg, Role.accessory),
  Slot.iso(Muscle.quads),
  Slot.iso(Muscle.calves),
];

List<(String, List<Slot>)> _split(UserProfile p) {
  final n = p.fullBodyOnly ? min(p.days, 3) : p.days;
  return switch (n) {
    2 => [('Full body A', _fullA), ('Full body B', _fullB)],
    3 => [
      ('Full body A', _fullA),
      ('Full body B', _fullB),
      ('Full body C', p.goal == Goal.strength ? _fullCStrength : _fullC),
    ],
    4 => [
      ('Upper A', _upper),
      ('Lower A', _lower),
      ('Upper B', _upper),
      ('Lower B', _lower),
    ],
    _ => [
      ('Upper', _upper),
      ('Lower', _lower),
      ('Push', _push),
      ('Pull', _pull),
      ('Legs', _legs),
    ],
  };
}

/// Pattern to try when a slot has no exercise for this user.
const _substitute = {
  Move.vPull: Move.hPull,
  Move.hPull: Move.vPull,
  Move.vPush: Move.hPush,
  Move.hPush: Move.vPush,
  Move.squat: Move.singleLeg,
  Move.singleLeg: Move.squat,
};

const _loadable = {Equip.barbell, Equip.dumbbell, Equip.machine, Equip.cable};

/// The muscles a multi-joint slot is meant to train (one must be prime
/// mover), so e.g. a close-grip bench press can't stand in for a chest press.
const _slotPrime = {
  Move.hPush: {Muscle.chest},
  Move.vPush: {Muscle.shoulders},
  Move.hPull: {Muscle.back},
  Move.vPull: {Muscle.back},
  Move.squat: {Muscle.quads},
  Move.singleLeg: {Muscle.quads, Muscle.glutes},
  Move.hinge: {Muscle.glutes, Muscle.hamstrings},
};

bool _fits(Slot slot, ExerciseInfo i) {
  if (slot.move == Move.isolation) {
    return i.move == Move.isolation && i.muscles[slot.muscle] == 1;
  }
  if (i.move != slot.move) return false;
  final prime = _slotPrime[slot.move];
  return prime == null || prime.any((m) => i.muscles[m] == 1);
}

/// Exercises that fit [slot] for this user, in library order.
List<String> candidatesFor(Slot slot, UserProfile p) {
  final have = p.available;
  return [
    for (final MapEntry(key: name, value: i) in exerciseInfo.entries)
      if (_fits(slot, i) &&
          i.equip.any(have.contains) &&
          i.level <= p.maxLevel &&
          !i.stress.any(p.avoid.contains))
        name,
  ];
}

// ------------------------------------------------------------------ dosing

/// Sets, reps, effort and rest for one exercise. See design 3.5.
Prescription prescribe(Role role, Exercise ex, UserProfile p) {
  final heavy = role == Role.main;
  var rir = 2;
  Prescription rx;
  switch (role) {
    case Role.power:
      rx = const Prescription(
        sets: 3,
        minReps: 5,
        maxReps: 5,
        rir: 3,
        rest: 45,
        fast: true,
      );
    case Role.balance:
      rx = const Prescription(
        sets: 2,
        hold: 30,
        perSide: true,
        rir: 0,
        rest: 30,
      );
    case Role.core:
      final sets = p.goal == Goal.muscle ? 3 : 2;
      rx = ex.isHold
          ? Prescription(
              sets: sets,
              hold: int.parse(ex.reps.split(' ').first),
              rir: 0,
              rest: 45,
            )
          : Prescription(
              sets: sets,
              minReps: 10,
              maxReps: 15,
              rir: 2,
              rest: 45,
            );
    default:
      switch (p.goal) {
        case Goal.strength:
          rx = heavy
              ? Prescription(
                  sets: 3,
                  minReps: 4,
                  maxReps: 6,
                  rir: rir,
                  rest: 120,
                )
              : Prescription(
                  sets: role == Role.second ? 3 : 2,
                  minReps: 8,
                  maxReps: 12,
                  rir: rir,
                  rest: 75,
                );
        case Goal.muscle:
          rx = heavy
              ? Prescription(
                  sets: 3,
                  minReps: 6,
                  maxReps: 10,
                  rir: rir,
                  rest: 90,
                )
              : Prescription(
                  sets: 3,
                  minReps: 10,
                  maxReps: 15,
                  rir: rir,
                  rest: 60,
                );
        case Goal.health:
        case Goal.function:
          if (p.goal == Goal.function) rir = 3;
          rx = heavy
              ? Prescription(
                  sets: 2,
                  minReps: 8,
                  maxReps: 12,
                  rir: rir,
                  rest: 75,
                )
              : Prescription(
                  sets: 2,
                  minReps: 10,
                  maxReps: 15,
                  rir: rir,
                  rest: 60,
                );
      }
  }
  // Older adults: never close to failure (ACSM 2026).
  if (p.older && !rx.fast && rx.hold == null && rx.rir < 3) {
    rx = Prescription(
      sets: rx.sets,
      minReps: rx.minReps,
      maxReps: rx.maxReps,
      rir: 3,
      rest: rx.rest,
    );
  }
  // Beginners: 2 sets for the first two weeks.
  if (p.experience == Experience.beginner && rx.sets > 2) {
    rx = Prescription(
      sets: rx.sets,
      minReps: rx.minReps,
      maxReps: rx.maxReps,
      hold: rx.hold,
      perSide: rx.perSide,
      rir: rx.rir,
      rest: rx.rest,
      fast: rx.fast,
      introSets: 2,
    );
  }
  return rx;
}

// -------------------------------------------------------------- generation

Exercise _exercise(String name) =>
    exerciseLibrary.firstWhere((e) => e.name == name);

class _Gen {
  final UserProfile p;
  final Random rng;
  final usedWeek = <String>{};
  final mainLift = <Move, String>{};

  _Gen(this.p, this.rng);

  PlannedExercise? fill(Slot slot, ProgramDay day) {
    final inDay = day.exercises.map((x) => x.exercise.name).toSet();
    for (final s in [
      slot,
      if (_substitute[slot.move] != null)
        Slot(_substitute[slot.move]!, slot.role, slot.muscle),
    ]) {
      var c = candidatesFor(s, p).where((n) => !inDay.contains(n)).toList();
      if (c.isEmpty) continue;
      if (s.role == Role.main) {
        // Strength: practise the same main lift twice a week.
        final again = mainLift[s.move];
        if (p.goal == Goal.strength && again != null && c.contains(again)) {
          c = [again];
        } else {
          final heavy = c
              .where(
                (n) => exerciseInfo[n]!.equip.any(
                  (e) => _loadable.contains(e) && p.available.contains(e),
                ),
              )
              .toList();
          if (heavy.isNotEmpty) c = heavy;
          // Strength: barbell lifts when the user can do them.
          if (p.goal == Goal.strength) {
            final bar = c
                .where((n) => exerciseInfo[n]!.equip.contains(Equip.barbell))
                .where((_) => p.available.contains(Equip.barbell))
                .toList();
            if (bar.isNotEmpty) c = bar;
          }
        }
      }
      final fresh = c.where((n) => !usedWeek.contains(n)).toList();
      final pool = fresh.isNotEmpty ? fresh : c;
      final name = pool[rng.nextInt(pool.length)];
      usedWeek.add(name);
      if (s.role == Role.main) mainLift.putIfAbsent(s.move, () => name);
      final ex = _exercise(name);
      return PlannedExercise(ex, s, prescribe(s.role, ex, p));
    }
    return null;
  }

  /// Drop optional exercises until the day fits; mains are never dropped.
  /// Until the day fits: drop core and accessories, then cut lifts to
  /// 2 sets (≥2 sets, ACSM 2026), then shorten rests to 60 s (rest length
  /// did not change strength gains, ACSM 2026), then drop second lifts.
  /// Main lifts are never dropped.
  void fitTime(ProgramDay day) {
    final budget = p.minutes.toDouble();
    int lastOf(Set<Role> roles) =>
        day.exercises.lastIndexWhere((x) => roles.contains(x.slot.role));
    bool over() => day.minutes(p) > budget + 1e-9;
    bool lift(PlannedExercise x) =>
        x.slot.role == Role.main || x.slot.role == Role.second;

    while (over()) {
      final i = lastOf({Role.core, Role.accessory});
      if (i < 0) break;
      day.exercises.removeAt(i);
    }
    for (final x in day.exercises) {
      if (over()) {
        if (lift(x) && x.rx.sets > 2) x.rx = x.rx.withSets(2);
      }
    }
    for (final x in day.exercises) {
      if (over()) {
        if (lift(x) && x.rx.rest > 60) x.rx = x.rx.withRest(60);
      }
    }
    while (over()) {
      final i = lastOf({Role.second});
      if (i < 0) break;
      day.exercises.removeAt(i);
    }
  }

  double spare(ProgramDay d) => p.minutes - d.minutes(p);

  /// "Build muscle": raise every major muscle toward its weekly target.
  void balance(List<ProgramDay> days) {
    final target = muscleTarget(p.experience);
    for (var guard = 0; guard < 300; guard++) {
      final w = weeklySetsOf(days);
      final short = majorMuscles.where((m) => (w[m] ?? 0) < target).toList()
        ..sort((a, b) => (w[a] ?? 0).compareTo(w[b] ?? 0));
      if (short.isEmpty) return;
      if (!short.any((m) => addSet(days, m, w) || addSlot(days, m))) return;
    }
  }

  bool addSet(List<ProgramDay> days, Muscle m, Map<Muscle, double> w) {
    PlannedExercise? best;
    ProgramDay? bestDay;
    for (final d in days) {
      for (final x in d.exercises) {
        final r = x.slot.role;
        if (r == Role.power || r == Role.balance || r == Role.core) continue;
        if (x.info.muscles[m] != 1 || x.rx.sets >= 4) continue;
        // Don't push a helper muscle over the cap.
        if (x.info.muscles.keys.any((o) => (w[o] ?? 0) + 1 > maxWeeklySets)) {
          continue;
        }
        if (spare(d) < (x.rx.work + x.rx.rest) / 60) continue;
        if (best == null || x.rx.sets < best.rx.sets) {
          best = x;
          bestDay = d;
        }
      }
    }
    if (best == null || bestDay == null) return false;
    best.rx = best.rx.withSets(best.rx.sets + 1);
    return true;
  }

  bool addSlot(List<ProgramDay> days, Muscle m) {
    final order = [...days]..sort((a, b) => spare(b).compareTo(spare(a)));
    for (final d in order) {
      if (d.exercises.any((x) => x.slot.muscle == m)) continue;
      final x = fill(Slot.iso(m), d);
      if (x == null) return false;
      if (x.minutes > spare(d)) {
        usedWeek.remove(x.exercise.name);
        continue;
      }
      final at = d.exercises.indexWhere(
        (e) => e.slot.role == Role.core || e.slot.role == Role.balance,
      );
      d.exercises.insert(at < 0 ? d.exercises.length : at, x);
      return true;
    }
    return false;
  }

  /// No muscle above 20 sets a week: trim isolation work first.
  void cap(List<ProgramDay> days) {
    for (var guard = 0; guard < 300; guard++) {
      final w = weeklySetsOf(days);
      final over = w.keys.where((m) => w[m]! > maxWeeklySets).toList();
      if (over.isEmpty) return;
      final m = over.first;
      final all = [for (final d in days) ...d.exercises];
      final x = all
          .where((x) => x.info.muscles[m] == 1 && x.rx.sets > 2)
          .fold<PlannedExercise?>(null, (b, x) {
            if (b == null) return x;
            final iso = !x.info.compound && b.info.compound;
            return iso || x.rx.sets > b.rx.sets ? x : b;
          });
      if (x == null) return;
      x.rx = x.rx.withSets(x.rx.sets - 1);
    }
  }
}

/// Builds the weekly program. The same profile and seed always give the
/// same program.
Program generateProgram(UserProfile p, {int seed = 0}) {
  final g = _Gen(p, Random(seed));
  final days = <ProgramDay>[];
  for (final (name, template) in _split(p)) {
    final day = ProgramDay(name);
    for (final s in [
      if (p.addsFunction) const Slot(Move.power, Role.power),
      ...template,
      if (p.addsFunction) const Slot(Move.balance, Role.balance),
    ]) {
      final x = g.fill(s, day);
      x == null ? day.missing.add(s) : day.exercises.add(x);
    }
    g.fitTime(day);
    days.add(day);
  }
  if (p.goal == Goal.muscle) g.balance(days);
  g.cap(days);

  final notes = <ProgramNote>[];
  if (p.older) {
    notes.add(
      const ProgramNote(
        'Balance and quick-step exercises added for your age group.',
      ),
    );
  }
  if (p.fullBodyOnly && p.days > 3) {
    notes.add(
      ProgramNote(
        'Full-body sessions on {n} days. On your other days: a brisk walk '
        'and the balance exercises.',
        {'n': days.length},
      ),
    );
  }
  final missing = {
    for (final d in days)
      for (final s in d.missing) s.label,
  };
  if (missing.isNotEmpty) {
    notes.add(
      ProgramNote(
        'No exercise fits your equipment and joints for: {items}.',
        const {},
        missing.toList(),
      ),
    );
  }
  if (p.goal == Goal.muscle) {
    final w = weeklySetsOf(days);
    final target = muscleTarget(p.experience);
    if (majorMuscles.any((m) => (w[m] ?? 0) < target)) {
      notes.add(
        ProgramNote(
          'To reach {n} sets per muscle each week, choose more days or '
          'longer sessions.',
          {'n': target.round()},
        ),
      );
    }
  }
  return Program(p, seed, days, notes);
}

// ------------------------------------------------------------ saved state

/// What is stored on the phone: the answers and seed (the program itself is
/// regenerated from them), the user's exercise swaps, when it started, and
/// which day is next.
class SavedProgram {
  final UserProfile profile;
  final int seed;
  final DateTime started;
  final int next;

  /// The user answered yes to a health-check question.
  final bool needsDoctor;

  /// Exercises swapped with ↻: "day:position" → exercise name.
  final Map<String, String> swaps;

  const SavedProgram({
    required this.profile,
    required this.seed,
    required this.started,
    this.next = 0,
    this.needsDoctor = false,
    this.swaps = const {},
  });

  Program get program =>
      applySwaps(generateProgram(profile, seed: seed), swaps);

  /// Program week, counted from the start date (week 1 first).
  int weekOn(DateTime day) => day.difference(started).inDays ~/ 7 + 1;

  SavedProgram copyWith({
    UserProfile? profile,
    int? seed,
    DateTime? started,
    int? next,
    bool? needsDoctor,
    Map<String, String>? swaps,
  }) => SavedProgram(
    profile: profile ?? this.profile,
    seed: seed ?? this.seed,
    started: started ?? this.started,
    next: next ?? this.next,
    needsDoctor: needsDoctor ?? this.needsDoctor,
    swaps: swaps ?? this.swaps,
  );

  Map<String, dynamic> toJson() => {
    'profile': profile.toJson(),
    'seed': seed,
    'started': started.toIso8601String(),
    'next': next,
    'needsDoctor': needsDoctor,
    if (swaps.isNotEmpty) 'swaps': swaps,
  };

  factory SavedProgram.fromJson(Map<String, dynamic> j) => SavedProgram(
    profile: UserProfile.fromJson(j['profile'] as Map<String, dynamic>),
    seed: j['seed'] as int,
    started: DateTime.parse(j['started'] as String),
    next: j['next'] as int? ?? 0,
    needsDoctor: j['needsDoctor'] as bool? ?? false,
    swaps: {
      for (final e in (j['swaps'] as Map? ?? const {}).entries)
        e.key as String: e.value as String,
    },
  );
}

// ------------------------------------------------------------------- swaps

/// Exercises that can replace day [day], position [index]: they fit the
/// same slot for this user and are not already in that day. Ones not used
/// elsewhere in the week come first.
List<String> swapOptions(Program prog, int day, int index) {
  final d = prog.days[day];
  final x = d.exercises[index];
  final inDay = {for (final e in d.exercises) e.exercise.name};
  final inWeek = {
    for (final dd in prog.days)
      for (final e in dd.exercises) e.exercise.name,
  };
  final c = candidatesFor(
    x.slot,
    prog.profile,
  ).where((n) => !inDay.contains(n)).toList();
  return [...c.where((n) => !inWeek.contains(n)), ...c.where(inWeek.contains)];
}

/// [x] with another exercise in the same slot: same sets and rest; reps or
/// hold time as that exercise needs.
PlannedExercise swapped(PlannedExercise x, String name, UserProfile p) {
  final ex = _exercise(name);
  final rx = prescribe(
    x.slot.role,
    ex,
    p,
  ).withSets(x.rx.sets).withRest(x.rx.rest);
  return PlannedExercise(ex, x.slot, rx);
}

/// Applies saved swaps. A swap that no longer fits (e.g. after an app
/// update changed the plan) is ignored.
Program applySwaps(Program prog, Map<String, String> swaps) {
  swaps.forEach((key, name) {
    final parts = key.split(':');
    if (parts.length != 2) return;
    final day = int.tryParse(parts[0]), i = int.tryParse(parts[1]);
    if (day == null || i == null || day >= prog.days.length) return;
    final d = prog.days[day];
    if (i >= d.exercises.length) return;
    final x = d.exercises[i];
    if (!candidatesFor(x.slot, prog.profile).contains(name)) return;
    if (d.exercises.any((e) => e != x && e.exercise.name == name)) return;
    d.exercises[i] = swapped(x, name, prog.profile);
  });
  return prog;
}

/// The exercise as the workout player shows it, for a given program week.
Exercise sessionExercise(PlannedExercise x, int week) {
  final rx = x.rx;
  final reps = rx.hold != null
      ? '${rx.hold} s${rx.perSide ? ' per side' : ''}'
      : rx.minReps == rx.maxReps
      ? '${rx.minReps}'
      : '${rx.minReps}–${rx.maxReps}';
  return Exercise(
    x.exercise.name,
    x.exercise.part,
    rx.setsInWeek(week),
    reps,
    rest: rx.rest,
    note: rx.effort,
  );
}

const _lowerBody = {
  Muscle.quads,
  Muscle.hamstrings,
  Muscle.glutes,
  Muscle.calves,
};

/// What the set logger asks for on [x] in a given program week.
SetTarget targetOf(PlannedExercise x, int week) {
  final prime = [
    for (final e in x.info.muscles.entries)
      if (e.value == 1) e.key,
  ];
  return SetTarget(
    sets: x.rx.setsInWeek(week),
    minReps: x.rx.hold ?? x.rx.minReps,
    maxReps: x.rx.hold ?? x.rx.maxReps,
    hold: x.rx.hold != null,
    lower: prime.isNotEmpty && prime.every(_lowerBody.contains),
  );
}
