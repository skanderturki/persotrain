import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:persotrain/about_page.dart';
import 'package:persotrain/boxing_page.dart';
import 'package:persotrain/exercises.dart';
import 'package:persotrain/gym_page.dart';
import 'package:persotrain/l10n.dart';
import 'package:persotrain/program.dart';
import 'package:persotrain/program_page.dart';
import 'package:persotrain/storage.dart';
import 'package:persotrain/training_log.dart';
import 'package:persotrain/weight_page.dart';
import 'package:persotrain/workout_player.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// [home] in Arabic on a phone-sized screen.
Future<void> pumpArabic(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.6;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: supportedLocales,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: home,
    ),
  );
  // Figures animate forever: pump instead of settling.
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('weight tab: Arabic, right to left, Western digits', (
    tester,
  ) async {
    await Storage.saveWeights({Storage.dateKey(DateTime.now()): 80.5});
    await pumpArabic(tester, const WeightPage());
    expect(find.text('الوزن'), findsOneWidget);
    expect(find.text('80.5'), findsOneWidget);
    final dir = Directionality.of(tester.element(find.text('الوزن')));
    expect(dir, TextDirection.rtl);
  });

  testWidgets('gym tab in Arabic', (tester) async {
    await Storage.saveSelectedParts({'Chest', 'Legs'});
    await pumpArabic(tester, const GymPage());
    expect(find.text('تمرين سريع'), findsOneWidget);
    expect(find.text('الصدر'), findsWidgets);
  });

  testWidgets('program setup and screen in Arabic', (tester) async {
    await pumpArabic(tester, const ProgramSetupPage());
    expect(find.text('ما هدفك الرئيسي؟'), findsOneWidget);
    expect(find.text('بناء العضلات'), findsOneWidget);

    await Storage.saveProgram(
      SavedProgram(
        profile: const UserProfile(
          goal: Goal.muscle,
          days: 3,
          minutes: 45,
          experience: Experience.some,
          equipment: Equipment.gym,
          age: AgeBand.from60,
        ),
        seed: 1,
        started: DateTime.now(),
      ),
    );
    await pumpArabic(tester, const Scaffold(body: ProgramView()));
    expect(find.text('بناء العضلات · 3 أيام · 45 دقيقة'), findsOneWidget);
    expect(find.text('خطة الأسبوع'), findsOneWidget);
    expect(
      find.text('أُضيفت تمارين التوازن والخطوة السريعة لفئتك العمرية.'),
      findsOneWidget,
    );
  });

  testWidgets('program session player in Arabic', (tester) async {
    final log = TrainingLog()
      ..put(
        ExerciseLog('Bench Press', DateTime(2026, 12, 1), const [
          LoggedSet(40, 12),
          LoggedSet(40, 12),
          LoggedSet(40, 12),
        ]),
      );
    await Storage.saveTrainingLog(log);
    await pumpArabic(
      tester,
      const WorkoutPlayer(
        exercises: [
          Exercise(
            'Bench Press',
            'Chest',
            3,
            '8–12',
            rest: 90,
            note: 'Stop 2 reps before failure',
          ),
        ],
        targets: [SetTarget(sets: 3, minReps: 8, maxReps: 12)],
      ),
    );
    expect(find.text('ضغط البنش'), findsOneWidget);
    expect(find.text('42.5 كغ'), findsOneWidget);
    expect(find.text('توقّف قبل العجز بـ2 تكرار'), findsOneWidget);
    expect(find.textContaining('زِد الوزن'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('boxing tab and punch guide in Arabic', (tester) async {
    await pumpArabic(tester, const BoxingPage());
    expect(find.text('الملاكمة'), findsOneWidget);
    await tester.tap(find.byTooltip('أرقام اللكمات'));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('جاب'), findsWidgets);
  });

  testWidgets('about page in Arabic, with the language switch', (tester) async {
    await pumpArabic(tester, const AboutPage());
    expect(find.text('حول PersoTrain'), findsOneWidget);
    expect(find.text('اللغة'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    await tester.tap(find.text('English'));
    await tester.pump();
    expect(appLanguage.value, AppLanguage.en);
    expect(await Storage.loadLanguage(), AppLanguage.en);
    appLanguage.value = AppLanguage.system;
  });

  test('language choice follows the phone unless set', () {
    expect(
      resolveLocale(AppLanguage.system, const Locale('ar', 'TN')),
      const Locale('ar'),
    );
    expect(
      resolveLocale(AppLanguage.system, const Locale('fr')),
      const Locale('en'),
    );
    expect(
      resolveLocale(AppLanguage.ar, const Locale('en')),
      const Locale('ar'),
    );
  });

  test('describeCalls and rest text in Arabic', () {
    expect(translate('ar', '{n} s', {'n': 45}), '45 ث');
    expect(
      translate('ar', 'Log set {k} of {n}', {'k': 1, 'n': 3}),
      'سجّل المجموعة 1 من 3',
    );
  });
}
