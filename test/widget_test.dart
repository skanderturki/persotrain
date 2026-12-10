import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:persotrain/app_lock.dart';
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

  test('punch numbers are spelled out', () {
    expect(describeCalls('1-2-3-1'), 'Jab · Cross · Lead hook · Jab');
    expect(describeCalls('1b-2'), 'Jab to the body · Cross');
    expect(describeCalls('slip · roll'), 'Slip · Roll');
    for (final d in boxingDrills) {
      expect(
        describeCalls(d.calls),
        isNot(matches(RegExp(r'\d'))),
        reason: d.calls,
      );
    }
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

  test('app lock: create, unlock, wrong code, block after 5 tries', () async {
    SharedPreferences.setMockInitialValues({});
    final lock = AppLock();
    await lock.load();
    expect(lock.status, LockStatus.create);
    await lock.setCode('2468');
    expect(lock.unlocked, isTrue);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('lock_hash'), isNot(contains('2468')));

    lock.lockNow();
    expect(lock.tryUnlock('1111'), isFalse);
    expect(lock.tryUnlock('2468'), isTrue);

    lock.lockNow();
    for (var i = 0; i < AppLock.maxTries; i++) {
      lock.tryUnlock('0000');
    }
    expect(lock.isBlocked, isTrue);
    expect(lock.tryUnlock('2468'), isFalse); // blocked even with the right code

    // A fresh start reads the stored code and asks for it.
    final again = AppLock();
    await again.load();
    expect(again.status, LockStatus.locked);
    expect(again.tryUnlock('2468'), isTrue);

    await again.eraseAll();
    expect(again.status, LockStatus.create);
    expect(prefs.getKeys(), isEmpty);
  });

  test('app lock: short trips to the background stay unlocked', () async {
    SharedPreferences.setMockInitialValues({});
    final lock = AppLock();
    await lock.load();
    await lock.setCode('1234');
    lock.wentToBackground();
    lock.cameBack();
    expect(lock.unlocked, isTrue);
  });

  Future<void> typeCode(WidgetTester tester, String code) async {
    for (final d in code.split('')) {
      await tester.tap(find.text(d));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
  }

  testWidgets('first start asks to create a code, then shows the dashboard', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const PersoTrainApp());
    await tester.pumpAndSettle();
    expect(find.text('Create an unlock code'), findsOneWidget);
    expect(find.byTooltip('Chart'), findsNothing);

    await typeCode(tester, '1357');
    expect(find.text('Enter it again'), findsOneWidget);
    await typeCode(tester, '1357');

    expect(find.byTooltip('Chart'), findsOneWidget);
    expect(find.text('–'), findsWidgets); // empty day squares
  });

  testWidgets('wrong code keeps the app locked', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final lock = AppLock();
    await lock.load();
    await lock.setCode('1357');

    await tester.pumpWidget(const PersoTrainApp());
    await tester.pumpAndSettle();
    expect(find.text('Enter your code'), findsOneWidget);
    await typeCode(tester, '9999');
    expect(find.text('Wrong code'), findsOneWidget);
    expect(find.byTooltip('Chart'), findsNothing);
    await typeCode(tester, '1357');
    expect(find.byTooltip('Chart'), findsOneWidget);
  });
}
