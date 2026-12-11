import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'about_page.dart';
import 'app_lock.dart';
import 'boxing_page.dart';
import 'gym_page.dart';
import 'l10n.dart';
import 'storage.dart';
import 'tips.dart';
import 'weight_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Acknowledge tip payments that complete while the app is closed.
  TipJar.start();
  runApp(const PersoTrainApp());
}

class PersoTrainApp extends StatefulWidget {
  const PersoTrainApp({super.key});

  @override
  State<PersoTrainApp> createState() => _PersoTrainAppState();
}

class _PersoTrainAppState extends State<PersoTrainApp>
    with WidgetsBindingObserver {
  final _lock = AppLock();

  ThemeData _theme(Brightness b) => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF3A3A3A),
      brightness: b,
      dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
    ),
    appBarTheme: const AppBarTheme(centerTitle: false),
  );

  @override
  void initState() {
    super.initState();
    // Registered before MaterialApp's own observer, so while locked the
    // back button is swallowed here instead of popping screens underneath.
    WidgetsBinding.instance.addObserver(this);
    _lock.load();
    Storage.loadLanguage().then((l) => appLanguage.value = l);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _lock.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        _lock.wentToBackground();
      case AppLifecycleState.resumed:
        _lock.cameBack();
      default:
    }
  }

  @override
  Future<bool> didPopRoute() async => !_lock.unlocked;

  @override
  Widget build(BuildContext context) {
    return AppLockScope(
      lock: _lock,
      child: ListenableBuilder(
        listenable: _lock,
        builder: (context, _) => ValueListenableBuilder(
          valueListenable: appLanguage,
          builder: (context, language, _) => MaterialApp(
            title: 'PersoTrain',
            // English or Arabic (right-to-left), following the phone unless
            // the user picked one in About.
            locale: language == AppLanguage.system
                ? null
                : resolveLocale(language, null),
            supportedLocales: supportedLocales,
            localeResolutionCallback: (device, _) =>
                resolveLocale(AppLanguage.system, device),
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            debugShowCheckedModeBanner: false,
            theme: _theme(Brightness.light),
            darkTheme: _theme(Brightness.dark),
            home: HomeShell(key: ValueKey(_lock.generation)),
            // The lock sits above every screen, so a running timer keeps
            // going underneath it.
            // Android draws the app behind its navigation buttons: keep every
            // page, sheet and dialog above them, so nothing ends up hidden.
            builder: (context, child) => ColoredBox(
              color: Theme.of(context).colorScheme.surfaceContainer,
              child: SafeArea(
                top: false,
                left: false,
                right: false,
                child: Stack(
                  children: [
                    // Hidden (not removed) while locked so nothing personal shows.
                    Offstage(offstage: !_lock.unlocked, child: child),
                    // Its own navigator gives the lock screen dialogs and tooltips.
                    if (!_lock.unlocked)
                      HeroControllerScope.none(
                        child: Navigator(
                          onGenerateRoute: (_) => MaterialPageRoute(
                            builder: (_) => LockScreen(lock: _lock),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _index = 0;

  /// Null while loading; false until the first-start notice is accepted.
  bool? _acknowledged;

  // Keep the screen awake while the app is in use (gym and boxing timers).
  // Android only honours this while the app is on screen, so the phone
  // still sleeps normally once you leave it.
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WakelockPlus.enable();
    Storage.loadAcknowledged().then((v) {
      if (mounted) setState(() => _acknowledged = v);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) WakelockPlus.enable();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_acknowledged == null) return const Scaffold();
    if (_acknowledged == false) {
      return AcknowledgePage(
        onAccept: () {
          Storage.saveAcknowledged();
          setState(() => _acknowledged = true);
        },
      );
    }
    return Scaffold(
      body: IndexedStack(
        index: _index,
        // Pause the exercise animations while their tab is hidden.
        children: [
          TickerMode(enabled: _index == 0, child: const WeightPage()),
          TickerMode(enabled: _index == 1, child: const GymPage()),
          TickerMode(enabled: _index == 2, child: const BoxingPage()),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
        height: 60,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.monitor_weight_outlined),
            selectedIcon: const Icon(Icons.monitor_weight),
            label: context.tr('Weight'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.fitness_center_outlined),
            selectedIcon: const Icon(Icons.fitness_center),
            label: context.tr('Gym'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.sports_mma_outlined),
            selectedIcon: const Icon(Icons.sports_mma),
            label: context.tr('Boxing'),
          ),
        ],
      ),
    );
  }
}
