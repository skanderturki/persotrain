import 'dart:math';

import 'package:flutter/material.dart';

import 'diagrams.dart';
import 'exercise_info.dart';
import 'exercises.dart';
import 'program.dart';
import 'storage.dart';
import 'training_log.dart';
import 'workout_player.dart';

// ------------------------------------------------------------------ labels

const goalText = {
  Goal.health: (
    'Stay fit and healthy',
    'A balanced workout for the whole body',
  ),
  Goal.muscle: ('Build muscle', 'Bigger, more defined muscles'),
  Goal.strength: ('Get stronger', 'Lift heavier weights'),
  Goal.function: (
    'Move better every day',
    'Climb stairs, get up from a chair, keep your balance, carry shopping',
  ),
};

const experienceText = {
  Experience.beginner: ('New to training', 'Less than 3 months'),
  Experience.some: ('Some experience', '3 to 12 months'),
  Experience.experienced: ('Experienced', 'More than a year'),
};

const equipmentText = {
  Equipment.gym: ('Gym', 'Machines, cables, barbells and dumbbells'),
  Equipment.dumbbells: ('Home with dumbbells', 'Dumbbells and a bench'),
  Equipment.bodyweight: (
    'Bodyweight only',
    'Resistance bands if you have them',
  ),
};

const ageText = {
  AgeBand.under40: '18–39',
  AgeBand.from40: '40–59',
  AgeBand.from60: '60–69',
  AgeBand.from70: '70 or older',
};

const areaText = {
  Area.knees: 'Knees',
  Area.back: 'Lower back',
  Area.shoulders: 'Shoulders',
  Area.wrists: 'Wrists',
};

const muscleText = {
  Muscle.chest: 'Chest',
  Muscle.back: 'Back',
  Muscle.shoulders: 'Shoulders',
  Muscle.biceps: 'Biceps',
  Muscle.triceps: 'Triceps',
  Muscle.quads: 'Quads',
  Muscle.hamstrings: 'Hamstrings',
  Muscle.glutes: 'Glutes',
  Muscle.calves: 'Calves',
  Muscle.core: 'Core',
};

/// Adapted from the ACSM pre-participation screening (Riebe et al. 2015).
const healthQuestions = [
  'Has a doctor ever said you have a heart condition or high blood pressure?',
  'Do you get chest pain, or feel faint or dizzy, during physical activity?',
  'Do you have a bone, joint or back problem that exercise could make worse?',
  'Are you pregnant, or have you given birth in the last 6 months?',
  'Do you take medicine for your heart, blood pressure or blood sugar?',
];

String summaryOf(UserProfile p) =>
    '${goalText[p.goal]!.$1} · ${p.days} days · ${p.minutes} min';

// ------------------------------------------------------------ program view

/// The "My program" side of the Gym tab.
class ProgramView extends StatefulWidget {
  const ProgramView({super.key});

  @override
  State<ProgramView> createState() => _ProgramViewState();
}

class _ProgramViewState extends State<ProgramView> {
  SavedProgram? _saved;
  Program? _program;
  TrainingLog _log = TrainingLog();
  bool _loading = true;
  final _rng = Random();

  @override
  void initState() {
    super.initState();
    _reloadLog();
    Storage.loadProgram().then((s) {
      if (mounted) _set(s);
    });
  }

  Future<void> _reloadLog() async {
    final log = await Storage.loadTrainingLog();
    if (mounted) setState(() => _log = log);
  }

  void _set(SavedProgram? s) => setState(() {
    _saved = s;
    _program = s?.program;
    _loading = false;
  });

  Future<void> _save(SavedProgram s) async {
    _set(s);
    await Storage.saveProgram(s);
  }

  Future<void> _setUp() async {
    final r = await Navigator.push<(UserProfile, bool)>(
      context,
      MaterialPageRoute(
        builder: (_) => ProgramSetupPage(initial: _saved?.profile),
      ),
    );
    if (r == null) return;
    final (profile, needsDoctor) = r;
    final old = _saved;
    await _save(
      old == null
          ? SavedProgram(
              profile: profile,
              seed: DateTime.now().millisecondsSinceEpoch % 100000,
              started: DateTime.now(),
              needsDoctor: needsDoctor,
            )
          // New answers rebuild the plan, so earlier swaps no longer apply.
          : old.copyWith(
              profile: profile,
              next: 0,
              needsDoctor: needsDoctor,
              swaps: const {},
            ),
    );
  }

  Future<void> _menu(String v) async {
    final s = _saved!;
    switch (v) {
      case 'edit':
        await _setUp();
      case 'vary':
        await _save(s.copyWith(seed: s.seed + 1, next: 0, swaps: const {}));
      case 'delete':
        final ok = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('Delete your program?'),
            content: const Text('Your answers will be removed.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: const Text('Delete'),
              ),
            ],
          ),
        );
        if (ok != true) return;
        await Storage.clearProgram();
        _set(null);
    }
  }

  /// ↻: another exercise for the same slot, remembered with the program.
  Future<void> _replace(int day, int index) async {
    final s = _saved!;
    final options = swapOptions(_program!, day, index);
    if (options.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'No other exercise fits here with your equipment and joints.',
            ),
          ),
        );
      return;
    }
    // Prefer exercises not used elsewhere in the week.
    final fresh = options.where((n) {
      for (final d in _program!.days) {
        if (d.exercises.any((x) => x.exercise.name == n)) return false;
      }
      return true;
    }).toList();
    final pool = fresh.isNotEmpty ? fresh : options;
    final name = pool[_rng.nextInt(pool.length)];
    await _save(s.copyWith(swaps: {...s.swaps, '$day:$index': name}));
  }

  Future<void> _start(int dayIndex) async {
    final s = _saved!;
    final day = _program!.days[dayIndex];
    final week = s.weekOn(DateTime.now());
    final done = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => WorkoutPlayer(
          exercises: [for (final x in day.exercises) sessionExercise(x, week)],
          targets: [for (final x in day.exercises) targetOf(x, week)],
        ),
      ),
    );
    await _reloadLog();
    if (done == true && mounted) {
      await _save(s.copyWith(next: (dayIndex + 1) % _program!.days.length));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const SizedBox.shrink();
    final s = _saved;
    final prog = _program;
    if (s == null || prog == null) return _Intro(onStart: _setUp);

    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final next = s.next.clamp(0, prog.days.length - 1);
    final week = s.weekOn(DateTime.now());

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 32),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                summaryOf(s.profile),
                style: t.titleSmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Program options',
              onSelected: _menu,
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'edit',
                  child: ListTile(
                    leading: Icon(Icons.edit_outlined),
                    title: Text('Edit answers'),
                  ),
                ),
                PopupMenuItem(
                  value: 'vary',
                  child: ListTile(
                    leading: Icon(Icons.shuffle),
                    title: Text('New variation'),
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: ListTile(
                    leading: Icon(Icons.delete_outline),
                    title: Text('Delete program'),
                  ),
                ),
              ],
            ),
          ],
        ),
        if (s.needsDoctor)
          _Notice(
            icon: Icons.medical_services_outlined,
            color: scheme.errorContainer,
            onColor: scheme.onErrorContainer,
            text:
                'You answered yes to a health question. Check with your '
                'doctor before starting this program.',
          ),
        for (final n in prog.notes)
          _Notice(
            icon: Icons.info_outline,
            color: scheme.secondaryContainer,
            onColor: scheme.onSecondaryContainer,
            text: n,
          ),
        const SizedBox(height: 8),
        _NextSession(
          day: prog.days[next],
          profile: s.profile,
          week: week,
          onStart: () => _start(next),
        ),
        const SizedBox(height: 20),
        Text('Week plan', style: t.titleMedium),
        const SizedBox(height: 4),
        for (final (i, d) in prog.days.indexed)
          _DayTile(
            day: d,
            profile: s.profile,
            week: week,
            log: _log,
            isNext: i == next,
            onStart: () => _start(i),
            onReplace: (k) => _replace(i, k),
          ),
        const SizedBox(height: 20),
        Text('Weekly sets per muscle', style: t.titleMedium),
        const SizedBox(height: 8),
        _VolumeBars(program: prog),
        const SizedBox(height: 20),
        Text(
          'General guidance for healthy adults, not medical advice. '
          'How it is built: ⓘ About.',
          textAlign: TextAlign.center,
          style: t.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _Intro extends StatelessWidget {
  final VoidCallback onStart;
  const _Intro({required this.onStart});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.event_note_outlined, size: 56, color: scheme.outline),
            const SizedBox(height: 16),
            Text(
              'A weekly program made for you',
              textAlign: TextAlign.center,
              style: t.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Answer 8 short questions. Your program follows the 2026 '
              'guidance of the American College of Sports Medicine.',
              textAlign: TextAlign.center,
              style: t.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: onStart,
              child: const Text('Set up my program'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color onColor;
  final String text;
  const _Notice({
    required this.icon,
    required this.color,
    required this.onColor,
    required this.text,
  });

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: onColor),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: onColor),
          ),
        ),
      ],
    ),
  );
}

class _NextSession extends StatelessWidget {
  final ProgramDay day;
  final UserProfile profile;
  final int week;
  final VoidCallback onStart;
  const _NextSession({
    required this.day,
    required this.profile,
    required this.week,
    required this.onStart,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'NEXT SESSION · WEEK $week',
            style: t.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(day.name, style: t.headlineSmall),
          Text(
            '${day.exercises.length} exercises · '
            'about ${day.minutes(profile).round()} min',
            style: t.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          Text(
            day.exercises.map((x) => x.exercise.name).join(' · '),
            style: t.bodySmall,
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onStart,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Start'),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayTile extends StatelessWidget {
  final ProgramDay day;
  final UserProfile profile;
  final int week;
  final TrainingLog log;
  final bool isNext;
  final VoidCallback onStart;
  final void Function(int index) onReplace;
  const _DayTile({
    required this.day,
    required this.profile,
    required this.week,
    required this.log,
    required this.isNext,
    required this.onStart,
    required this.onReplace,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return ExpansionTile(
      tilePadding: const EdgeInsets.symmetric(horizontal: 4),
      childrenPadding: const EdgeInsets.only(bottom: 8),
      title: Text(day.name),
      subtitle: Text(
        '${day.exercises.length} exercises · '
        'about ${day.minutes(profile).round()} min'
        '${isNext ? ' · next' : ''}',
      ),
      children: [
        for (final (k, x) in day.exercises.indexed)
          _ExerciseRow(
            key: ValueKey('${x.exercise.name}@$k'),
            x: sessionExercise(x, week),
            history: log.historyOf(x.exercise.name),
            target: targetOf(x, week),
            onReplace: () => onReplace(k),
          ),
        if (day.missing.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
            child: Text(
              'Not filled: ${day.missing.map((s) => s.label).join(', ')}',
              style: t.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: onStart,
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('Start this session'),
          ),
        ),
      ],
    );
  }
}

class _ExerciseRow extends StatelessWidget {
  final Exercise x;
  final List<ExerciseLog> history;
  final SetTarget target;
  final VoidCallback onReplace;
  const _ExerciseRow({
    super.key,
    required this.x,
    required this.history,
    required this.target,
    required this.onReplace,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Row(
        children: [
          SizedBox(width: 56, height: 56, child: ExerciseDiagram(x.name)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(x.name, style: t.titleSmall),
                Text(
                  '${x.prescription} · rest ${formatRest(x.restBetweenSets)}',
                  style: t.bodySmall,
                ),
                if (x.note != null)
                  Text(
                    x.note!,
                    style: t.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                if (history.isNotEmpty && !target.hold) _lastAndNext(context),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Replace',
            color: scheme.onSurfaceVariant,
            onPressed: onReplace,
            icon: const Icon(Icons.autorenew),
          ),
        ],
      ),
    );
  }
}

extension on _ExerciseRow {
  /// "Last: 40 kg × 12, 12 · Next: 42.5 kg" (tap a weight for lb).
  Widget _lastAndNext(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall;
    final last = history.last;
    final a = advise(target, history);
    return Wrap(
      children: [
        Text('Last: ', style: style),
        WeightText(last.topKg, style: style),
        Text(' × ${last.sets.map((s) => s.reps).join(', ')}', style: style),
        if (a.kg != null && a.kg! > last.topKg) ...[
          Text('  ·  Next: ', style: style),
          WeightText(
            a.kg!,
            style: style?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ],
    );
  }
}

class _VolumeBars extends StatelessWidget {
  final Program program;
  const _VolumeBars({required this.program});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final w = program.weeklySets;
    final target = program.profile.goal == Goal.muscle
        ? muscleTarget(program.profile.experience)
        : null;
    String fmt(double v) =>
        v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);

    return Column(
      children: [
        for (final m in [...majorMuscles, Muscle.calves, Muscle.core])
          if ((w[m] ?? 0) > 0 || majorMuscles.contains(m))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  SizedBox(width: 92, child: Text(muscleText[m]!)),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        minHeight: 8,
                        value: ((w[m] ?? 0) / maxWeeklySets).clamp(0, 1),
                        color: target != null && (w[m] ?? 0) < target
                            ? scheme.outline
                            : scheme.primary,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 40,
                    child: Text(
                      fmt(w[m] ?? 0),
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        const SizedBox(height: 6),
        Text(
          target != null
              ? 'Target: ${target.round()} or more sets per muscle, never '
                    'more than ${maxWeeklySets.round()}. A helper muscle '
                    'counts as half a set.'
              : 'Bar full = ${maxWeeklySets.round()} sets, the most that '
                    'still helps. A helper muscle counts as half a set.',
          style: t.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------ setup wizard

/// The 8 questions. Pops (profile, needsDoctor).
class ProgramSetupPage extends StatefulWidget {
  final UserProfile? initial;
  const ProgramSetupPage({super.key, this.initial});

  @override
  State<ProgramSetupPage> createState() => _ProgramSetupPageState();
}

class _ProgramSetupPageState extends State<ProgramSetupPage> {
  static const _steps = 8;
  int _step = 0;

  Goal? _goal;
  int? _days;
  int? _minutes;
  Experience? _experience;
  Equipment? _equipment;
  bool _pullUpBar = false;
  AgeBand? _age;
  final Set<Area> _avoid = {};
  final List<bool?> _health = List.filled(healthQuestions.length, null);

  @override
  void initState() {
    super.initState();
    final p = widget.initial;
    if (p != null) {
      _goal = p.goal;
      _days = p.days;
      _minutes = p.minutes;
      _experience = p.experience;
      _equipment = p.equipment;
      _pullUpBar = p.pullUpBar;
      _age = p.age;
      _avoid.addAll(p.avoid);
    }
  }

  bool get _answered => switch (_step) {
    0 => _goal != null,
    1 => _days != null,
    2 => _minutes != null,
    3 => _experience != null,
    4 => _equipment != null,
    5 => _age != null,
    6 => true,
    _ => _health.every((h) => h != null),
  };

  void _next() {
    if (_step < _steps - 1) {
      setState(() => _step++);
      return;
    }
    Navigator.pop(context, (
      UserProfile(
        goal: _goal!,
        days: _days!,
        minutes: _minutes!,
        experience: _experience!,
        equipment: _equipment!,
        pullUpBar: _equipment != Equipment.gym && _pullUpBar,
        age: _age!,
        avoid: {..._avoid},
      ),
      _health.any((h) => h == true),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _step--);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Your program'),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(3),
            child: LinearProgressIndicator(value: (_step + 1) / _steps),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                  children: [
                    Text(
                      'Question ${_step + 1} of $_steps',
                      style: t.labelMedium,
                    ),
                    const SizedBox(height: 4),
                    ..._question(context),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Row(
                  children: [
                    if (_step > 0)
                      IconButton.outlined(
                        tooltip: 'Back',
                        onPressed: () => setState(() => _step--),
                        icon: const Icon(Icons.arrow_back),
                      ),
                    if (_step > 0) const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                        ),
                        onPressed: _answered ? _next : null,
                        child: Text(
                          _step == _steps - 1 ? 'Create my program' : 'Next',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _question(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    Widget title(String s, [String? sub]) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s, style: t.headlineSmall),
          if (sub != null) ...[
            const SizedBox(height: 4),
            Text(
              sub,
              style: t.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ],
      ),
    );

    switch (_step) {
      case 0:
        return [
          title('What is your main goal?'),
          for (final g in Goal.values)
            _Choice(
              title: goalText[g]!.$1,
              subtitle: goalText[g]!.$2,
              selected: _goal == g,
              onTap: () => setState(() => _goal = g),
            ),
        ];
      case 1:
        return [
          title(
            'How many days a week can you train?',
            'Two days a week already works well. Pick what you can keep '
                'up: sticking with it matters most.',
          ),
          for (final d in [2, 3, 4, 5])
            _Choice(
              title: '$d days',
              selected: _days == d,
              onTap: () => setState(() => _days = d),
            ),
        ];
      case 2:
        return [
          title('How long can each session be?', 'Including the warm-up.'),
          for (final m in [30, 45, 60])
            _Choice(
              title: '$m minutes',
              selected: _minutes == m,
              onTap: () => setState(() => _minutes = m),
            ),
        ];
      case 3:
        return [
          title('How much strength training have you done?'),
          for (final e in Experience.values)
            _Choice(
              title: experienceText[e]!.$1,
              subtitle: experienceText[e]!.$2,
              selected: _experience == e,
              onTap: () => setState(() => _experience = e),
            ),
        ];
      case 4:
        return [
          title('Where will you train?'),
          for (final e in Equipment.values)
            _Choice(
              title: equipmentText[e]!.$1,
              subtitle: equipmentText[e]!.$2,
              selected: _equipment == e,
              onTap: () => setState(() => _equipment = e),
            ),
          if (_equipment != null && _equipment != Equipment.gym)
            SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              title: const Text('I have a pull-up bar'),
              value: _pullUpBar,
              onChanged: (v) => setState(() => _pullUpBar = v),
            ),
        ];
      case 5:
        return [
          title(
            'How old are you?',
            'From 60, the program adds balance and quick-step exercises '
                'and keeps every set further from failure.',
          ),
          for (final a in AgeBand.values)
            _Choice(
              title: ageText[a]!,
              selected: _age == a,
              onTap: () => setState(() => _age = a),
            ),
        ];
      case 6:
        return [
          title(
            'Any joints to spare?',
            'Optional. Exercises that load them are left out.',
          ),
          for (final a in Area.values)
            CheckboxListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(areaText[a]!),
              value: _avoid.contains(a),
              onChanged: (v) =>
                  setState(() => v == true ? _avoid.add(a) : _avoid.remove(a)),
            ),
        ];
      default:
        final anyYes = _health.any((h) => h == true);
        return [
          title('Health check', 'Your answers stay on this phone.'),
          for (final (i, q) in healthQuestions.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(q, style: t.bodyLarge),
                  const SizedBox(height: 6),
                  SegmentedButton<bool>(
                    emptySelectionAllowed: true,
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: false, label: Text('No')),
                      ButtonSegment(value: true, label: Text('Yes')),
                    ],
                    selected: {if (_health[i] != null) _health[i]!},
                    onSelectionChanged: (s) =>
                        setState(() => _health[i] = s.isEmpty ? null : s.first),
                  ),
                ],
              ),
            ),
          if (anyYes)
            _Notice(
              icon: Icons.medical_services_outlined,
              color: scheme.errorContainer,
              onColor: scheme.onErrorContainer,
              text:
                  'Please check with your doctor before starting this '
                  'program. You can still create it now.',
            ),
        ];
    }
  }
}

class _Choice extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;
  const _Choice({
    required this.title,
    this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected
            ? scheme.secondaryContainer
            : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        child: ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: selected ? scheme.primary : Colors.transparent,
              width: 2,
            ),
          ),
          title: Text(title),
          subtitle: subtitle == null ? null : Text(subtitle!),
          trailing: selected
              ? Icon(Icons.check_circle, color: scheme.primary)
              : null,
          onTap: onTap,
        ),
      ),
    );
  }
}
