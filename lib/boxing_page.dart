import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'about_page.dart';
import 'boxing.dart';
import 'diagrams.dart';
import 'sounds.dart';
import 'storage.dart';

const _roundColorDark = Color(0xFFC6F432);
const _roundColorLight = Color(0xFF6E9400);
const _warnColor = Color(0xFFFF9F0A);
const _restColor = Color(0xFF5AC8FA);

class BoxingPage extends StatefulWidget {
  const BoxingPage({super.key});

  @override
  State<BoxingPage> createState() => _BoxingPageState();
}

class _BoxingPageState extends State<BoxingPage> {
  BoxingSettings _s = const BoxingSettings();
  List<BoxingDrill> _drills = pickDrills(const BoxingSettings().rounds);

  @override
  void initState() {
    super.initState();
    Storage.loadBoxingSettings().then((s) {
      if (!mounted) return;
      setState(() {
        _s = s;
        _drills = pickDrills(s.rounds);
      });
    });
  }

  void _update(BoxingSettings s) {
    setState(() {
      final drills = _drills.take(s.rounds).toList();
      final rng = Random();
      while (drills.length < s.rounds) {
        final fresh = boxingDrills.where((d) => !drills.contains(d)).toList();
        final pool = fresh.isEmpty ? boxingDrills : fresh;
        drills.add(pool[rng.nextInt(pool.length)]);
      }
      _drills = drills;
      _s = s;
    });
    Storage.saveBoxingSettings(s);
  }

  void _replace(int i) => setState(
    () => _drills = [..._drills]..[i] = replacementDrill(_drills, i),
  );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final minutes = (_s.totalSeconds / 60).round();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Boxing'),
        actions: [
          IconButton(
            tooltip: 'Punch numbers',
            icon: const Icon(Icons.help_outline),
            onPressed: () => showPunchGuide(context),
          ),
          IconButton(
            tooltip: 'Shuffle',
            icon: const Icon(Icons.shuffle),
            onPressed: () => setState(() => _drills = pickDrills(_s.rounds)),
          ),
          const AboutButton(),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Start',
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BoxingTimerPage(settings: _s, drills: _drills),
          ),
        ),
        child: const Icon(Icons.play_arrow_rounded, size: 32),
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: true,
                        icon: Icon(Icons.sports_mma),
                        label: Text('Heavy bag'),
                      ),
                      ButtonSegment(
                        value: false,
                        icon: Icon(Icons.accessibility_new),
                        label: Text('Shadow'),
                      ),
                    ],
                    selected: {_s.bag},
                    onSelectionChanged: (v) =>
                        _update(_s.copyWith(bag: v.first)),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _Stepper(
                          label: 'Rounds',
                          value: '${_s.rounds}',
                          onMinus: () =>
                              _update(_s.copyWith(rounds: _s.rounds - 1)),
                          onPlus: () =>
                              _update(_s.copyWith(rounds: _s.rounds + 1)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _Stepper(
                          label: 'Round',
                          value: clock(_s.roundSeconds),
                          onMinus: () => _update(
                            _s.copyWith(roundSeconds: _s.roundSeconds - 30),
                          ),
                          onPlus: () => _update(
                            _s.copyWith(roundSeconds: _s.roundSeconds + 30),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _Stepper(
                          label: 'Rest',
                          value: clock(_s.restSeconds),
                          onMinus: () => _update(
                            _s.copyWith(restSeconds: _s.restSeconds - 15),
                          ),
                          onPlus: () => _update(
                            _s.copyWith(restSeconds: _s.restSeconds + 15),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'About $minutes min · bell starts and ends each round, '
                    'clapper at 10 s left',
                    textAlign: TextAlign.center,
                    style: t.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 88),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 0.64,
              ),
              itemCount: _drills.length,
              itemBuilder: (context, i) {
                final d = _drills[i];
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
                              'Round ${i + 1}',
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
                          child: ExerciseDiagram(
                            d.name,
                            key: ValueKey((d.name, _s.bag)),
                            diagram: d.diagram(bag: _s.bag),
                          ),
                        ),
                      ),
                      Text(
                        d.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        d.calls,
                        style: t.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                        ),
                      ),
                      Text(
                        describeCalls(d.calls),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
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

class _Stepper extends StatelessWidget {
  final String label, value;
  final VoidCallback onMinus, onPlus;
  const _Stepper({
    required this.label,
    required this.value,
    required this.onMinus,
    required this.onPlus,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    const dense = VisualDensity(horizontal: -4, vertical: -4);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: t.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          Row(
            children: [
              IconButton(
                visualDensity: dense,
                iconSize: 20,
                tooltip: 'Less',
                onPressed: onMinus,
                icon: const Icon(Icons.remove),
              ),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    style: t.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              IconButton(
                visualDensity: dense,
                iconSize: 20,
                tooltip: 'More',
                onPressed: onPlus,
                icon: const Icon(Icons.add),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- guide

/// Explains the punch numbers, each with a small looping animation.
Future<void> showPunchGuide(BuildContext context) => showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (context) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: 0.85,
    maxChildSize: 0.95,
    builder: (context, scroll) {
      final t = Theme.of(context).textTheme;
      final scheme = Theme.of(context).colorScheme;
      return ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          Text(
            'Punch numbers',
            style: t.titleLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            'Coaches call combinations by number. 1-2-3-1 means jab, '
            'cross, lead hook, jab, thrown one after the other.\n'
            'For a right-hander the lead hand is the left (in front) and '
            'the rear hand is the right. Left-handers swap sides.',
            style: t.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          for (final m in punchMoves)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        m.code,
                        style: t.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m.name,
                          style: t.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          m.how,
                          style: t.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox.square(
                    dimension: 84,
                    child: ExerciseDiagram(m.name, diagram: m.diagram),
                  ),
                ],
              ),
            ),
        ],
      );
    },
  ),
);

// ---------------------------------------------------------------- timer

class BoxingTimerPage extends StatefulWidget {
  final BoxingSettings settings;
  final List<BoxingDrill> drills;
  const BoxingTimerPage({
    super.key,
    required this.settings,
    required this.drills,
  });

  @override
  State<BoxingTimerPage> createState() => _BoxingTimerPageState();
}

class _BoxingTimerPageState extends State<BoxingTimerPage> {
  late final List<Phase> _phases = buildPhases(widget.settings);
  final _sw = Stopwatch();
  Duration _offset = Duration.zero; // added by "skip"
  Timer? _tick;
  int _phase = 0;
  int _second = BoxingSettings.getReady;
  Duration _left = const Duration(seconds: BoxingSettings.getReady);

  Duration get _elapsed => _sw.elapsed + _offset;
  bool get _done => _phase >= _phases.length;

  @override
  void initState() {
    super.initState();
    Sounds.init();
    _sw.start();
    _tick = Timer.periodic(const Duration(milliseconds: 100), (_) => _update());
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  void _update() {
    final (i, left) = phaseAt(_phases, _elapsed);
    final second = (left.inMilliseconds / 1000).ceil();
    if (i != _phase) {
      final prev = _phases[_phase];
      if (i < _phases.length && _phases[i].kind == PhaseKind.round) {
        Sounds.play(Sound.bellStart);
        HapticFeedback.heavyImpact();
      } else if (prev.kind == PhaseKind.round) {
        Sounds.play(Sound.bellEnd);
        HapticFeedback.heavyImpact();
      }
    } else if (second != _second && !_done) {
      final kind = _phases[i].kind;
      if (kind == PhaseKind.round &&
          second == 10 &&
          widget.settings.roundSeconds > 20) {
        Sounds.play(Sound.clapper);
        HapticFeedback.mediumImpact();
      } else if (kind != PhaseKind.round && second >= 1 && second <= 3) {
        Sounds.play(Sound.beep);
      }
    }
    setState(() {
      _phase = i;
      _second = second;
      _left = left;
    });
    if (_done) {
      _sw.stop();
      _tick?.cancel();
    }
  }

  void _togglePause() {
    setState(() => _sw.isRunning ? _sw.stop() : _sw.start());
  }

  void _skip() {
    if (_done) return;
    _offset += phaseStart(_phases, _phase + 1) - _elapsed;
    _update();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final s = widget.settings;

    if (_done) return _finished(context);

    final ph = _phases[_phase];
    final inRound = ph.kind == PhaseKind.round;
    final color = inRound
        ? (_second <= 10
              ? _warnColor
              : (dark ? _roundColorDark : _roundColorLight))
        : _restColor;
    final title = switch (ph.kind) {
      PhaseKind.getReady => 'GET READY',
      PhaseKind.round => 'ROUND ${ph.round} / ${s.rounds}',
      PhaseKind.rest => 'REST',
      PhaseKind.done => '',
    };
    final drill =
        widget.drills[(ph.round - 1).clamp(0, widget.drills.length - 1)];
    final paused = !_sw.isRunning;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: LinearProgressIndicator(
            value: _elapsed.inMilliseconds / (s.totalSeconds * 1000),
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            children: [
              Expanded(
                flex: 5,
                child: LayoutBuilder(
                  builder: (context, c) {
                    final d =
                        (c.maxWidth < c.maxHeight ? c.maxWidth : c.maxHeight) *
                        0.92;
                    return Center(
                      child: SizedBox.square(
                        dimension: d,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            CircularProgressIndicator(
                              value: _left.inMilliseconds / (ph.seconds * 1000),
                              strokeWidth: 12,
                              strokeCap: StrokeCap.round,
                              color: color,
                              backgroundColor: scheme.surfaceContainerHighest,
                            ),
                            Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    clock(_second),
                                    style: TextStyle(
                                      fontSize: d * 0.24,
                                      fontWeight: FontWeight.w700,
                                      height: 1,
                                      color: _second <= 10 && inRound
                                          ? _warnColor
                                          : scheme.onSurface,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  if (paused)
                                    Text(
                                      'PAUSED',
                                      style: t.labelLarge?.copyWith(
                                        letterSpacing: 2,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => showPunchGuide(context),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        inRound ? drill.calls : 'NEXT · ${drill.calls}',
                        style: t.labelLarge?.copyWith(
                          letterSpacing: 2,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        Icons.help_outline,
                        size: 16,
                        color: scheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
              Text(
                drill.name,
                textAlign: TextAlign.center,
                style: t.titleLarge?.copyWith(fontWeight: FontWeight.w600),
              ),
              Text(
                describeCalls(drill.calls),
                textAlign: TextAlign.center,
                style: t.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
              ),
              Expanded(
                flex: 3,
                child: ExerciseDiagram(
                  drill.name,
                  key: ValueKey((drill.name, s.bag)),
                  tilt: true,
                  diagram: drill.diagram(bag: s.bag),
                ),
              ),
              Text(
                drill.tip,
                textAlign: TextAlign.center,
                style: t.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  IconButton.outlined(
                    tooltip: 'Stop',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.stop_rounded),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(56),
                      ),
                      onPressed: _togglePause,
                      icon: Icon(
                        paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                      ),
                      label: Text(
                        paused ? 'Resume' : 'Pause',
                        style: const TextStyle(fontSize: 18),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton.outlined(
                    tooltip: 'Skip',
                    onPressed: _skip,
                    icon: const Icon(Icons.skip_next_rounded),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _finished(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final s = widget.settings;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Icon(Icons.sports_mma, size: 72, color: scheme.primary),
              const SizedBox(height: 16),
              Text(
                'Workout done',
                style: t.headlineMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                '${s.rounds} rounds of ${clock(s.roundSeconds)}',
                style: t.titleMedium?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const Spacer(),
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                ),
                onPressed: () => Navigator.pop(context),
                child: const Text('Finish', style: TextStyle(fontSize: 18)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
