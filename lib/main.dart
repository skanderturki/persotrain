import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'boxing_page.dart';
import 'gym_page.dart';
import 'weight_page.dart';

void main() => runApp(const PersoTrainApp());

class PersoTrainApp extends StatelessWidget {
  const PersoTrainApp({super.key});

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
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PersoTrain',
      debugShowCheckedModeBanner: false,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      home: const HomeShell(),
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

  // Keep the screen awake while the app is in use (gym and boxing timers).
  // Android only honours this while the app is on screen, so the phone
  // still sleeps normally once you leave it.
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WakelockPlus.enable();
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
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.monitor_weight_outlined),
            selectedIcon: Icon(Icons.monitor_weight),
            label: 'Weight',
          ),
          NavigationDestination(
            icon: Icon(Icons.fitness_center_outlined),
            selectedIcon: Icon(Icons.fitness_center),
            label: 'Gym',
          ),
          NavigationDestination(
            icon: Icon(Icons.sports_mma_outlined),
            selectedIcon: Icon(Icons.sports_mma),
            label: 'Boxing',
          ),
        ],
      ),
    );
  }
}
