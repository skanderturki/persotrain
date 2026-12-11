/// Tags used to build evidence-based workouts and programs.
/// See docs/program_design.md, section 2.
library;

enum Move {
  squat,
  hinge,
  singleLeg,
  hPush,
  vPush,
  hPull,
  vPull,
  isolation,
  core,
  balance,
  power,
}

enum Equip { barbell, dumbbell, machine, cable, bodyweight, band, bar }

enum Area { knees, back, shoulders, wrists }

enum Muscle {
  chest,
  back,
  shoulders,
  biceps,
  triceps,
  quads,
  hamstrings,
  glutes,
  calves,
  core,
}

class ExerciseInfo {
  final Move move;

  /// Multi-joint exercise.
  final bool compound;

  /// The exercise can be done with any one of these.
  final Set<Equip> equip;

  /// Joints it loads; left out when the user avoids one of them.
  final Set<Area> stress;

  /// Minimum experience: 0 new, 1 some, 2 experienced.
  final int level;

  /// Fractional set counting: 1 = prime mover, 0.5 = helper.
  final Map<Muscle, double> muscles;

  const ExerciseInfo(
    this.move,
    this.equip,
    this.muscles, {
    this.compound = false,
    this.stress = const {},
    this.level = 0,
  });
}

const _bb = {Equip.barbell};
const _db = {Equip.dumbbell};
const _m = {Equip.machine};
const _c = {Equip.cable};
const _bw = {Equip.bodyweight};
const _bar = {Equip.bar};
const _band = {Equip.band};

const exerciseInfo = <String, ExerciseInfo>{
  // Chest
  'Bench Press': ExerciseInfo(
    Move.hPush,
    _bb,
    {Muscle.chest: 1, Muscle.triceps: .5, Muscle.shoulders: .5},
    compound: true,
    stress: {Area.shoulders, Area.wrists},
    level: 1,
  ),
  'Incline Dumbbell Press': ExerciseInfo(
    Move.hPush,
    _db,
    {Muscle.chest: 1, Muscle.shoulders: .5, Muscle.triceps: .5},
    compound: true,
    stress: {Area.shoulders},
  ),
  'Dumbbell Fly': ExerciseInfo(
    Move.isolation,
    _db,
    {Muscle.chest: 1},
    stress: {Area.shoulders},
  ),
  'Cable Crossover': ExerciseInfo(Move.isolation, _c, {Muscle.chest: 1}),
  'Push-Ups': ExerciseInfo(
    Move.hPush,
    _bw,
    {Muscle.chest: 1, Muscle.triceps: .5, Muscle.shoulders: .5},
    compound: true,
    stress: {Area.wrists},
  ),
  'Chest Dips': ExerciseInfo(
    Move.hPush,
    _bar,
    {Muscle.chest: 1, Muscle.triceps: .5, Muscle.shoulders: .5},
    compound: true,
    stress: {Area.shoulders},
    level: 2,
  ),
  'Machine Chest Press': ExerciseInfo(Move.hPush, _m, {
    Muscle.chest: 1,
    Muscle.triceps: .5,
    Muscle.shoulders: .5,
  }, compound: true),
  // Back
  'Pull-Ups': ExerciseInfo(
    Move.vPull,
    _bar,
    {Muscle.back: 1, Muscle.biceps: .5},
    compound: true,
    stress: {Area.shoulders},
    level: 1,
  ),
  'Lat Pulldown': ExerciseInfo(Move.vPull, _c, {
    Muscle.back: 1,
    Muscle.biceps: .5,
  }, compound: true),
  'Barbell Row': ExerciseInfo(
    Move.hPull,
    _bb,
    {Muscle.back: 1, Muscle.biceps: .5},
    compound: true,
    stress: {Area.back},
    level: 1,
  ),
  'Seated Cable Row': ExerciseInfo(Move.hPull, _c, {
    Muscle.back: 1,
    Muscle.biceps: .5,
  }, compound: true),
  'One-Arm Dumbbell Row': ExerciseInfo(Move.hPull, _db, {
    Muscle.back: 1,
    Muscle.biceps: .5,
  }, compound: true),
  'Deadlift': ExerciseInfo(
    Move.hinge,
    _bb,
    {Muscle.glutes: 1, Muscle.hamstrings: 1, Muscle.back: .5},
    compound: true,
    stress: {Area.back},
    level: 2,
  ),
  'Face Pulls': ExerciseInfo(Move.isolation, _c, {
    Muscle.shoulders: 1,
    Muscle.back: .5,
  }),
  // Shoulders
  'Overhead Press': ExerciseInfo(
    Move.vPush,
    _bb,
    {Muscle.shoulders: 1, Muscle.triceps: .5},
    compound: true,
    stress: {Area.shoulders, Area.back},
    level: 1,
  ),
  'Dumbbell Shoulder Press': ExerciseInfo(
    Move.vPush,
    _db,
    {Muscle.shoulders: 1, Muscle.triceps: .5},
    compound: true,
    stress: {Area.shoulders},
  ),
  'Lateral Raise': ExerciseInfo(Move.isolation, _db, {Muscle.shoulders: 1}),
  'Front Raise': ExerciseInfo(Move.isolation, _db, {Muscle.shoulders: 1}),
  'Rear Delt Fly': ExerciseInfo(Move.isolation, _db, {
    Muscle.shoulders: 1,
    Muscle.back: .5,
  }),
  'Arnold Press': ExerciseInfo(
    Move.vPush,
    _db,
    {Muscle.shoulders: 1, Muscle.triceps: .5},
    compound: true,
    stress: {Area.shoulders},
    level: 1,
  ),
  'Upright Row': ExerciseInfo(
    Move.isolation,
    _bb,
    {Muscle.shoulders: 1},
    stress: {Area.shoulders, Area.wrists},
    level: 1,
  ),
  // Biceps
  'Barbell Curl': ExerciseInfo(
    Move.isolation,
    _bb,
    {Muscle.biceps: 1},
    stress: {Area.wrists},
  ),
  'Dumbbell Curl': ExerciseInfo(Move.isolation, _db, {Muscle.biceps: 1}),
  'Hammer Curl': ExerciseInfo(Move.isolation, _db, {Muscle.biceps: 1}),
  'Preacher Curl': ExerciseInfo(Move.isolation, _m, {Muscle.biceps: 1}),
  'Cable Curl': ExerciseInfo(Move.isolation, _c, {Muscle.biceps: 1}),
  'Concentration Curl': ExerciseInfo(Move.isolation, _db, {Muscle.biceps: 1}),
  // Triceps
  'Tricep Pushdown': ExerciseInfo(Move.isolation, _c, {Muscle.triceps: 1}),
  'Skull Crushers': ExerciseInfo(
    Move.isolation,
    _bb,
    {Muscle.triceps: 1},
    stress: {Area.wrists},
    level: 1,
  ),
  'Overhead Tricep Extension': ExerciseInfo(
    Move.isolation,
    _db,
    {Muscle.triceps: 1},
    stress: {Area.shoulders},
  ),
  'Close-Grip Bench Press': ExerciseInfo(
    Move.hPush,
    _bb,
    {Muscle.triceps: 1, Muscle.chest: .5},
    compound: true,
    stress: {Area.wrists},
    level: 1,
  ),
  'Bench Dips': ExerciseInfo(
    Move.isolation,
    _bw,
    {Muscle.triceps: 1},
    stress: {Area.shoulders, Area.wrists},
  ),
  'Tricep Kickback': ExerciseInfo(Move.isolation, _db, {Muscle.triceps: 1}),
  // Legs
  'Back Squat': ExerciseInfo(
    Move.squat,
    _bb,
    {Muscle.quads: 1, Muscle.glutes: 1},
    compound: true,
    stress: {Area.knees, Area.back},
    level: 1,
  ),
  'Leg Press': ExerciseInfo(
    Move.squat,
    _m,
    {Muscle.quads: 1, Muscle.glutes: .5},
    compound: true,
    stress: {Area.knees},
  ),
  'Walking Lunges': ExerciseInfo(
    Move.singleLeg,
    {Equip.dumbbell, Equip.bodyweight},
    {Muscle.quads: 1, Muscle.glutes: 1},
    compound: true,
    stress: {Area.knees},
  ),
  'Leg Extension': ExerciseInfo(
    Move.isolation,
    _m,
    {Muscle.quads: 1},
    stress: {Area.knees},
  ),
  'Leg Curl': ExerciseInfo(Move.isolation, _m, {Muscle.hamstrings: 1}),
  'Romanian Deadlift': ExerciseInfo(
    Move.hinge,
    {Equip.barbell, Equip.dumbbell},
    {Muscle.hamstrings: 1, Muscle.glutes: .5},
    compound: true,
    stress: {Area.back},
  ),
  'Standing Calf Raise': ExerciseInfo(
    Move.isolation,
    {Equip.machine, Equip.bodyweight},
    {Muscle.calves: 1},
  ),
  'Goblet Squat': ExerciseInfo(
    Move.squat,
    _db,
    {Muscle.quads: 1, Muscle.glutes: .5},
    compound: true,
    stress: {Area.knees},
  ),
  // Glutes
  'Hip Thrust': ExerciseInfo(Move.hinge, _bb, {
    Muscle.glutes: 1,
    Muscle.hamstrings: .5,
  }, compound: true),
  'Glute Bridge': ExerciseInfo(Move.hinge, _bw, {
    Muscle.glutes: 1,
    Muscle.hamstrings: .5,
  }, compound: true),
  'Bulgarian Split Squat': ExerciseInfo(
    Move.singleLeg,
    _db,
    {Muscle.quads: 1, Muscle.glutes: 1},
    compound: true,
    stress: {Area.knees},
    level: 1,
  ),
  'Cable Kickback': ExerciseInfo(Move.isolation, _c, {Muscle.glutes: 1}),
  'Step-Ups': ExerciseInfo(
    Move.singleLeg,
    {Equip.dumbbell, Equip.bodyweight},
    {Muscle.quads: 1, Muscle.glutes: 1},
    compound: true,
    stress: {Area.knees},
  ),
  'Sumo Deadlift': ExerciseInfo(
    Move.hinge,
    _bb,
    {Muscle.glutes: 1, Muscle.quads: .5, Muscle.hamstrings: .5},
    compound: true,
    stress: {Area.back},
    level: 2,
  ),
  // Core
  'Plank': ExerciseInfo(Move.core, _bw, {Muscle.core: 1}),
  'Crunches': ExerciseInfo(Move.core, _bw, {Muscle.core: 1}),
  'Hanging Leg Raise': ExerciseInfo(
    Move.core,
    _bar,
    {Muscle.core: 1},
    stress: {Area.shoulders},
    level: 1,
  ),
  'Russian Twist': ExerciseInfo(
    Move.core,
    _bw,
    {Muscle.core: 1},
    stress: {Area.back},
  ),
  'Cable Crunch': ExerciseInfo(Move.core, _c, {Muscle.core: 1}),
  'Ab Wheel Rollout': ExerciseInfo(
    Move.core,
    _bw,
    {Muscle.core: 1},
    stress: {Area.back},
    level: 1,
  ),
  'Side Plank': ExerciseInfo(Move.core, _bw, {Muscle.core: 1}),
  // Home, balance and power
  'Bodyweight Squat': ExerciseInfo(
    Move.squat,
    _bw,
    {Muscle.quads: 1, Muscle.glutes: .5},
    compound: true,
    stress: {Area.knees},
  ),
  'Split Squat': ExerciseInfo(
    Move.singleLeg,
    {Equip.bodyweight, Equip.dumbbell},
    {Muscle.quads: 1, Muscle.glutes: 1},
    compound: true,
    stress: {Area.knees},
  ),
  'Single-Leg Romanian Deadlift': ExerciseInfo(
    Move.hinge,
    {Equip.bodyweight, Equip.dumbbell},
    {Muscle.hamstrings: 1, Muscle.glutes: 1},
    compound: true,
    level: 1,
  ),
  'Inverted Row': ExerciseInfo(Move.hPull, _bw, {
    Muscle.back: 1,
    Muscle.biceps: .5,
  }, compound: true),
  'Band Row': ExerciseInfo(Move.hPull, _band, {
    Muscle.back: 1,
    Muscle.biceps: .5,
  }, compound: true),
  'Band Pulldown': ExerciseInfo(Move.vPull, _band, {
    Muscle.back: 1,
    Muscle.biceps: .5,
  }, compound: true),
  'Pike Push-Up': ExerciseInfo(
    Move.vPush,
    _bw,
    {Muscle.shoulders: 1, Muscle.triceps: .5},
    compound: true,
    stress: {Area.shoulders, Area.wrists},
    level: 2,
  ),
  'Incline Push-Up': ExerciseInfo(
    Move.hPush,
    _bw,
    {Muscle.chest: 1, Muscle.triceps: .5, Muscle.shoulders: .5},
    compound: true,
    stress: {Area.wrists},
  ),
  'Band Pull-Apart': ExerciseInfo(Move.isolation, _band, {
    Muscle.shoulders: 1,
    Muscle.back: .5,
  }),
  'Diamond Push-Up': ExerciseInfo(
    Move.hPush,
    _bw,
    {Muscle.triceps: 1, Muscle.chest: .5},
    compound: true,
    stress: {Area.wrists},
    level: 1,
  ),
  'Band Curl': ExerciseInfo(Move.isolation, _band, {Muscle.biceps: 1}),
  'Fast Sit-to-Stand': ExerciseInfo(
    Move.power,
    _bw,
    {Muscle.quads: 1, Muscle.glutes: .5},
    stress: {Area.knees},
  ),
  'Fast Step-Up': ExerciseInfo(
    Move.power,
    _bw,
    {Muscle.quads: 1, Muscle.glutes: .5},
    stress: {Area.knees},
  ),
  'Single-Leg Stand': ExerciseInfo(Move.balance, _bw, {Muscle.core: 1}),
  'Heel-to-Toe Walk': ExerciseInfo(Move.balance, _bw, {Muscle.core: 1}),
};
