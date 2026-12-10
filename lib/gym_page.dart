import 'package:flutter/material.dart';

import 'diagrams.dart';
import 'exercises.dart';
import 'storage.dart';

class GymPage extends StatefulWidget {
  const GymPage({super.key});

  @override
  State<GymPage> createState() => _GymPageState();
}

class _GymPageState extends State<GymPage> {
  Set<String> _parts = {};
  List<Exercise> _workout = [];

  @override
  void initState() {
    super.initState();
    Storage.loadSelectedParts().then((p) => setState(() {
          _parts = p;
          _regenerate();
        }));
  }

  void _regenerate() {
    _workout = _parts.isEmpty ? [] : pickWorkout(_parts);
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
          IconButton(
            tooltip: 'Shuffle',
            icon: const Icon(Icons.shuffle),
            onPressed:
                _parts.isEmpty ? null : () => setState(_regenerate),
          ),
        ],
      ),
      floatingActionButton: _workout.isEmpty
          ? null
          : FloatingActionButton(
              tooltip: 'Start',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => WorkoutPlayer(exercises: _workout)),
              ),
              child: const Icon(Icons.play_arrow_rounded, size: 32),
            ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
                    child: Text('Pick the body parts for today.',
                        style: t.bodyMedium
                            ?.copyWith(color: scheme.onSurfaceVariant)),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 88),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 0.82,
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
                            Text('${i + 1}  ·  ${e.part}',
                                style: t.labelSmall?.copyWith(
                                    color: scheme.onSurfaceVariant)),
                            Expanded(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 6),
                                child: ExerciseDiagram(e.name),
                              ),
                            ),
                            Text(e.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: t.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w600)),
                            const SizedBox(height: 2),
                            Text(e.prescription, style: t.bodySmall),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class WorkoutPlayer extends StatefulWidget {
  final List<Exercise> exercises;
  const WorkoutPlayer({super.key, required this.exercises});

  @override
  State<WorkoutPlayer> createState() => _WorkoutPlayerState();
}

class _WorkoutPlayerState extends State<WorkoutPlayer> {
  int _i = 0;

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
                          Icon(Icons.threesixty,
                              size: 16, color: scheme.outline),
                          const SizedBox(width: 6),
                          Text('Drag to turn · double-tap to reset',
                              style: t.labelSmall
                                  ?.copyWith(color: scheme.outline)),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Text(e.part.toUpperCase(),
                          style: t.labelLarge?.copyWith(
                              color: scheme.onSurfaceVariant,
                              letterSpacing: 2)),
                      const SizedBox(height: 16),
                      Text(e.name,
                          textAlign: TextAlign.center,
                          style: t.headlineMedium
                              ?.copyWith(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 32),
                      Text('${e.sets} sets',
                          style: t.titleMedium
                              ?.copyWith(color: scheme.onSurfaceVariant)),
                      Text(e.reps,
                          style: t.displayLarge
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      Text(e.reps.endsWith('s') ? 'hold' : 'reps',
                          style: t.titleMedium
                              ?.copyWith(color: scheme.onSurfaceVariant)),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  if (_i > 0)
                    IconButton.outlined(
                      onPressed: () => setState(() => _i--),
                      icon: const Icon(Icons.arrow_back),
                    ),
                  if (_i > 0) const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(56)),
                      onPressed: () => isLast
                          ? Navigator.pop(context)
                          : setState(() => _i++),
                      child: Text(isLast ? 'Finish' : 'Next',
                          style: const TextStyle(fontSize: 18)),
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
