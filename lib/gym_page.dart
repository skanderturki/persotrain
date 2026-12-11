import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'about_page.dart';
import 'diagrams.dart';
import 'exercises.dart';
import 'program_page.dart';
import 'storage.dart';

class GymPage extends StatefulWidget {
  const GymPage({super.key});

  @override
  State<GymPage> createState() => _GymPageState();
}

class _GymPageState extends State<GymPage> {
  Set<String> _parts = {};
  List<Exercise> _workout = [];

  /// "My program" instead of the quick workout. Opens on the program once
  /// one has been set up.
  bool _program = false;

  @override
  void initState() {
    super.initState();
    Storage.loadProgram().then((p) {
      if (p != null && mounted) setState(() => _program = true);
    });
    Storage.loadSelectedParts().then(
      (p) => setState(() {
        _parts = p;
        _regenerate();
      }),
    );
  }

  void _regenerate() {
    _workout = _parts.isEmpty ? [] : pickWorkout(_parts);
  }

  void _replace(int i) {
    final r = replacementFor(_workout, i, _parts);
    if (r == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('No other exercises left for these body parts.'),
          ),
        );
      return;
    }
    setState(() => _workout = [..._workout]..[i] = r);
  }

  void _toggle(String part) {
    setState(() {
      _parts.contains(part) ? _parts.remove(part) : _parts.add(part);
      _regenerate();
    });
    Storage.saveSelectedParts(_parts);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gym'),
        actions: [
          if (!_program)
            IconButton(
              tooltip: 'Shuffle',
              icon: const Icon(Icons.shuffle),
              onPressed: _parts.isEmpty ? null : () => setState(_regenerate),
            ),
          const AboutButton(),
        ],
      ),
      floatingActionButton: _program || _workout.isEmpty
          ? null
          : FloatingActionButton(
              tooltip: 'Start',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => WorkoutPlayer(exercises: _workout),
                ),
              ),
              child: const Icon(Icons.play_arrow_rounded, size: 32),
            ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: false, label: Text('Quick workout')),
                ButtonSegment(value: true, label: Text('My program')),
              ],
              selected: {_program},
              onSelectionChanged: (s) => setState(() => _program = s.first),
            ),
          ),
          if (_program) const Expanded(child: ProgramView()),
          if (!_program) ..._quick(scheme, t),
        ],
      ),
    );
  }

  List<Widget> _quick(ColorScheme scheme, TextTheme t) => [
    Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final p in bodyParts)
            FilterChip(
              label: Text(p),
              selected: _parts.contains(p),
              onSelected: (_) => _toggle(p),
              showCheckmark: false,
            ),
        ],
      ),
    ),
    Expanded(
      child: _workout.isEmpty
          ? Center(
              child: Text(
                'Pick the body parts for today.',
                style: t.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 88),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 0.74,
              ),
              itemCount: _workout.length,
              itemBuilder: (context, i) {
                final e = _workout[i];
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${i + 1}  ·  ${e.part}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 32,
                            height: 32,
                            child: IconButton(
                              tooltip: 'Replace',
                              padding: EdgeInsets.zero,
                              iconSize: 18,
                              color: scheme.onSurfaceVariant,
                              onPressed: () => _replace(i),
                              icon: const Icon(Icons.autorenew),
                            ),
                          ),
                        ],
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: ExerciseDiagram(e.name, key: ValueKey(e.name)),
                        ),
                      ),
                      Text(
                        e.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(e.prescription, style: t.bodySmall),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(
                            Icons.timer_outlined,
                            size: 14,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              'Rest ${formatRest(e.restBetweenSets)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
    ),
  ];
}

class WorkoutPlayer extends StatefulWidget {
  final List<Exercise> exercises;
  const WorkoutPlayer({super.key, required this.exercises});

  @override
  State<WorkoutPlayer> createState() => _WorkoutPlayerState();
}

class _WorkoutPlayerState extends State<WorkoutPlayer> {
  int _i = 0;
  Timer? _timer;
  int _left = 0; // seconds left on the rest timer
  bool _betweenExercises = false;

  void _startRest(int seconds, {bool betweenExercises = false}) {
    _timer?.cancel();
    setState(() {
      _left = seconds;
      _betweenExercises = betweenExercises;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_left <= 1) {
        _stopRest();
        HapticFeedback.heavyImpact();
        SystemSound.play(SystemSoundType.alert);
      } else {
        setState(() => _left--);
      }
    });
  }

  void _stopRest() {
    _timer?.cancel();
    _timer = null;
    if (mounted) setState(() => _left = 0);
  }

  void _go(int delta) {
    final prev = widget.exercises[_i];
    setState(() => _i += delta);
    if (delta > 0) {
      _startRest(prev.restAfter, betweenExercises: true);
    } else {
      _stopRest();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  static String _clock(int s) =>
      '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final total = widget.exercises.length;
    final e = widget.exercises[_i];
    final isLast = _i == total - 1;

    return Scaffold(
      appBar: AppBar(
        title: Text('${_i + 1} / $total'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: LinearProgressIndicator(value: (_i + 1) / total),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: Column(
                    key: ValueKey(_i),
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 300),
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: ExerciseDiagram(e.name, tilt: true),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.threesixty,
                            size: 16,
                            color: scheme.outline,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Drag to turn · double-tap to reset',
                            style: t.labelSmall?.copyWith(
                              color: scheme.outline,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Text(
                        e.part.toUpperCase(),
                        style: t.labelLarge?.copyWith(
                          color: scheme.onSurfaceVariant,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        e.name,
                        textAlign: TextAlign.center,
                        style: t.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        '${e.sets} sets',
                        style: t.titleMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          e.reps,
                          style: t.displayLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        e.isHold ? 'hold' : 'reps',
                        style: t.titleMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      if (e.note != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          e.note!,
                          textAlign: TextAlign.center,
                          style: t.titleSmall,
                        ),
                      ],
                      const SizedBox(height: 16),
                      Text(
                        'Rest between sets: ${formatRest(e.restBetweenSets)}'
                        '${isLast ? '' : '\nBefore next exercise: ${formatRest(e.restAfter)}'}',
                        textAlign: TextAlign.center,
                        style: t.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: _left > 0
                    ? FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                        ),
                        onPressed: _stopRest,
                        icon: const Icon(Icons.timer_outlined),
                        label: Text(
                          '${_betweenExercises ? 'Get ready' : 'Rest'}'
                          '  ${_clock(_left)}  ·  Skip',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      )
                    : OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                        ),
                        onPressed: () => _startRest(e.restBetweenSets),
                        icon: const Icon(Icons.timer_outlined),
                        label: Text(
                          'Start rest  ${_clock(e.restBetweenSets)}',
                          style: const TextStyle(fontSize: 16),
                        ),
                      ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  if (_i > 0)
                    IconButton.outlined(
                      onPressed: () => _go(-1),
                      icon: const Icon(Icons.arrow_back),
                    ),
                  if (_i > 0) const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(56),
                      ),
                      // Pops true when the whole session was finished.
                      onPressed: () =>
                          isLast ? Navigator.pop(context, true) : _go(1),
                      child: Text(
                        isLast ? 'Finish' : 'Next',
                        style: const TextStyle(fontSize: 18),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
