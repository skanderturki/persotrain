import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:persotrain/exercise_info.dart';
import 'package:persotrain/program.dart';
import 'package:persotrain/program_page.dart';
import 'package:persotrain/storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

const profile = UserProfile(
  goal: Goal.muscle,
  days: 3,
  minutes: 45,
  experience: Experience.beginner,
  equipment: Equipment.dumbbells,
  pullUpBar: true,
  age: AgeBand.from40,
  avoid: {Area.knees},
);

void main() {
  test('saved program round-trips and counts weeks', () {
    final s = SavedProgram(
      profile: profile,
      seed: 42,
      started: DateTime(2026, 12, 1),
      next: 2,
      needsDoctor: true,
    );
    final back = SavedProgram.fromJson(s.toJson());
    expect(back.toJson(), s.toJson());
    expect(s.weekOn(DateTime(2026, 12, 1)), 1);
    expect(s.weekOn(DateTime(2026, 12, 7)), 1);
    expect(s.weekOn(DateTime(2026, 12, 8)), 2);
    // Same answers and seed give the same program after reload.
    String names(Program p) =>
        p.days.expand((d) => d.exercises).map((x) => x.exercise.name).join();
    expect(names(back.program), names(s.program));
  });

  test('session exercise: beginner sets in weeks 1–2, program rest', () {
    final x = generateProgram(profile).days.first.exercises.first;
    final w1 = sessionExercise(x, 1);
    final w3 = sessionExercise(x, 3);
    expect(w1.sets, 2);
    expect(w3.sets, x.rx.sets);
    expect(w1.restBetweenSets, x.rx.rest);
    expect(w1.reps, '${x.rx.minReps}–${x.rx.maxReps}');
    expect(w1.note, contains('before failure'));
  });

  Future<void> choose(WidgetTester tester, String text) async {
    await tester.scrollUntilVisible(find.text(text), 200);
    await tester.tap(find.text(text));
    await tester.pump();
  }

  Future<void> next(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(FilledButton, 'Next'));
    await tester.pumpAndSettle();
  }

  testWidgets('setup questions create a program that is saved', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: ProgramView())),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Set up my program'));
    await tester.pumpAndSettle();
    expect(find.text('What is your main goal?'), findsOneWidget);
    // Next stays disabled until a choice is made.
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Next'))
          .onPressed,
      isNull,
    );
    await choose(tester, 'Build muscle');
    await next(tester);
    await choose(tester, '3 days');
    await next(tester);
    await choose(tester, '45 minutes');
    await next(tester);
    await choose(tester, 'New to training');
    await next(tester);
    await choose(tester, 'Home with dumbbells');
    await choose(tester, 'I have a pull-up bar');
    await next(tester);
    await choose(tester, '40–59');
    await next(tester);
    await choose(tester, 'Knees');
    await next(tester);
    expect(find.text('Health check'), findsOneWidget);
    for (var i = 0; i < healthQuestions.length; i++) {
      final no = find.text('No').at(i);
      await tester.ensureVisible(no);
      await tester.pumpAndSettle();
      await tester.tap(no);
      await tester.pump();
    }
    // One yes: doctor notice, but the program can still be created.
    final yes = find.text('Yes').first;
    await tester.ensureVisible(yes);
    await tester.tap(yes);
    await tester.pumpAndSettle();
    expect(find.textContaining('check with your doctor'), findsOneWidget);
    await tester.tap(find.text('Create my program'));
    await tester.pumpAndSettle();

    expect(find.text('Build muscle · 3 days · 45 min'), findsOneWidget);
    expect(find.text('NEXT SESSION · WEEK 1'), findsOneWidget);
    expect(find.textContaining('You answered yes'), findsOneWidget);

    final saved = await Storage.loadProgram();
    expect(saved, isNotNull);
    expect(saved!.profile.toJson(), profile.toJson());
    expect(saved.needsDoctor, isTrue);
  });

  test('swaps: valid options, applied after reload, invalid ones ignored', () {
    final base = SavedProgram(
      profile: profile,
      seed: 3,
      started: DateTime(2026, 12, 1),
    );
    final prog = base.program;
    final x = prog.days[0].exercises[0];
    final options = swapOptions(prog, 0, 0);
    expect(options, isNotEmpty);
    final inDay = prog.days[0].exercises.map((e) => e.exercise.name).toSet();
    for (final n in options) {
      expect(inDay, isNot(contains(n)));
      expect(candidatesFor(x.slot, profile), contains(n));
    }

    final s = base.copyWith(swaps: {'0:0': options.first});
    final back = SavedProgram.fromJson(s.toJson());
    final y = back.program.days[0].exercises[0];
    expect(y.exercise.name, options.first);
    expect(y.slot.move, x.slot.move);
    expect(y.rx.sets, x.rx.sets);
    expect(y.rx.rest, x.rx.rest);

    // A swap that does not fit the slot is ignored.
    final bad = base.copyWith(swaps: {'0:0': 'Leg Press', '9:9': 'Plank'});
    expect(bad.program.days[0].exercises[0].exercise.name, x.exercise.name);
  });

  testWidgets('replace button swaps an exercise and saves it', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final saved = SavedProgram(
      profile: const UserProfile(
        goal: Goal.health,
        days: 2,
        minutes: 45,
        experience: Experience.some,
        equipment: Equipment.gym,
        age: AgeBand.under40,
      ),
      seed: 5,
      started: DateTime.now(),
    );
    await Storage.saveProgram(saved);
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: ProgramView())),
    );
    // Figures animate forever: pump instead of settling.
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await settle();
    final day = saved.program.days.first;
    final first = day.exercises.first.exercise.name;
    await tester.scrollUntilVisible(find.text(day.name).last, 200);
    await tester.tap(find.text(day.name).last);
    await settle();
    await tester.tap(find.byTooltip('Replace').first);
    await settle();

    final after = await Storage.loadProgram();
    expect(after!.swaps.keys, ['0:0']);
    final now = after.program.days.first.exercises.first.exercise.name;
    expect(now, isNot(first));
    expect(find.text(now), findsWidgets);
  });
}
