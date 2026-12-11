import 'package:flutter/material.dart';

import 'about_page.dart';
import 'diagrams.dart';
import 'exercises.dart';
import 'l10n.dart';
import 'program_page.dart';
import 'storage.dart';
import 'workout_player.dart';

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
          SnackBar(
            content: Text(
              context.tr('No other exercises left for these body parts.'),
            ),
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
        title: Text(context.tr('Gym')),
        actions: [
          if (!_program)
            IconButton(
              tooltip: context.tr('Shuffle'),
              icon: const Icon(Icons.shuffle),
              onPressed: _parts.isEmpty ? null : () => setState(_regenerate),
            ),
          const AboutButton(),
        ],
      ),
      floatingActionButton: _program || _workout.isEmpty
          ? null
          : FloatingActionButton(
              tooltip: context.tr('Start'),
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
              segments: [
                ButtonSegment(
                  value: false,
                  label: Text(context.tr('Quick workout')),
                ),
                ButtonSegment(
                  value: true,
                  label: Text(context.tr('My program')),
                ),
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
              label: Text(context.tr(p)),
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
                context.tr('Pick the body parts for today.'),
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
                              '${i + 1}  ·  ${context.tr(e.part)}',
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
                              tooltip: context.tr('Replace'),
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
                        context.tr(e.name),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${e.sets} × ${context.repsText(e.reps)}',
                        style: t.bodySmall,
                      ),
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
                              context.tr('Rest {t}', {
                                't': context.restText(e.restBetweenSets),
                              }),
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
