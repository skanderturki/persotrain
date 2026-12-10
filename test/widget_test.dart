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

  testWidgets('app starts on weight dashboard', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const PersoTrainApp());
    await tester.pumpAndSettle();
    expect(find.byTooltip('Chart'), findsOneWidget);
    expect(find.text('–'), findsWidgets); // empty day squares
  });
}
