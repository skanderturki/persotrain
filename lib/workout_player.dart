import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'diagrams.dart';
import 'exercise_info.dart';
import 'exercises.dart';
import 'l10n.dart';
import 'storage.dart';
import 'training_log.dart';

/// Steps through a workout. With [targets] (a program session) each set's
/// weight and reps are logged and the next weight is suggested.
class WorkoutPlayer extends StatefulWidget {
  final List<Exercise> exercises;

  /// One per exercise; null for a quick workout (no logging).
  final List<SetTarget>? targets;

  const WorkoutPlayer({super.key, required this.exercises, this.targets});

  @override
  State<WorkoutPlayer> createState() => _WorkoutPlayerState();
}

/// Logging state for one exercise in this session.
class _Entry {
  double kg = 0;
  bool lb = false;
  int reps = 0;
  final List<LoggedSet> sets = [];
  ExerciseLog? last;
  Advice? advice;
}

class _WorkoutPlayerState extends State<WorkoutPlayer> {
  int _i = 0;
  Timer? _timer;
  int _left = 0; // seconds left on the rest timer
  bool _betweenExercises = false;

  final DateTime _session = DateTime.now();
  TrainingLog? _log;
  late final List<_Entry> _entries = [
    for (final _ in widget.exercises) _Entry(),
  ];

  bool get _logging => widget.targets != null;

  @override
  void initState() {
    super.initState();
    if (_logging) {
      Storage.loadTrainingLog().then((log) {
        if (!mounted) return;
        setState(() {
          _log = log;
          for (final (i, e) in widget.exercises.indexed) {
            final entry = _entries[i];
            final t = widget.targets![i];
            entry.last = log.lastOf(e.name, before: _session);
            final a = advise(t, log.historyOf(e.name));
            entry.advice = a;
            entry.kg = a.kg ?? 0;
            entry.lb = a.lb;
            entry.reps = a.reps;
          }
        });
      });
    }
  }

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

  Future<void> _logSet() async {
    final e = widget.exercises[_i];
    final entry = _entries[_i];
    final t = widget.targets![_i];
    final set = LoggedSet(
      t.hold ? 0 : entry.kg,
      t.hold ? t.minReps : entry.reps,
      lb: entry.lb,
    );
    setState(() => entry.sets.add(set));
    final log = _log ?? TrainingLog();
    log.put(ExerciseLog(e.name, _session, [...entry.sets]));
    // Saved after every set, so leaving early keeps what was done.
    await Storage.saveTrainingLog(log);
    if (entry.sets.length < t.sets) _startRest(e.restBetweenSets);
  }

  void _undoSet() {
    final e = widget.exercises[_i];
    final entry = _entries[_i];
    if (entry.sets.isEmpty) return;
    setState(() => entry.sets.removeLast());
    final log = _log ?? TrainingLog();
    log.put(ExerciseLog(e.name, _session, [...entry.sets]));
    Storage.saveTrainingLog(log);
  }

  Future<void> _editWeight() async {
    final entry = _entries[_i];
    final r = await showDialog<(double, bool)>(
      context: context,
      builder: (_) => _WeightDialog(kg: entry.kg, lb: entry.lb),
    );
    if (r != null) {
      setState(() {
        entry.kg = r.$1;
        entry.lb = r.$2;
      });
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
          padding: EdgeInsets.fromLTRB(24, _logging ? 8 : 24, 24, 24),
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
                          constraints: BoxConstraints(
                            maxHeight: _logging ? 190 : 300,
                          ),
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
                          Flexible(
                            child: Text(
                              context.tr('Drag to turn · double-tap to reset'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.labelSmall?.copyWith(
                                color: scheme.outline,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: _logging ? 12 : 24),
                      Text(
                        context.tr(e.part).toUpperCase(),
                        style: t.labelLarge?.copyWith(
                          color: scheme.onSurfaceVariant,
                          letterSpacing: 2,
                        ),
                      ),
                      SizedBox(height: _logging ? 4 : 16),
                      Text(
                        context.tr(e.name),
                        textAlign: TextAlign.center,
                        style: (_logging ? t.headlineSmall : t.headlineMedium)
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      if (_logging)
                        ..._logPanel(context, e)
                      else
                        ..._prescription(context, e, isLast),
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
                          '${context.tr(_betweenExercises ? 'Get ready' : 'Rest')}'
                          '  ${_clock(_left)}  ·  ${context.tr('Skip')}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      )
                    : _logging
                    ? _logButton(e)
                    : OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                        ),
                        onPressed: () => _startRest(e.restBetweenSets),
                        icon: const Icon(Icons.timer_outlined),
                        label: Text(
                          '${context.tr('Start rest')}  '
                          '${_clock(e.restBetweenSets)}',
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
                        context.tr(isLast ? 'Finish' : 'Next'),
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

  /// Quick workout: big sets × reps display.
  List<Widget> _prescription(BuildContext context, Exercise e, bool isLast) {
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    return [
      const SizedBox(height: 24),
      Text(
        context.tr('{n} sets', {'n': e.sets}),
        style: t.titleMedium?.copyWith(color: scheme.onSurfaceVariant),
      ),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          context.repsText(e.reps),
          style: t.displayLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      Text(
        context.tr(e.isHold ? 'hold' : 'reps'),
        style: t.titleMedium?.copyWith(color: scheme.onSurfaceVariant),
      ),
      if (e.note != null) ...[
        const SizedBox(height: 8),
        Text(
          context.effortText(e.note!),
          textAlign: TextAlign.center,
          style: t.titleSmall,
        ),
      ],
      const SizedBox(height: 16),
      Text(
        context.tr('Rest between sets: {t}', {
              't': context.restText(e.restBetweenSets),
            }) +
            (isLast
                ? ''
                : '\n${context.tr('Before next exercise: {t}', {'t': context.restText(e.restAfter)})}'),
        textAlign: TextAlign.center,
        style: t.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
      ),
    ];
  }

  /// Program session: target, last time, advice, and weight/reps controls.
  List<Widget> _logPanel(BuildContext context, Exercise e) {
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final target = widget.targets![_i];
    final entry = _entries[_i];
    final muted = t.bodyMedium?.copyWith(color: scheme.onSurfaceVariant);

    return [
      const SizedBox(height: 4),
      Text(
        context.tr(
          target.hold
              ? '{sets} sets × {reps} · rest {t}'
              : '{sets} sets × {reps} reps · rest {t}',
          {
            'sets': target.sets,
            'reps': context.repsText(e.reps),
            't': context.restText(e.restBetweenSets),
          },
        ),
        style: t.titleMedium,
      ),
      if (e.note != null) Text(context.effortText(e.note!), style: muted),
      const SizedBox(height: 10),
      if (_log == null)
        const SizedBox(height: 40)
      else ...[
        if (entry.last != null)
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('${context.tr('Last time:')} ', style: muted),
              if (!target.hold) WeightText(entry.last!.topKg, style: muted),
              Text(
                target.hold
                    ? context.tr('{n} sets', {'n': entry.last!.sets.length})
                    : ' × ${entry.last!.sets.map((s) => s.reps).join(', ')}',
                style: muted,
              ),
            ],
          ),
        if (entry.advice != null && !target.hold)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              context.adviceText(entry.advice!),
              textAlign: TextAlign.center,
              style: t.bodyMedium,
            ),
          ),
        const SizedBox(height: 10),
        if (!target.hold)
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _Stepper(
                  label: _weightLabel(e, entry),
                  caption: context.tr('tap to type'),
                  onTap: _editWeight,
                  onMinus: entry.kg <= 0
                      ? null
                      : () => setState(() {
                          final step = weightStep(
                            lower: target.lower,
                            lb: entry.lb,
                          );
                          entry.kg = (entry.kg - step).clamp(0, 1000);
                          if (entry.kg < 1e-6) entry.kg = 0;
                        }),
                  onPlus: () => setState(
                    () => entry.kg += weightStep(
                      lower: target.lower,
                      lb: entry.lb,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                _Stepper(
                  label: context.tr('{n} reps', {'n': entry.reps}),
                  onMinus: entry.reps <= 1
                      ? null
                      : () => setState(() => entry.reps--),
                  onPlus: () => setState(() => entry.reps++),
                ),
              ],
            ),
          ),
        if (entry.sets.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (k, s) in entry.sets.indexed)
                Chip(
                  visualDensity: VisualDensity.compact,
                  avatar: const Icon(Icons.check, size: 16),
                  label: Text(
                    target.hold
                        ? context.tr('Set {n}', {'n': k + 1})
                        : '${s.kg == 0 ? context.tr('BW') : formatNumber(s.lb ? kgToLb(s.kg) : s.kg)}'
                              ' × ${s.reps}',
                  ),
                ),
              ActionChip(
                visualDensity: VisualDensity.compact,
                avatar: const Icon(Icons.undo, size: 16),
                label: Text(context.tr('Undo')),
                onPressed: _undoSet,
              ),
            ],
          ),
        ],
      ],
    ];
  }

  /// 0 kg means bodyweight (or just the band) only for exercises that are
  /// not loaded; for barbells, dumbbells and machines it means "not set".
  String _weightLabel(Exercise e, _Entry entry) {
    if (entry.kg > 0) return context.weightText(entry.kg, lb: entry.lb);
    final equip = exerciseInfo[e.name]?.equip ?? const <Equip>{};
    const loaded = {Equip.barbell, Equip.dumbbell, Equip.machine, Equip.cable};
    if (equip.any(loaded.contains)) return context.tr('Set weight');
    return context.tr(equip.contains(Equip.band) ? 'Band' : 'Bodyweight');
  }

  Widget _logButton(Exercise e) {
    final target = widget.targets![_i];
    final done = _entries[_i].sets.length;
    final all = done >= target.sets;
    return FilledButton.tonalIcon(
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
      onPressed: _log == null ? null : _logSet,
      icon: const Icon(Icons.check),
      // Shrinks with large fonts or long translations instead of cutting off.
      label: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          all
              ? context.tr('Log an extra set')
              : context.tr('Log set {k} of {n}', {
                      'k': done + 1,
                      'n': target.sets,
                    }) +
                    (done + 1 < target.sets
                        ? '  ·  ${context.tr('rest {t}', {'t': _clock(e.restBetweenSets)})}'
                        : ''),
          maxLines: 1,
          style: const TextStyle(fontSize: 16),
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  final String label;
  final String? caption;
  final VoidCallback? onTap;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;
  const _Stepper({
    required this.label,
    this.caption,
    this.onTap,
    this.onMinus,
    this.onPlus,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: onMinus,
          icon: const Icon(Icons.remove_circle_outline),
        ),
        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: t.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    decoration: onTap != null ? TextDecoration.underline : null,
                  ),
                ),
                if (caption != null) Text(caption!, style: t.labelSmall),
              ],
            ),
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: onPlus,
          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
    );
  }
}

/// A weight shown in kg; tap to see it in lb (and back).
class WeightText extends StatefulWidget {
  final double kg;
  final TextStyle? style;
  const WeightText(this.kg, {super.key, this.style});

  @override
  State<WeightText> createState() => _WeightTextState();
}

class _WeightTextState extends State<WeightText> {
  bool _lb = false;

  @override
  Widget build(BuildContext context) => widget.kg == 0
      ? Text(context.tr('Bodyweight'), style: widget.style)
      : GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _lb = !_lb),
          child: Text(
            context.weightText(widget.kg, lb: _lb),
            style: (widget.style ?? const TextStyle()).copyWith(
              decoration: TextDecoration.underline,
              decorationStyle: TextDecorationStyle.dotted,
            ),
          ),
        );
}

/// Type a weight in kg or lb. Pops (kg, enteredInLb).
class _WeightDialog extends StatefulWidget {
  final double kg;
  final bool lb;
  const _WeightDialog({required this.kg, required this.lb});

  @override
  State<_WeightDialog> createState() => _WeightDialogState();
}

class _WeightDialogState extends State<_WeightDialog> {
  late bool _lb = widget.lb;
  late final _text = TextEditingController(
    text: widget.kg == 0
        ? ''
        : formatNumber(widget.lb ? kgToLb(widget.kg) : widget.kg),
  );

  double? get _value {
    final s = _text.text.trim().replaceAll(',', '.');
    if (s.isEmpty) return 0;
    final v = double.tryParse(s);
    return v == null || v < 0 || v > 1000 ? null : v;
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = _value;
    return AlertDialog(
      title: Text(context.tr('Weight')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _text,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
            ],
            decoration: InputDecoration(
              hintText: context.tr('0 = bodyweight'),
              suffixText: context.tr(_lb ? 'lb' : 'kg'),
              errorText: v == null
                  ? context.tr('Enter a number up to 1000')
                  : null,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: false, label: Text(context.tr('kg'))),
              ButtonSegment(value: true, label: Text(context.tr('lb'))),
            ],
            selected: {_lb},
            // Switching the unit keeps the number typed: the plates in front
            // of you are in that unit.
            onSelectionChanged: (s) => setState(() => _lb = s.first),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.tr('Cancel')),
        ),
        FilledButton(
          onPressed: v == null
              ? null
              : () => Navigator.pop(context, (_lb ? lbToKg(v) : v, _lb)),
          child: Text(context.tr('OK')),
        ),
      ],
    );
  }
}
