import 'package:flutter_test/flutter_test.dart';
import 'package:persotrain/exercise_info.dart';
import 'package:persotrain/program.dart';

/// Every combination of the wizard answers (areas to avoid tested separately).
Iterable<UserProfile> allProfiles() sync* {
  for (final goal in Goal.values) {
    for (final days in [2, 3, 4, 5]) {
      for (final minutes in [30, 45, 60]) {
        for (final exp in Experience.values) {
          for (final eq in Equipment.values) {
            for (final age in AgeBand.values) {
              for (final bar in [false, true]) {
                if (eq == Equipment.gym && bar) continue;
                yield UserProfile(
                  goal: goal,
                  days: days,
                  minutes: minutes,
                  experience: exp,
                  equipment: eq,
                  age: age,
                  pullUpBar: bar,
                );
              }
            }
          }
        }
      }
    }
  }
}

String describe(UserProfile p) => p.toJson().toString();

/// Days on which [m] gets at least one set (prime mover or helper).
int daysTraining(Program prog, Muscle m) => prog.days
    .where((d) => d.exercises.any((x) => (x.info.muscles[m] ?? 0) > 0))
    .length;

void main() {
  final profiles = allProfiles().toList();

  test('every profile generates a program that fits its time', () {
    for (final p in profiles) {
      for (final seed in [0, 1, 2]) {
        final prog = generateProgram(p, seed: seed);
        final expected = p.fullBodyOnly && p.days > 3 ? 3 : p.days;
        expect(prog.days.length, expected, reason: describe(p));
        for (final d in prog.days) {
          expect(d.exercises, isNotEmpty, reason: describe(p));
          expect(
            d.minutes(p),
            lessThanOrEqualTo(p.minutes + 1e-9),
            reason: '${d.name} ${describe(p)}',
          );
          for (final x in d.exercises) {
            expect(x.rx.sets, greaterThanOrEqualTo(2), reason: describe(p));
          }
        }
      }
    }
  });

  test('equipment, level and joints to avoid are respected', () {
    for (final p in profiles) {
      final prog = generateProgram(p);
      for (final d in prog.days) {
        for (final x in d.exercises) {
          expect(
            x.info.equip.any(p.available.contains),
            isTrue,
            reason: '${x.exercise.name} ${describe(p)}',
          );
          expect(x.info.level, lessThanOrEqualTo(p.maxLevel));
        }
      }
    }
    for (final area in Area.values) {
      final p = UserProfile(
        goal: Goal.health,
        days: 3,
        minutes: 60,
        experience: Experience.experienced,
        equipment: Equipment.gym,
        age: AgeBand.under40,
        avoid: {area},
      );
      for (final seed in List.generate(20, (i) => i)) {
        for (final d in generateProgram(p, seed: seed).days) {
          for (final x in d.exercises) {
            expect(
              x.info.stress,
              isNot(contains(area)),
              reason: x.exercise.name,
            );
          }
        }
      }
    }
  });

  test('no exercise twice in a day; big lifts before small ones', () {
    for (final p in profiles) {
      for (final d in generateProgram(p, seed: 3).days) {
        final names = d.exercises.map((x) => x.exercise.name).toList();
        expect(names.toSet().length, names.length, reason: describe(p));
        final roles = d.exercises.map((x) => x.slot.role.index).toList();
        expect(roles, [...roles]..sort(), reason: '${d.name} ${describe(p)}');
        // Among the strength exercises, multi-joint before single-joint.
        final lifts = d.exercises.where(
          (x) => x.info.move != Move.core && x.slot.role != Role.power,
        );
        var seenIsolation = false;
        for (final x in lifts) {
          if (!x.info.compound) seenIsolation = true;
          if (x.info.compound) {
            expect(
              seenIsolation,
              isFalse,
              reason: '${x.exercise.name} in ${d.name} ${describe(p)}',
            );
          }
        }
      }
    }
  });

  test('no muscle above 20 sets a week', () {
    for (final p in profiles) {
      final w = generateProgram(p).weeklySets;
      w.forEach(
        (m, s) => expect(
          s,
          lessThanOrEqualTo(maxWeeklySets),
          reason: '$m ${describe(p)}',
        ),
      );
    }
  });

  test('every major muscle is trained 2+ days, at home too', () {
    for (final p in profiles) {
      final prog = generateProgram(p);
      for (final m in majorMuscles) {
        expect(
          daysTraining(prog, m),
          greaterThanOrEqualTo(2),
          reason: '$m ${describe(p)}',
        );
      }
    }
  });

  test('build muscle: 4+ days of 60 min at the gym reach 10+ sets', () {
    for (final p in profiles.where(
      (p) =>
          p.goal == Goal.muscle &&
          p.days >= 4 &&
          p.minutes == 60 &&
          p.equipment == Equipment.gym &&
          !p.older,
    )) {
      final w = generateProgram(p).weeklySets;
      for (final m in majorMuscles) {
        expect(
          w[m] ?? 0,
          greaterThanOrEqualTo(10), // ACSM 2026 minimum

          reason: '$m ${describe(p)}',
        );
      }
    }
  });

  test('strength: heavy main lifts first, repeated in the week', () {
    const p = UserProfile(
      goal: Goal.strength,
      days: 4,
      minutes: 60,
      experience: Experience.some,
      equipment: Equipment.gym,
      age: AgeBand.under40,
    );
    final prog = generateProgram(p);
    final first = prog.days.first.exercises.first;
    expect(first.slot.role, Role.main);
    expect(first.rx.maxReps, lessThanOrEqualTo(6));
    // Upper A and Upper B share their main lifts.
    String mains(int i) => prog.days[i].exercises
        .where((x) => x.slot.role == Role.main)
        .map((x) => x.exercise.name)
        .join(',');
    expect(mains(0), mains(2));
  });

  test('60+: power and balance exercises, never close to failure', () {
    for (final p in profiles.where((p) => p.older)) {
      for (final d in generateProgram(p).days) {
        // Filled, unless a joint to spare rules them out.
        expect(
          d.exercises.map((x) => x.slot.move),
          containsAll([Move.power, Move.balance]),
          reason: describe(p),
        );
        final slots = [
          ...d.exercises.map((x) => x.slot.move),
          ...d.missing.map((s) => s.move),
        ];
        expect(slots, containsAll([Move.power, Move.balance]));
        for (final x in d.exercises) {
          if (x.rx.hold == null && !x.rx.fast) {
            expect(x.rx.rir, greaterThanOrEqualTo(3), reason: describe(p));
          }
        }
      }
    }
  });

  test('beginners start with 2 sets for two weeks', () {
    const p = UserProfile(
      goal: Goal.muscle,
      days: 3,
      minutes: 60,
      experience: Experience.beginner,
      equipment: Equipment.gym,
      age: AgeBand.under40,
    );
    for (final d in generateProgram(p).days) {
      for (final x in d.exercises) {
        expect(x.rx.setsInWeek(1), 2);
        expect(x.rx.setsInWeek(3), x.rx.sets);
      }
    }
  });

  test('same profile and seed give the same program; profile JSON', () {
    for (final p in profiles.take(200)) {
      String dump(Program g) => g.days
          .map(
            (d) =>
                '${d.name}:${d.exercises.map((x) => '${x.exercise.name} ${x.rx.label}').join('|')}',
          )
          .join('\n');
      expect(
        dump(generateProgram(p, seed: 7)),
        dump(generateProgram(p, seed: 7)),
      );
      final back = UserProfile.fromJson(p.toJson());
      expect(back.toJson(), p.toJson());
    }
    final withAvoid = UserProfile.fromJson(
      const UserProfile(
        goal: Goal.health,
        days: 2,
        minutes: 30,
        experience: Experience.some,
        equipment: Equipment.gym,
        age: AgeBand.from40,
        avoid: {Area.knees, Area.wrists},
      ).toJson(),
    );
    expect(withAvoid.avoid, {Area.knees, Area.wrists});
  });
}
