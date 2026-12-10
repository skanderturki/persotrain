import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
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

  testWidgets('app starts on weight dashboard', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const PersoTrainApp());
    await tester.pumpAndSettle();
    expect(find.byTooltip('Chart'), findsOneWidget);
    expect(find.text('–'), findsWidgets); // empty day squares
  });
}
