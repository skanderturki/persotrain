import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:persotrain/boxing.dart';
import 'package:persotrain/exercises.dart';
import 'package:persotrain/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('pickWorkout returns 10 exercises from the selected parts only', () {
    final w = pickWorkout({'Chest', 'Core'}, rng: Random(1));
    expect(w.length, 10);
    expect(w.every((e) => e.part == 'Chest' || e.part == 'Core'), isTrue);
    expect(w.map((e) => e.name).toSet().length, 10);
  });

  test('pickWorkout spreads across many parts', () {
    final w = pickWorkout(bodyParts.toSet(), rng: Random(2));
    expect(w.length, 10);
    expect(w.map((e) => e.part).toSet().length, bodyParts.length);
  });

  test('replacementFor swaps in a new exercise of the same part', () {
    final w = pickWorkout({'Chest', 'Core'}, rng: Random(3));
    for (var i = 0; i < w.length; i++) {
      final r = replacementFor(w, i, {'Chest', 'Core'}, rng: Random(i))!;
      expect(r.part, w[i].part);
      expect(w.any((e) => e.name == r.name), isFalse);
    }
  });

  test('replacementFor returns null when nothing is left', () {
    final core = exerciseLibrary.where((e) => e.part == 'Core').toList();
    expect(replacementFor(core, 0, {'Core'}), isNull);
  });

  test('rest times and formatting', () {
    expect(formatRest(45), '45 s');
    expect(formatRest(90), '1.5 min');
    expect(formatRest(120), '2 min');
    final bench = exerciseLibrary.firstWhere((e) => e.name == 'Bench Press');
    expect(bench.restBetweenSets, 120);
    expect(bench.restAfter, greaterThan(bench.restBetweenSets));
  });

  test('boxing plan: get ready, rounds with rest between, no rest at end', () {
    const s = BoxingSettings(rounds: 3, roundSeconds: 180, restSeconds: 60);
    final p = buildPhases(s);
    expect(p.map((x) => x.kind).toList(), [
      PhaseKind.getReady,
      PhaseKind.round,
      PhaseKind.rest,
      PhaseKind.round,
      PhaseKind.rest,
      PhaseKind.round,
    ]);
    expect(s.totalSeconds, 10 + 3 * 180 + 2 * 60);
    expect(phaseAt(p, Duration.zero), (0, const Duration(seconds: 10)));
    expect(phaseAt(p, const Duration(seconds: 15)), (
      1,
      const Duration(seconds: 175),
    ));
    expect(phaseAt(p, const Duration(seconds: 190)), (
      2,
      const Duration(seconds: 60),
    ));
    expect(phaseAt(p, Duration(seconds: s.totalSeconds)).$1, p.length);
    expect(phaseStart(p, 3), const Duration(seconds: 250));
  });

  test('boxing drills: one per round, replace picks a new one', () {
    final d = pickDrills(6, rng: Random(1));
    expect(d.length, 6);
    expect(d.toSet().length, 6);
    final r = replacementDrill(d, 2, rng: Random(2));
    expect(d.contains(r), isFalse);
    expect(pickDrills(20).length, 20); // more rounds than drills
  });

  test('boxing settings are clamped and round-trip through JSON', () {
    const s = BoxingSettings();
    expect(s.copyWith(rounds: 99).rounds, BoxingSettings.maxRounds);
    expect(s.copyWith(restSeconds: -15).restSeconds, 0);
    final back = BoxingSettings.fromJson(
      s.copyWith(rounds: 4, bag: false).toJson(),
    );
    expect((back.rounds, back.bag), (4, false));
  });

  testWidgets('app starts on weight dashboard', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const PersoTrainApp());
    await tester.pumpAndSettle();
    expect(find.byTooltip('Chart'), findsOneWidget);
    expect(find.text('–'), findsWidgets); // empty day squares
  });
}
