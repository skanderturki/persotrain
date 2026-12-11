import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:persotrain/exercises.dart';
import 'package:persotrain/storage.dart';
import 'package:persotrain/training_log.dart';
import 'package:persotrain/workout_player.dart';
import 'package:shared_preferences/shared_preferences.dart';

const t = SetTarget(sets: 3, minReps: 8, maxReps: 12);
const legs = SetTarget(sets: 3, minReps: 8, maxReps: 12, lower: true);

ExerciseLog session(int day, double kg, List<int> reps, {bool lb = false}) =>
    ExerciseLog('Bench Press', DateTime(2026, 12, day), [
      for (final r in reps) LoggedSet(kg, r, lb: lb),
    ]);

void main() {
  test('kg and lb', () {
    expect(formatNumber(lbToKg(135)), '61.2');
    expect(formatNumber(kgToLb(60)), '132.3');
    expect(formatNumber(kgToLb(lbToKg(135))), '135');
    expect(formatWeight(42.5), '42.5 kg');
    expect(formatWeight(40), '40 kg');
    expect(formatWeight(60, lb: true), '132.3 lb');
    expect(formatWeight(0), 'Bodyweight');
    expect(weightStep(lower: false, lb: false), 2.5);
    expect(weightStep(lower: true, lb: false), 5);
    expect(formatNumber(kgToLb(weightStep(lower: false, lb: true))), '5');
    expect(formatNumber(kgToLb(weightStep(lower: true, lb: true))), '10');
  });

  test('first time: the user picks the weight', () {
    final a = advise(t, []);
    expect(a.kind, AdviceKind.first);
    expect(a.kg, isNull);
    expect(a.reps, 8);
  });

  test('top of the range on every set: add the smallest step', () {
    var a = advise(t, [
      session(1, 40, [12, 12, 12]),
    ]);
    expect(a.kind, AdviceKind.addWeight);
    expect(a.kg, 42.5);
    expect(a.reps, 8);
    a = advise(legs, [
      session(1, 100, [12, 12, 13]),
    ]);
    expect(a.kg, 105);
    // Entered in lb: +5 lb.
    a = advise(t, [
      session(1, lbToKg(135), [12, 12, 12], lb: true),
    ]);
    expect(formatNumber(kgToLb(a.kg!)), '140');
    expect(a.lb, isTrue);
  });

  test('not every set at the top: same weight, one more rep', () {
    final a = advise(t, [
      session(1, 40, [12, 11, 10]),
    ]);
    expect(a.kind, AdviceKind.addRep);
    expect(a.kg, 40);
    expect(a.reps, 12); // first set 12 + 1, capped at the top
    final b = advise(t, [
      session(1, 40, [9, 8, 8]),
    ]);
    expect(b.reps, 10);
  });

  test('fewer sets than planned: no weight increase yet', () {
    final a = advise(t, [
      session(1, 40, [12, 12]),
    ]);
    expect(a.kind, AdviceKind.addRep);
    expect(a.kg, 40);
  });

  test('below the range: keep the weight', () {
    final a = advise(t, [
      session(1, 50, [8, 7, 6]),
    ]);
    expect(a.kind, AdviceKind.keep);
    expect(a.kg, 50);
  });

  test('three sessions without progress: suggest an easier week', () {
    final h = [
      session(1, 50, [9, 8, 8]),
      session(3, 50, [9, 8, 8]),
      session(5, 50, [9, 9, 8]),
    ];
    expect(advise(t, h).stalled, isTrue);
    expect(advise(t, h).text, contains('easier week'));
    expect(advise(t, h.sublist(1)).stalled, isFalse);
  });

  test('log: replace within a session, history in order, JSON', () {
    final log = TrainingLog();
    log.put(session(5, 45, [10]));
    log.put(session(1, 40, [12, 12, 12]));
    log.put(session(5, 45, [10, 9])); // same session: replaced
    final h = log.historyOf('Bench Press');
    expect(h.map((e) => e.topKg), [40, 45]);
    expect(h.last.sets.length, 2);
    expect(log.lastOf('Bench Press', before: DateTime(2026, 12, 5))!.topKg, 40);
    final back = TrainingLog.fromJson(log.toJson());
    expect(back.historyOf('Bench Press').last.sets.map((s) => s.reps), [10, 9]);
    log.put(ExerciseLog('Bench Press', DateTime(2026, 12, 5), const []));
    expect(log.historyOf('Bench Press').length, 1); // emptied = removed
  });

  testWidgets('program session: suggested weight, log a set, rest starts', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    final past = TrainingLog()..put(session(1, 40, [12, 12, 12]));
    SharedPreferences.setMockInitialValues({});
    await Storage.saveTrainingLog(past);

    await tester.pumpWidget(
      const MaterialApp(
        home: WorkoutPlayer(
          exercises: [
            Exercise('Bench Press', 'Chest', 3, '8–12', rest: 90, note: 'x'),
          ],
          targets: [t],
        ),
      ),
    );
    // The figure animates forever, so pump instead of settling.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('42.5 kg'), findsOneWidget); // +2.5 kg suggested
    expect(find.text('8 reps'), findsOneWidget);
    expect(find.textContaining('add weight'), findsOneWidget);
    // Last time's weight: tap to see it in lb.
    await tester.tap(find.text('40 kg'));
    await tester.pump();
    expect(find.text('88.2 lb'), findsOneWidget);

    await tester.tap(find.textContaining('Log set 1 of 3'));
    await tester.pump();
    expect(find.textContaining('Rest  1:30'), findsOneWidget);
    expect(find.text('42.5 × 8'), findsOneWidget);

    final saved = await Storage.loadTrainingLog();
    final h = saved.historyOf('Bench Press');
    expect(h.length, 2);
    expect(h.last.sets.single.kg, 42.5);
    expect(h.last.sets.single.reps, 8);

    // Leave the screen so the rest timer is cancelled.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('first session: loaded lifts ask for a weight', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    Future<void> show(String name, String part) async {
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: WorkoutPlayer(
            exercises: [Exercise(name, part, 3, '8–12', rest: 90)],
            targets: const [t],
          ),
        ),
      );
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await show('Leg Press', 'Legs');
    expect(find.text('Set weight'), findsOneWidget);
    await show('Push-Ups', 'Chest');
    expect(find.text('Bodyweight'), findsOneWidget);
    await show('Band Row', 'Back');
    expect(find.text('Band'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
