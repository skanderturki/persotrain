// Boxing workouts: drills (punch combinations and defence) with animated
// 3D diagrams, and the round / rest plan that drives the timer.
//
// Punch numbers follow the usual gym calls for an orthodox stance:
// 1 jab, 2 cross, 3 lead hook, 4 rear hook, 5 lead uppercut,
// 6 rear uppercut; "b" = to the body.

import 'dart:math';

import 'package:flutter/painting.dart';

import 'diagrams.dart';

class BoxingDrill {
  final String name;
  final String calls; // what a coach would shout, e.g. "1-2-3"
  final String tip;
  final List<Pose> frames;
  const BoxingDrill(this.name, this.calls, this.tip, this.frames);

  Diagram diagram({required bool bag}) => _diagrams.putIfAbsent(
    (name, bag),
    () => Diagram.sequence(
      frames,
      props: bag ? const [HeavyBag()] : const [],
      yaw: 35,
      pitch: 12,
    ),
  );
}

final _diagrams = <(String, bool), Diagram>{};

// ---------------------------------------------------------------- poses
// The lead side (left hand, left foot forward) is the figure's near side.

Pose _p({
  double twist = -25,
  List<double> lead = const [40, 165],
  List<double> leadOut = const [8, -12],
  List<double> rear = const [28, 168],
  List<double> rearOut = const [8, -18],
  double torso = 172,
  double dip = 0, // bend the knees
  double lean = 0, // tilt sideways (slips)
  double shift = 0, // move the hips forward / back
}) => Pose(
  torso: torso,
  twist: twist,
  arm: lead,
  armOut: leadOut,
  farArm: rear,
  farArmOut: rearOut,
  roll: lean,
  hipAt: Offset(49 + shift, 67 + dip),
  footN: const Offset(60, 100),
  footF: const Offset(38, 100),
  farFoot: -30, // rear heel up
);

final _guard = _p();
final _jab = _p(twist: -40, lead: [90, 90], leadOut: [-6, -6], shift: 1);
final _cross = _p(twist: 20, rear: [90, 90], rearOut: [-14, -14], shift: 2);
final _leadHook = _p(twist: -55, lead: [90, 90], leadOut: [75, -20]);
final _rearHook = _p(twist: 30, rear: [90, 90], rearOut: [75, -20]);
final _leadUpper = _p(twist: -40, dip: 3, lead: [30, 170], leadOut: [0, -15]);
final _rearUpper = _p(twist: 15, dip: 3, rear: [30, 170], rearOut: [0, -15]);
final _bodyJab = _p(
  twist: -40,
  dip: 6,
  torso: 160,
  lead: [75, 80],
  leadOut: [-6, -6],
);
final _leadHookBody = _p(
  twist: -55,
  dip: 6,
  torso: 160,
  lead: [60, 70],
  leadOut: [70, -25],
);
final _slipOut = _p(lean: 12, dip: 3); // head moves to the rear side
final _slipIn = _p(lean: -12, dip: 3);
final _duck = _p(dip: 9, torso: 160);
final _pullBack = _p(torso: 190, shift: -3);

final boxingDrills = <BoxingDrill>[
  BoxingDrill(
    'Jab',
    '1',
    'Snap it out and straight back to your chin. Double it up now and then.',
    [_guard, _jab, _guard, _jab],
  ),
  BoxingDrill(
    'Jab – Cross',
    '1-2',
    'Turn the rear hip and pivot the back foot on the cross.',
    [_guard, _jab, _guard, _cross],
  ),
  BoxingDrill(
    'Jab – Cross – Hook',
    '1-2-3',
    'Keep the hook tight: elbow at shoulder height, rotate through.',
    [_guard, _jab, _cross, _leadHook],
  ),
  BoxingDrill(
    'Double Jab – Cross',
    '1-1-2',
    'Step in on the second jab, then fire the cross.',
    [_guard, _jab, _guard, _jab, _cross],
  ),
  BoxingDrill(
    'Cross – Hook – Cross',
    '2-3-2',
    'Let every punch load the next one with your hips.',
    [_guard, _cross, _leadHook, _cross],
  ),
  BoxingDrill(
    'Uppercut – Cross',
    '5-2',
    'Dip a little, drive up from the legs, then straight down the middle.',
    [_guard, _leadUpper, _cross],
  ),
  BoxingDrill(
    'Rear Uppercut – Hook',
    '6-3',
    'Short and tight, in close. Hands back to guard every time.',
    [_guard, _rearUpper, _leadHook],
  ),
  BoxingDrill(
    'Body – Head',
    '1b-2',
    'Bend your knees to go to the body, not your waist.',
    [_guard, _bodyJab, _guard, _cross],
  ),
  BoxingDrill(
    'Hook Body – Hook Head',
    '3b-3',
    'Same hand twice: dig to the ribs, then come up top.',
    [_guard, _leadHookBody, _guard, _leadHook],
  ),
  BoxingDrill(
    'Slip & Counter',
    'slip-2',
    'Slip outside the jab and come straight back with the cross.',
    [_guard, _slipOut, _cross],
  ),
  BoxingDrill(
    'Bob & Weave – Hook',
    'roll-3',
    'Bend at the knees under the hook, come up with your own.',
    [_guard, _slipOut, _duck, _slipIn, _leadHook],
  ),
  BoxingDrill(
    'Pull Back – Counter',
    'pull-2',
    'Lean back just out of range, then return fire.',
    [_guard, _pullBack, _guard, _cross],
  ),
  BoxingDrill(
    'Uppercut Flurry',
    '5-6-5-6',
    'Short, fast uppercuts. Stay balanced over your feet.',
    [_guard, _leadUpper, _rearUpper, _leadUpper, _rearUpper],
  ),
  BoxingDrill(
    'Hooks Both Sides',
    '3-4',
    'Rotate fully and keep the other hand on your chin.',
    [_guard, _leadHook, _rearHook],
  ),
  BoxingDrill(
    'Speed Straights',
    '1-2-1-2',
    'Fast and light, nonstop. Breathe out on every punch.',
    [_guard, _jab, _cross, _jab, _cross],
  ),
  BoxingDrill(
    'Four-Punch Combo',
    '1-2-3-2',
    'Put it together, with full power on the last punch.',
    [_guard, _jab, _cross, _leadHook, _cross],
  ),
  BoxingDrill(
    'Defence Round',
    'slip · roll',
    'Move your head, keep your hands up, counter when you see an opening.',
    [_guard, _slipOut, _guard, _slipIn, _duck],
  ),
];

/// One drill per round, no repeats until every drill has been used.
List<BoxingDrill> pickDrills(int rounds, {Random? rng}) {
  rng ??= Random();
  final out = <BoxingDrill>[];
  while (out.length < rounds) {
    final deck = [...boxingDrills]..shuffle(rng);
    out.addAll(deck.take(rounds - out.length));
  }
  return out;
}

/// A random drill not already in [drills] (or any other one if all are).
BoxingDrill replacementDrill(
  List<BoxingDrill> drills,
  int index, {
  Random? rng,
}) {
  rng ??= Random();
  var pool = boxingDrills.where((d) => !drills.contains(d)).toList();
  if (pool.isEmpty) {
    pool = boxingDrills.where((d) => d != drills[index]).toList();
  }
  return pool[rng.nextInt(pool.length)];
}

// ---------------------------------------------------------------- timing

class BoxingSettings {
  final int rounds, roundSeconds, restSeconds;
  final bool bag;
  const BoxingSettings({
    this.rounds = 6,
    this.roundSeconds = 180,
    this.restSeconds = 60,
    this.bag = true,
  });

  static const minRounds = 1, maxRounds = 15;
  static const getReady = 10;

  BoxingSettings copyWith({
    int? rounds,
    int? roundSeconds,
    int? restSeconds,
    bool? bag,
  }) => BoxingSettings(
    rounds: (rounds ?? this.rounds).clamp(minRounds, maxRounds),
    roundSeconds: (roundSeconds ?? this.roundSeconds).clamp(30, 600),
    restSeconds: (restSeconds ?? this.restSeconds).clamp(0, 300),
    bag: bag ?? this.bag,
  );

  /// Whole session including the get-ready countdown.
  int get totalSeconds =>
      getReady + rounds * roundSeconds + (rounds - 1) * restSeconds;

  Map<String, Object> toJson() => {
    'rounds': rounds,
    'round': roundSeconds,
    'rest': restSeconds,
    'bag': bag,
  };

  factory BoxingSettings.fromJson(Map<String, dynamic> j) =>
      const BoxingSettings().copyWith(
        rounds: j['rounds'] as int?,
        roundSeconds: j['round'] as int?,
        restSeconds: j['rest'] as int?,
        bag: j['bag'] as bool?,
      );
}

enum PhaseKind { getReady, round, rest, done }

class Phase {
  final PhaseKind kind;
  final int round; // 1-based round this phase belongs to / leads into
  final int seconds;
  const Phase(this.kind, this.round, this.seconds);
}

List<Phase> buildPhases(BoxingSettings s) => [
  const Phase(PhaseKind.getReady, 1, BoxingSettings.getReady),
  for (var r = 1; r <= s.rounds; r++) ...[
    Phase(PhaseKind.round, r, s.roundSeconds),
    if (r < s.rounds && s.restSeconds > 0)
      Phase(PhaseKind.rest, r + 1, s.restSeconds),
  ],
];

/// Where the session is after [elapsed]: the phase index (== phases.length
/// when finished) and the time left in that phase.
(int, Duration) phaseAt(List<Phase> phases, Duration elapsed) {
  var start = Duration.zero;
  for (var i = 0; i < phases.length; i++) {
    final end = start + Duration(seconds: phases[i].seconds);
    if (elapsed < end) return (i, end - elapsed);
    start = end;
  }
  return (phases.length, Duration.zero);
}

/// Time from the start of the session to the start of phase [index].
Duration phaseStart(List<Phase> phases, int index) =>
    Duration(seconds: phases.take(index).fold(0, (n, p) => n + p.seconds));

String clock(int seconds) =>
    '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
