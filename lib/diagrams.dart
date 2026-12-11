// Animated 3D stick-figure diagrams for every exercise.
//
// Each diagram is two poses (start/end) of a simple skeleton plus equipment.
// The figure loops between the poses so the movement reads at a glance, and
// the user can drag to turn the camera around it.
//
// World coordinates: x = forward (the way the figure faces), y = down
// (floor at y = 100), z = the figure's near side (left of the screen when
// seen from the default side view).
//
// Limb angles (degrees): `a` is the direction in the side (x/y) plane:
// 0 = down, 90 = forward, 180 = up, -90 = backward. The matching `out`
// angle swings the limb sideways, away from the body (negative = across).

import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

// Segment lengths.
const _torsoLen = 28.0;
const _upperArm = 14.0;
const _foreArm = 13.0;
const _thigh = 18.0;
const _shin = 18.0;
const _headR = 5.5;
const _shoulderW = 7.0;
const _hipW = 4.5;
const _floorY = 100.0;

Offset _d(double deg) {
  final r = deg * pi / 180;
  return Offset(sin(r), cos(r));
}

double _angleOf(Offset v) => atan2(v.dx, v.dy) * 180 / pi;

// ---------------------------------------------------------------- 3D math

class V3 {
  final double x, y, z;
  const V3(this.x, this.y, this.z);
  static const zero = V3(0, 0, 0);

  V3 operator +(V3 o) => V3(x + o.x, y + o.y, z + o.z);
  V3 operator -(V3 o) => V3(x - o.x, y - o.y, z - o.z);
  V3 operator *(double s) => V3(x * s, y * s, z * s);
  V3 operator /(double s) => V3(x / s, y / s, z / s);
  double dot(V3 o) => x * o.x + y * o.y + z * o.z;
  V3 cross(V3 o) => V3(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x);
  double get length => sqrt(dot(this));
  V3 get unit => this / max(length, 1e-9);
  Offset get xy => Offset(x, y);
}

V3 _v(Offset o, [double z = 0]) => V3(o.dx, o.dy, z);

/// Limb direction: side-plane angle [a], sideways swing [b] on [side]
/// (+1 near side, -1 far side).
V3 _dir(double a, [double b = 0, double side = 1]) {
  final ar = a * pi / 180, br = b * pi / 180;
  return V3(sin(ar) * cos(br), cos(ar) * cos(br), side * sin(br));
}

/// Rotate [v] around the unit [axis] by [deg] degrees.
V3 _rot(V3 v, V3 axis, double deg) {
  if (deg == 0) return v;
  final r = deg * pi / 180, c = cos(r), s = sin(r);
  return v * c + axis.cross(v) * s + axis * (axis.dot(v) * (1 - c));
}

// ---------------------------------------------------------------- skeleton

enum J {
  hip,
  hipN,
  hipF,
  neck,
  shoulderN,
  shoulderF,
  head,
  elbowN,
  handN,
  elbowF,
  handF,
  kneeN,
  footN,
  toeN,
  kneeF,
  footF,
  toeF,
  nose, // a short tick on the head showing which way the face points
}

const _bones = [
  [J.hip, J.neck],
  [J.neck, J.head],
  [J.shoulderN, J.shoulderF],
  [J.hipN, J.hipF],
  [J.shoulderN, J.elbowN],
  [J.elbowN, J.handN],
  [J.shoulderF, J.elbowF],
  [J.elbowF, J.handF],
  [J.hipN, J.kneeN],
  [J.kneeN, J.footN],
  [J.footN, J.toeN],
  [J.hipF, J.kneeF],
  [J.kneeF, J.footF],
  [J.footF, J.toeF],
];

class Pose {
  final double torso, ts, armScale, legScale, head, foot, twist, roll;
  final double? farFoot;
  final List<double> arm, leg, armOut, legOut;
  final List<double>? farArm, farLeg, farArmOut, farLegOut;
  final Offset? footN, footF; // leg IK targets (world x/y)
  final Offset? hipAt; // pins the hip here (overrides the diagram anchor)

  Pose({
    this.torso = 180,
    this.ts = 1,
    this.arm = const [0, 0],
    this.leg = const [0, 0],
    this.armOut = const [0, 0],
    this.legOut = const [0, 0],
    this.farArm,
    this.farLeg,
    this.farArmOut,
    this.farLegOut,
    this.armScale = 1,
    this.legScale = 1,
    this.head = 0,
    this.foot = 0,
    this.farFoot,
    this.twist = 0,
    this.roll = 0,
    Offset? feet,
    Offset? footN,
    Offset? footF,
    this.hipAt,
  }) : footN = footN ?? feet,
       footF = footF ?? feet;

  Pose _resolve() => Pose(
    torso: torso,
    ts: ts,
    arm: arm,
    leg: leg,
    armOut: armOut,
    legOut: legOut,
    farArm: farArm ?? arm,
    farLeg: farLeg ?? leg,
    farArmOut: farArmOut ?? armOut,
    farLegOut: farLegOut ?? legOut,
    armScale: armScale,
    legScale: legScale,
    head: head,
    foot: foot,
    farFoot: farFoot ?? foot,
    twist: twist,
    roll: roll,
    footN: footN,
    footF: footF,
    hipAt: hipAt,
  );

  static Pose lerp(Pose a, Pose b, double t) {
    double l(double x, double y) => x + (y - x) * t;
    List<double> ll(List<double> x, List<double> y) => [
      l(x[0], y[0]),
      l(x[1], y[1]),
    ];
    Offset? lo(Offset? x, Offset? y) =>
        (x == null || y == null) ? (x ?? y) : Offset.lerp(x, y, t);
    return Pose(
      torso: l(a.torso, b.torso),
      ts: l(a.ts, b.ts),
      arm: ll(a.arm, b.arm),
      leg: ll(a.leg, b.leg),
      armOut: ll(a.armOut, b.armOut),
      legOut: ll(a.legOut, b.legOut),
      farArm: ll(a.farArm!, b.farArm!),
      farLeg: ll(a.farLeg!, b.farLeg!),
      farArmOut: ll(a.farArmOut!, b.farArmOut!),
      farLegOut: ll(a.farLegOut!, b.farLegOut!),
      armScale: l(a.armScale, b.armScale),
      legScale: l(a.legScale, b.legScale),
      head: l(a.head, b.head),
      foot: l(a.foot, b.foot),
      farFoot: l(a.farFoot!, b.farFoot!),
      twist: l(a.twist, b.twist),
      roll: l(a.roll, b.roll),
      footN: lo(a.footN, b.footN),
      footF: lo(a.footF, b.footF),
      hipAt: lo(a.hipAt, b.hipAt),
    );
  }
}

/// How the figure is placed in the world.
class Anchor {
  final J joint;
  final Offset? at, atB; // pin: joint goes exactly here (lerped a→b)
  final double x; // ground: lowest point on the floor, joint at this x

  const Anchor.pin(this.joint, Offset this.at, [this.atB]) : x = 0;
  const Anchor.ground([this.joint = J.footN, this.x = 50])
    : at = null,
      atB = null;
}

/// Space the figure and its props take up, for any camera direction.
class DiagramBounds {
  final double cx, cz, r, ymin, ymax;
  const DiagramBounds(this.cx, this.cz, this.r, this.ymin, this.ymax);
  V3 get center => V3(cx, (ymin + ymax) / 2, cz);
  bool get isFinite =>
      [cx, cz, r, ymin, ymax].every((v) => v.isFinite) && r > 0;
}

class Diagram {
  /// Key poses. Two poses play back and forth; a [Diagram.sequence] steps
  /// through all of them in a loop (e.g. the punches of a combination).
  final List<Pose> frames;
  final bool loop;
  final Anchor anchor;
  final List<Prop> props;
  final bool floor;

  /// Mirror left and right. Unmirrored figures have their right side
  /// towards the default camera, so a figure leading with its near side
  /// stands southpaw; mirroring makes it orthodox.
  final bool mirror;

  /// Default camera: yaw 0 = side view, 90 = front view; pitch = degrees
  /// looking down.
  final double yaw, pitch;

  Diagram({
    required Pose a,
    Pose? b,
    this.anchor = const Anchor.ground(),
    this.props = const [],
    this.floor = true,
    this.yaw = 25,
    this.pitch = 14,
  }) : frames = [a._resolve(), (b ?? a)._resolve()],
       loop = false,
       mirror = false;

  Diagram.sequence(
    List<Pose> poses, {
    this.anchor = const Anchor.ground(),
    this.props = const [],
    this.floor = true,
    this.yaw = 25,
    this.pitch = 14,
    this.mirror = false,
  }) : frames = [for (final p in poses) p._resolve()],
       loop = true;

  /// One animation cycle.
  Duration get period => loop
      ? Duration(milliseconds: 430 * frames.length)
      : const Duration(milliseconds: 2400);

  /// Pose at animation time [t] in 0..1 (already eased for two-pose
  /// diagrams; sequences ease each step themselves).
  Pose poseAt(double t) {
    if (!loop) return Pose.lerp(frames[0], frames[1], t);
    final n = frames.length;
    final x = (t % 1.0) * n;
    final i = x.floor() % n;
    final f = Curves.easeInOutCubic.transform(x - x.floor());
    return Pose.lerp(frames[i], frames[(i + 1) % n], f);
  }

  Map<J, V3> bodyAt(double t) {
    final p = poseAt(t);
    final m = <J, V3>{};
    final up = _dir(p.torso);
    final neck = up * (_torsoLen * p.ts);
    final sOff = _rot(const V3(0, 0, _shoulderW), up, p.twist);
    m[J.hip] = V3.zero;
    m[J.neck] = neck;
    m[J.shoulderN] = neck + sOff;
    m[J.shoulderF] = neck - sOff;
    m[J.hipN] = const V3(0, 0, _hipW);
    m[J.hipF] = const V3(0, 0, -_hipW);
    m[J.head] = neck + _dir(p.torso + p.head) * (3 + _headR);
    m[J.nose] =
        m[J.head]! +
        _rot(_dir(p.torso + p.head - 90), up, p.twist) * (_headR + 1.6);

    void arm(J s, J e, J h, List<double> ang, List<double> out, double side) {
      V3 d(int i) => _rot(_dir(ang[i], out[i], side), up, p.twist);
      m[e] = m[s]! + d(0) * (_upperArm * p.armScale);
      m[h] = m[e]! + d(1) * (_foreArm * p.armScale);
    }

    arm(J.shoulderN, J.elbowN, J.handN, p.arm, p.armOut, 1);
    arm(J.shoulderF, J.elbowF, J.handF, p.farArm!, p.farArmOut!, -1);

    void leg(
      J h,
      J k,
      J f,
      J toe,
      List<double> ang,
      List<double> out,
      double footAng,
      double side,
    ) {
      m[k] = m[h]! + _dir(ang[0], out[0], side) * (_thigh * p.legScale);
      m[f] = m[k]! + _dir(ang[1], out[1], side) * (_shin * p.legScale);
      m[toe] = m[f]! + _dir(ang[1] + 90 + footAng) * 6;
    }

    leg(J.hipN, J.kneeN, J.footN, J.toeN, p.leg, p.legOut, p.foot, 1);
    leg(
      J.hipF,
      J.kneeF,
      J.footF,
      J.toeF,
      p.farLeg!,
      p.farLegOut!,
      p.farFoot!,
      -1,
    );

    if (p.roll != 0) {
      m.updateAll((_, v) => _rot(v, const V3(1, 0, 0), p.roll));
    }

    void shift(V3 s) => m.updateAll((_, v) => v + s);

    if (p.hipAt != null) {
      final d = p.hipAt! - m[J.hip]!.xy;
      shift(V3(d.dx, d.dy, 0));
    } else if (anchor.at != null) {
      final target = Offset.lerp(anchor.at, anchor.atB ?? anchor.at, t)!;
      final d = target - m[anchor.joint]!.xy;
      shift(V3(d.dx, d.dy, 0));
    }

    void ik(J h, J k, J f, J toe, Offset target, double footAng) {
      final hp = m[h]!;
      final v = target - hp.xy;
      final dist = max(v.distance, 0.001);
      final len = _thigh * p.legScale;
      final dd = min(dist, 2 * len - 0.01);
      final u = v / dist;
      final n = Offset(u.dy, -u.dx); // knees bend forward
      final half = dd / 2;
      final knee = hp.xy + u * half + n * sqrt(max(0, len * len - half * half));
      final foot = hp.xy + u * dd;
      m[k] = _v(knee, hp.z);
      m[f] = _v(foot, hp.z);
      m[toe] = m[f]! + _v(_d(_angleOf(foot - knee) + 90 + footAng) * 6);
    }

    if (p.footN != null) ik(J.hipN, J.kneeN, J.footN, J.toeN, p.footN!, p.foot);
    if (p.footF != null) {
      ik(J.hipF, J.kneeF, J.footF, J.toeF, p.footF!, p.farFoot!);
    }

    if (anchor.at == null && p.hipAt == null) {
      final maxY = m.entries
          .where((e) => e.key != J.nose)
          .map((e) => e.value.y)
          .reduce(max);
      shift(V3(anchor.x - m[anchor.joint]!.x, _floorY - maxY, 0));
    }
    if (mirror) m.updateAll((_, v) => V3(v.x, v.y, -v.z));
    return m;
  }

  late final DiagramBounds bounds = () {
    final pts = <(V3, double)>[];
    final steps = loop ? frames.length * 4 : 8;
    for (var i = 0; i <= steps; i++) {
      final m = bodyAt(i / steps);
      for (final o in m.values) {
        pts.add((o, 3));
      }
      pts.add((m[J.head]!, _headR + 1.5));
      for (final prop in props) {
        for (final o in prop.points(m)) {
          pts.add((o, 3));
        }
      }
    }
    var x0 = double.infinity, x1 = -double.infinity;
    var z0 = double.infinity, z1 = -double.infinity;
    var y0 = double.infinity, y1 = -double.infinity;
    for (final (o, pad) in pts) {
      x0 = min(x0, o.x - pad);
      x1 = max(x1, o.x + pad);
      z0 = min(z0, o.z - pad);
      z1 = max(z1, o.z + pad);
      y0 = min(y0, o.y - pad);
      y1 = max(y1, o.y + pad);
    }
    final cx = (x0 + x1) / 2, cz = (z0 + z1) / 2;
    var r = 0.0;
    for (final (o, pad) in pts) {
      r = max(r, sqrt(pow(o.x - cx, 2) + pow(o.z - cz, 2)) + pad);
    }
    if (floor) y1 = max(y1, _floorY + 3);
    return DiagramBounds(cx, cz, r + 3, y0 - 3, y1 + 1);
  }();
}

class DiagramInk {
  final Color ink, equip, accent, bg;
  const DiagramInk(this.ink, this.equip, this.accent, this.bg);

  Paint stroke(Color c, double w) => Paint()
    ..color = c
    ..strokeWidth = w
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  Paint fill(Color c) => Paint()..color = c;
}

// ---------------------------------------------------------------- camera

class DiagramCamera {
  final V3 c;
  final double cy, sy, cp, sp;
  DiagramCamera(this.c, double yaw, double pitch)
    : cy = cos(yaw * pi / 180),
      sy = sin(yaw * pi / 180),
      cp = cos(pitch * pi / 180),
      sp = sin(pitch * pi / 180);

  Offset p(V3 v) {
    final rx = v.x - c.x, ry = v.y - c.y, rz = v.z - c.z;
    final d = rx * sy + rz * cy;
    return Offset(rx * cy - rz * sy, ry * cp + d * sp);
  }

  /// Larger = closer to the camera.
  double depth(V3 v) {
    final rx = v.x - c.x, ry = v.y - c.y, rz = v.z - c.z;
    return (rx * sy + rz * cy) * cp - ry * sp;
  }

  /// Unit vector pointing from the scene towards the camera.
  V3 get toCam => V3(sy * cp, -sp, cy * cp);
}

class _Item {
  final double depth;
  final void Function(Canvas) draw;
  _Item(this.depth, this.draw);
}

/// Collects depth-sorted drawing primitives for one frame.
class Scene {
  final DiagramCamera cam;
  final DiagramInk k;
  final double r;
  final _items = <_Item>[];
  Scene._(this.cam, this.k, this.r);

  double _fade(double depth) => ((r - depth) / (2 * r)).clamp(0.0, 1.0);

  /// Far things fade towards the background.
  Color shade(Color c, double depth, [double amount = 0.55]) =>
      Color.lerp(c, k.bg, _fade(depth) * amount)!;

  void add(double depth, void Function(Canvas) draw) =>
      _items.add(_Item(depth, draw));

  void line(V3 a, V3 b, Color c, double w, {double fade = 0.55}) {
    final d = (cam.depth(a) + cam.depth(b)) / 2;
    final pa = cam.p(a), pb = cam.p(b);
    final col = shade(c, d, fade);
    add(d, (cv) {
      if ((pa - pb).distance < 0.01) {
        cv.drawCircle(pa, w / 2, k.fill(col));
      } else {
        cv.drawLine(pa, pb, k.stroke(col, w));
      }
    });
  }

  void dot(V3 c, double rad, Color col, {double fade = 0.55}) {
    final d = cam.depth(c);
    final pc = cam.p(c), cc = shade(col, d, fade);
    add(d, (cv) => cv.drawCircle(pc, rad, k.fill(cc)));
  }

  void ring(V3 c, double rad, Color col, double w) {
    final d = cam.depth(c);
    final pc = cam.p(c), cc = shade(col, d);
    add(d, (cv) => cv.drawCircle(pc, rad, k.stroke(cc, w)));
  }

  Path _path(List<V3> pts) {
    final path = Path();
    for (var i = 0; i < pts.length; i++) {
      final o = cam.p(pts[i]);
      i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
    }
    return path..close();
  }

  void poly(
    List<V3> pts, {
    Color? fill,
    Color? stroke,
    double w = 1.4,
    double? depth,
  }) {
    final d = depth ?? pts.map(cam.depth).reduce((a, b) => a + b) / pts.length;
    final path = _path(pts);
    final f = fill == null ? null : shade(fill, d, 0.4);
    final s = stroke == null ? null : shade(stroke, d, 0.4);
    add(d, (cv) {
      if (f != null) cv.drawPath(path, k.fill(f));
      if (s != null) cv.drawPath(path, k.stroke(s, w));
    });
  }

  List<V3> _circle(V3 c, V3 normal, double rad) {
    final n = normal.unit;
    var u = n.cross(const V3(0, 1, 0));
    if (u.length < 0.1) u = n.cross(const V3(1, 0, 0));
    u = u.unit;
    final v = n.cross(u);
    return [
      for (var i = 0; i < 20; i++)
        c + u * (rad * cos(i * pi / 10)) + v * (rad * sin(i * pi / 10)),
    ];
  }

  /// A flat round plate, e.g. a weight plate.
  void disc(V3 c, V3 normal, double rad, Color col, {double hole = 0}) {
    final d = cam.depth(c);
    final outer = _path(_circle(c, normal, rad));
    final inner = hole > 0 ? _path(_circle(c, normal, hole)) : null;
    final cc = shade(col, d, 0.4);
    add(d, (cv) {
      cv.drawPath(outer, k.fill(cc));
      if (inner != null) cv.drawPath(inner, k.fill(k.bg));
    });
  }

  void wheel(V3 c, V3 normal, double rad, Color col, double w) {
    final d = cam.depth(c);
    final path = _path(_circle(c, normal, rad));
    final cc = shade(col, d, 0.4);
    add(d, (cv) => cv.drawPath(path, k.stroke(cc, w)));
  }

  void _flush(Canvas canvas) {
    _items.sort((a, b) => a.depth.compareTo(b.depth));
    for (final it in _items) {
      it.draw(canvas);
    }
  }
}

// ---------------------------------------------------------------- props

abstract class Prop {
  const Prop();
  Iterable<V3> points(Map<J, V3> m);
  void emit(Map<J, V3> m, Scene s);
}

/// Seat / backrest: a polyline in the side plane, given [w] half-width.
class Pad extends Prop {
  final List<Offset> pts;
  final double w;
  const Pad(this.pts, {this.w = 8});
  @override
  Iterable<V3> points(m) => [for (final p in pts) _v(p, w), _v(pts.first, -w)];
  @override
  void emit(m, s) {
    for (var i = 0; i + 1 < pts.length; i++) {
      final a = pts[i], b = pts[i + 1];
      s.poly(
        [_v(a, w), _v(b, w), _v(b, -w), _v(a, -w)],
        fill: s.k.equip.withValues(alpha: 0.35),
        stroke: s.k.equip,
        w: 2.2,
      );
    }
  }
}

/// A straight bar or upright in the side plane, at depth [z].
class Post extends Prop {
  final Offset a, b;
  final double width, z;
  const Post(this.a, this.b, {this.width = 2, this.z = 0});
  @override
  Iterable<V3> points(m) => [_v(a, z), _v(b, z)];
  @override
  void emit(m, s) => s.line(_v(a, z), _v(b, z), s.k.equip, width, fade: 0.4);
}

/// A bar between any two 3D points (e.g. a pull-up bar).
class Rod extends Prop {
  final V3 a, b;
  final double width;
  const Rod(this.a, this.b, {this.width = 3});
  @override
  Iterable<V3> points(m) => [a, b];
  @override
  void emit(m, s) => s.line(a, b, s.k.equip, width, fade: 0.4);
}

class Bench extends Prop {
  final double x1, x2, y, w;
  const Bench(this.x1, this.x2, this.y, {this.w = 9});
  @override
  Iterable<V3> points(m) => [V3(x1, y, w), V3(x2, _floorY, -w)];
  @override
  void emit(m, s) {
    s.poly(
      [V3(x1, y, w), V3(x2, y, w), V3(x2, y, -w), V3(x1, y, -w)],
      fill: s.k.equip.withValues(alpha: 0.4),
      stroke: s.k.equip,
      w: 2.2,
    );
    for (final x in [x1 + 4, x2 - 4]) {
      for (final z in [w - 2, 2 - w]) {
        s.line(V3(x, y, z), V3(x, _floorY + 1.5, z), s.k.equip, 1.8, fade: 0.4);
      }
    }
  }
}

/// A box (e.g. a step); [d] is its half-depth.
class Block extends Prop {
  final Rect rect;
  final double d;
  const Block(this.rect, {this.d = 10});
  @override
  Iterable<V3> points(m) => [_v(rect.topLeft, d), _v(rect.bottomRight, -d)];
  @override
  void emit(m, s) {
    final l = rect.left, r = rect.right, t = rect.top, b = rect.bottom;
    final faces = <(V3, List<V3>)>[
      (
        const V3(0, -1, 0),
        [V3(l, t, d), V3(r, t, d), V3(r, t, -d), V3(l, t, -d)],
      ),
      (const V3(0, 0, 1), [V3(l, t, d), V3(r, t, d), V3(r, b, d), V3(l, b, d)]),
      (
        const V3(0, 0, -1),
        [V3(l, t, -d), V3(r, t, -d), V3(r, b, -d), V3(l, b, -d)],
      ),
      (
        const V3(1, 0, 0),
        [V3(r, t, d), V3(r, t, -d), V3(r, b, -d), V3(r, b, d)],
      ),
      (
        const V3(-1, 0, 0),
        [V3(l, t, d), V3(l, t, -d), V3(l, b, -d), V3(l, b, d)],
      ),
    ];
    final eye = s.cam.toCam;
    for (final (n, pts) in faces) {
      final facing = n.dot(eye);
      if (facing <= 0) continue;
      s.poly(
        pts,
        fill: s.k.equip.withValues(alpha: 0.12 + 0.2 * facing),
        stroke: s.k.equip,
        w: 1.4,
      );
    }
  }
}

/// A cable from a fixed pulley to a joint, or (with no [to]) to a handle
/// held in both hands.
class Cable extends Prop {
  final Offset anchor;
  final J? to;
  final double z;
  const Cable(this.anchor, {this.to, this.z = 0});

  V3 _end(Map<J, V3> m) =>
      to != null ? m[to]! : (m[J.handN]! + m[J.handF]!) / 2;

  @override
  Iterable<V3> points(m) => [_v(anchor, z)];
  @override
  void emit(m, s) {
    final a = _v(anchor, z);
    s.line(a, _end(m), s.k.equip, 1.2, fade: 0.4);
    s.ring(a, 2.4, s.k.equip, 1.4);
    if (to != null) {
      s.dot(m[to]!, 2.2, s.k.accent);
    } else {
      final h1 = m[J.handN]!, h2 = m[J.handF]!;
      final dir = (h1 - h2).length < 1 ? const V3(0, 0, 1) : (h1 - h2).unit;
      s.line(h2 - dir * 3, h1 + dir * 3, s.k.accent, 2.4);
    }
  }
}

/// An elastic band: from a fixed [anchor] to each hand, or (with no
/// anchor) stretched between the hands.
class Band extends Prop {
  final Offset? anchor;
  final double z;
  const Band({this.anchor, this.z = 0});

  @override
  Iterable<V3> points(m) => [if (anchor != null) _v(anchor!, z)];

  @override
  void emit(m, s) {
    final hn = m[J.handN]!, hf = m[J.handF]!;
    if (anchor == null) {
      s.line(hf, hn, s.k.accent, 2.2);
      return;
    }
    final a = _v(anchor!, z);
    s.line(a, hn, s.k.accent, 1.8);
    s.line(a, hf, s.k.accent, 1.8);
    s.ring(a, 2.4, s.k.equip, 1.4);
  }
}

class Barbell extends Prop {
  final J at;
  const Barbell({this.at = J.handN});

  (V3, V3) _ends(Map<J, V3> m) {
    if (at != J.handN) {
      final c = m[at]!;
      return (c - const V3(0, 0, 24), c + const V3(0, 0, 24));
    }
    final a = m[J.handF]!, b = m[J.handN]!;
    final gap = (b - a).length;
    final dir = gap < 4 ? const V3(0, 0, 1) : (b - a) / gap;
    final mid = (a + b) / 2;
    final half = gap / 2 + 18;
    return (mid - dir * half, mid + dir * half);
  }

  @override
  Iterable<V3> points(m) {
    final (e1, e2) = _ends(m);
    return [e1, e2, e1 + const V3(0, 7, 0), e2 - const V3(0, 7, 0)];
  }

  @override
  void emit(m, s) {
    final (e1, e2) = _ends(m);
    final dir = (e2 - e1).unit;
    s.line(e1, e2, s.k.accent, 1.8);
    s.disc(e1 + dir * 3, dir, 7, s.k.accent, hole: 1.5);
    s.disc(e2 - dir * 3, dir, 7, s.k.accent, hole: 1.5);
  }
}

class Dumbbells extends Prop {
  final bool both;
  const Dumbbells({this.both = true});
  Iterable<J> get _hands => both ? [J.handN, J.handF] : [J.handN];
  @override
  Iterable<V3> points(m) => [
    for (final j in _hands) ...[
      m[j]! - const V3(4, 4, 5),
      m[j]! + const V3(4, 4, 5),
    ],
  ];
  @override
  void emit(m, s) {
    const axis = V3(0, 0, 1);
    for (final j in _hands) {
      final h = m[j]!;
      s.line(h - axis * 3.5, h + axis * 3.5, s.k.accent, 1.8);
      s.disc(h - axis * 3.5, axis, 3.4, s.k.accent);
      s.disc(h + axis * 3.5, axis, 3.4, s.k.accent);
    }
  }
}

class Handle extends Prop {
  final bool both;
  const Handle({this.both = false});
  @override
  Iterable<V3> points(m) => [m[J.handN]!];
  @override
  void emit(m, s) {
    for (final j in both ? [J.handN, J.handF] : [J.handN]) {
      s.dot(m[j]!, 2.4, s.k.accent);
    }
  }
}

class Wheel extends Prop {
  const Wheel();
  V3 _c(Map<J, V3> m) => (m[J.handN]! + m[J.handF]!) / 2;
  @override
  Iterable<V3> points(m) => [
    _c(m) - const V3(6, 6, 0),
    _c(m) + const V3(6, 6, 0),
  ];
  @override
  void emit(m, s) {
    s.line(m[J.handF]!, m[J.handN]!, s.k.accent, 1.6);
    s.wheel(_c(m), const V3(0, 0, 1), 5, s.k.accent, 2.6);
  }
}

/// Foam roller pad across the shins / ankles.
class Roller extends Prop {
  const Roller();
  @override
  Iterable<V3> points(m) => [m[J.footN]!];
  @override
  void emit(m, s) {
    final f = m[J.footN]!;
    s.line(V3(f.x, f.y, -9), V3(f.x, f.y, 9), s.k.accent, 5.5);
  }
}

/// Leg-press sled plate under the feet; [angle] is the push direction.
class Sled extends Prop {
  final double angle;
  const Sled(this.angle);
  V3 _c(Map<J, V3> m) => _v(m[J.footN]!.xy + _d(angle) * 3);
  @override
  Iterable<V3> points(m) => [_c(m)];
  @override
  void emit(m, s) {
    final c = _c(m), along = _v(_d(angle + 90) * 10);
    const side = V3(0, 0, 10);
    s.poly(
      [c - along + side, c + along + side, c + along - side, c - along - side],
      fill: s.k.accent.withValues(alpha: 0.85),
      stroke: s.k.accent,
      w: 1.5,
    );
  }
}

/// Boxing gloves: a bright ball on each hand so the punches are easy to
/// follow.
class Gloves extends Prop {
  const Gloves();
  @override
  Iterable<V3> points(m) => [m[J.handN]!, m[J.handF]!];
  @override
  void emit(m, s) {
    s.dot(m[J.handN]!, 3.6, s.k.accent, fade: 0.35);
    s.dot(m[J.handF]!, 3.6, s.k.accent, fade: 0.35);
  }
}

/// A heavy bag hanging from a chain, as a vertical cylinder.
class HeavyBag extends Prop {
  final double x, z, top, bottom, r;
  const HeavyBag({
    this.x = 88,
    this.z = 0,
    this.top = 24,
    this.bottom = 80,
    this.r = 9,
  });

  @override
  Iterable<V3> points(m) => [
    V3(x, 12, z),
    V3(x - r, bottom, z - r),
    V3(x + r, bottom, z + r),
  ];

  @override
  void emit(m, s) {
    s.line(V3(x, 12, z), V3(x, top, z), s.k.equip, 1.2, fade: 0.3);
    final c = V3(x, (top + bottom) / 2, z);
    final d = s.cam.depth(c);
    final pt = s.cam.p(V3(x, top, z)), pb = s.cam.p(V3(x, bottom, z));
    final ry = r * s.cam.sp;
    final body = s.shade(s.k.equip, d, 0.3);
    s.add(d, (cv) {
      final side = Path()
        ..addRect(Rect.fromLTRB(pt.dx - r, pt.dy, pt.dx + r, pb.dy))
        ..addOval(Rect.fromCenter(center: pb, width: 2 * r, height: 2 * ry));
      cv.drawPath(side, s.k.fill(body.withValues(alpha: 0.55)));
      cv.drawOval(
        Rect.fromCenter(center: pt, width: 2 * r, height: 2 * ry),
        s.k.fill(body.withValues(alpha: 0.8)),
      );
      // A band around the middle so the bag's turn is visible.
      final mid = s.cam.p(c);
      cv.drawArc(
        Rect.fromCenter(center: mid, width: 2 * r, height: 2 * ry),
        0,
        pi,
        false,
        s.k.stroke(body, 1.2),
      );
    });
  }
}

// ---------------------------------------------------------------- painter

class DiagramPainter extends CustomPainter {
  final Diagram dg;
  final Animation<double> anim;
  final DiagramInk ink;
  final ValueListenable<Offset?>? view; // (yaw, pitch); null = default
  final double? yaw, pitch;

  DiagramPainter(
    this.dg,
    this.anim,
    this.ink, {
    this.view,
    this.yaw,
    this.pitch,
  }) : super(repaint: view == null ? anim : Listenable.merge([anim, view]));

  @override
  void paint(Canvas canvas, Size size) {
    final t = dg.loop ? anim.value : Curves.easeInOutSine.transform(anim.value);
    final m = dg.bodyAt(t);
    final bd = dg.bounds;
    final v = view?.value;
    final yw = yaw ?? v?.dx ?? dg.yaw;
    final pt = pitch ?? v?.dy ?? dg.pitch;
    final cam = DiagramCamera(bd.center, yw, pt);

    final halfH = (bd.ymax - bd.ymin) / 2 * cam.cp + bd.r * cam.sp;
    final s = min(size.width / (2 * bd.r), size.height / (2 * halfH));

    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(s);

    if (dg.floor) _paintFloor(canvas, cam, bd, m);

    final sc = Scene._(cam, ink, bd.r);
    for (final b in _bones) {
      final d = (cam.depth(m[b[0]]!) + cam.depth(m[b[1]]!)) / 2;
      sc.line(m[b[0]]!, m[b[1]]!, ink.ink, 3.6 * (1 + 0.12 * d / bd.r));
    }
    sc.dot(m[J.head]!, _headR, ink.ink);
    sc.line(m[J.head]!, m[J.nose]!, ink.ink, 2.6);
    for (final p in dg.props) {
      p.emit(m, sc);
    }
    sc._flush(canvas);
    canvas.restore();
  }

  void _paintFloor(
    Canvas canvas,
    DiagramCamera cam,
    DiagramBounds bd,
    Map<J, V3> m,
  ) {
    const fy = _floorY + 1.8;
    final r = bd.r - 2;
    final c = V3(bd.cx, fy, bd.cz);
    final disc = Path();
    for (var i = 0; i <= 48; i++) {
      final a = i * pi / 24;
      final o = cam.p(c + V3(r * cos(a), 0, r * sin(a)));
      i == 0 ? disc.moveTo(o.dx, o.dy) : disc.lineTo(o.dx, o.dy);
    }
    canvas.drawPath(disc, ink.fill(ink.equip.withValues(alpha: 0.10)));

    final grid = Path();
    for (final f in [-0.6, -0.3, 0.0, 0.3, 0.6]) {
      final o = f * r, h = sqrt(r * r - o * o);
      for (final (p1, p2) in [
        (V3(o, 0, -h), V3(o, 0, h)),
        (V3(-h, 0, o), V3(h, 0, o)),
      ]) {
        final a = cam.p(c + p1), b = cam.p(c + p2);
        grid
          ..moveTo(a.dx, a.dy)
          ..lineTo(b.dx, b.dy);
      }
    }
    canvas.drawPath(grid, ink.stroke(ink.equip.withValues(alpha: 0.16), 0.6));
    canvas.drawPath(disc, ink.stroke(ink.equip.withValues(alpha: 0.35), 0.8));

    // Soft shadow of the body straight below it.
    Offset onFloor(V3 v) => cam.p(V3(v.x, fy, v.z));
    final shadow = Path();
    for (final b in _bones) {
      final a = onFloor(m[b[0]]!), e = onFloor(m[b[1]]!);
      shadow
        ..moveTo(a.dx, a.dy)
        ..lineTo(e.dx, e.dy);
    }
    canvas.drawPath(shadow, ink.stroke(ink.equip.withValues(alpha: 0.2), 3.6));
  }

  @override
  bool shouldRepaint(DiagramPainter old) =>
      old.dg != dg ||
      old.ink.ink != ink.ink ||
      old.anim != anim ||
      old.view != view ||
      old.yaw != yaw ||
      old.pitch != pitch;
}

/// Animated exercise diagram. Drag sideways to turn the figure; with
/// [tilt] the user can also drag up/down to look from above. Double-tap
/// resets the view.
class ExerciseDiagram extends StatefulWidget {
  final String exercise;
  final bool tilt;

  /// Shown instead of the diagram looked up by [exercise] name.
  final Diagram? diagram;
  const ExerciseDiagram(
    this.exercise, {
    super.key,
    this.tilt = false,
    this.diagram,
  });

  @override
  State<ExerciseDiagram> createState() => _ExerciseDiagramState();
}

class _ExerciseDiagramState extends State<ExerciseDiagram>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this);
  final _view = ValueNotifier<Offset?>(null);

  Diagram? get _dg => widget.diagram ?? exerciseDiagrams[widget.exercise];

  void _run() {
    final dg = _dg;
    if (dg == null) return;
    _c.duration = dg.period;
    if (MediaQuery.of(context).disableAnimations) {
      _c
        ..stop()
        ..value = dg.loop ? 0.25 / dg.frames.length : 1;
    } else {
      _c.repeat(reverse: !dg.loop);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _run();
  }

  @override
  void didUpdateWidget(ExerciseDiagram old) {
    super.didUpdateWidget(old);
    if (old.exercise != widget.exercise || old.diagram != widget.diagram) {
      _view.value = null;
      _c.value = 0;
      _run();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    _view.dispose();
    super.dispose();
  }

  void _turn(Diagram dg, Offset delta) {
    final v = _view.value ?? Offset(dg.yaw, dg.pitch);
    _view.value = Offset(
      (v.dx - delta.dx * 0.7) % 360,
      (v.dy + delta.dy * 0.5).clamp(0.0, 80.0),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dg = _dg;
    final scheme = Theme.of(context).colorScheme;
    if (dg == null) {
      return Icon(Icons.fitness_center, color: scheme.outline);
    }
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = DiagramInk(
      scheme.onSurface,
      scheme.outline,
      dark ? const Color(0xFFC6F432) : const Color(0xFF6E9400),
      scheme.surfaceContainerHighest,
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragUpdate: widget.tilt
          ? null
          : (d) => _turn(dg, Offset(d.delta.dx, 0)),
      onPanUpdate: widget.tilt ? (d) => _turn(dg, d.delta) : null,
      onDoubleTap: () => _view.value = null,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: DiagramPainter(dg, _c, ink, view: _view),
          size: Size.infinite,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- data

const _o = Offset.new;

const _front = 70.0; // default yaw for movements best read from the front

final Map<String, Diagram> exerciseDiagrams = {
  // ---------------- Chest
  'Bench Press': Diagram(
    anchor: Anchor.pin(J.hip, _o(60, 79)),
    a: Pose(torso: -90, arm: [180, 180], armOut: [30, 25], leg: [80, 0]),
    b: Pose(torso: -90, arm: [60, 180], armOut: [65, 0], leg: [80, 0]),
    props: [Bench(20, 66, 84), Barbell()],
  ),
  'Incline Dumbbell Press': Diagram(
    anchor: Anchor.pin(J.hip, _o(60, 80)),
    a: Pose(torso: -125, arm: [145, 145], armOut: [20, 20], leg: [85, 0]),
    b: Pose(torso: -125, arm: [60, 150], armOut: [60, 0], leg: [85, 0]),
    props: [
      Pad([_o(72, 84.5), _o(58, 84.5), _o(30, 64)]),
      Post(_o(52, 85), _o(52, 101)),
      Dumbbells(),
    ],
  ),
  'Dumbbell Fly': Diagram(
    yaw: 45,
    pitch: 28,
    anchor: Anchor.pin(J.hip, _o(60, 79)),
    a: Pose(torso: -90, arm: [180, 180], armOut: [95, 80], leg: [80, 0]),
    b: Pose(torso: -90, arm: [180, 180], armOut: [10, 0], leg: [80, 0]),
    props: [Bench(20, 66, 84), Dumbbells()],
  ),
  'Cable Crossover': Diagram(
    yaw: 55,
    pitch: 18,
    anchor: Anchor.ground(J.footN, 50),
    a: Pose(arm: [110, 105], armOut: [60, 45]),
    b: Pose(arm: [40, 60], armOut: [-5, -30]),
    props: [
      Post(_o(44, 6), _o(44, 101), z: 38),
      Post(_o(44, 6), _o(44, 101), z: -38),
      Cable(_o(44, 10), to: J.handN, z: 38),
      Cable(_o(44, 10), to: J.handF, z: -38),
    ],
  ),
  'Push-Ups': Diagram(
    anchor: Anchor.ground(J.footN, 18),
    a: Pose(torso: 115, arm: [0, 0], leg: [-65, -65]),
    b: Pose(torso: 95, arm: [-120, 15], leg: [-85, -85]),
  ),
  'Chest Dips': Diagram(
    anchor: Anchor.pin(J.handN, _o(50, 48)),
    a: Pose(torso: 165, arm: [0, 0], leg: [10, -60]),
    b: Pose(torso: 160, arm: [-110, 0], leg: [10, -60]),
    props: [
      for (final z in [8.5, -8.5]) ...[
        Post(_o(36, 50.5), _o(64, 50.5), width: 3, z: z),
        Post(_o(40, 50), _o(40, 101), z: z),
      ],
    ],
  ),
  'Machine Chest Press': Diagram(
    anchor: Anchor.pin(J.hip, _o(45, 82)),
    a: Pose(arm: [-80, 90], armOut: [40, 0], leg: [90, 0]),
    b: Pose(arm: [90, 90], armOut: [10, 0], leg: [90, 0]),
    props: [
      Pad([_o(36, 86), _o(60, 86)]),
      Pad([_o(40, 84), _o(40, 50)]),
      Post(_o(48, 86), _o(48, 101)),
      Handle(both: true),
    ],
  ),

  // ---------------- Back
  'Pull-Ups': Diagram(
    yaw: _front,
    floor: false,
    anchor: Anchor.pin(J.handN, _o(50, 14)),
    a: Pose(arm: [180, 180], armOut: [25, 25], leg: [5, -10]),
    b: Pose(arm: [10, 175], armOut: [65, 10], leg: [5, -10]),
    props: [Rod(V3(50, 12, -32), V3(50, 12, 32))],
  ),
  'Lat Pulldown': Diagram(
    anchor: Anchor.pin(J.hip, _o(45, 82)),
    a: Pose(torso: 190, arm: [178, 180], armOut: [25, 20], leg: [90, 0]),
    b: Pose(torso: 190, arm: [-15, 170], armOut: [50, 15], leg: [90, 0]),
    props: [
      Post(_o(28, 4), _o(28, 101)),
      Post(_o(28, 4), _o(44, 4)),
      Pad([_o(34, 86), _o(58, 86)]),
      Post(_o(46, 86), _o(46, 101)),
      Pad([_o(57, 77), _o(67, 77)]),
      Cable(_o(42, 6)),
    ],
  ),
  'Barbell Row': Diagram(
    anchor: Anchor.ground(J.footN, 45),
    a: Pose(torso: 130, arm: [0, 0], leg: [15, -5]),
    b: Pose(torso: 130, arm: [-70, 10], leg: [15, -5]),
    props: [Barbell()],
  ),
  'Seated Cable Row': Diagram(
    anchor: Anchor.pin(J.hip, _o(40, 82)),
    a: Pose(torso: 160, arm: [85, 90], leg: [95, 85]),
    b: Pose(torso: 185, arm: [-25, 90], leg: [95, 85]),
    props: [
      Pad([_o(25, 86), _o(66, 86)]),
      Post(_o(30, 86), _o(30, 101)),
      Post(_o(62, 86), _o(62, 101)),
      Post(_o(81, 68), _o(81, 101), width: 3),
      Cable(_o(86, 80)),
    ],
  ),
  'One-Arm Dumbbell Row': Diagram(
    anchor: Anchor.pin(J.hip, _o(40, 64)),
    a: Pose(
      torso: 108,
      arm: [5, 5],
      farArm: [0, 0],
      leg: [8, -4],
      farLeg: [0, -90],
      farFoot: -90,
    ),
    b: Pose(
      torso: 108,
      arm: [-70, 10],
      farArm: [0, 0],
      leg: [8, -4],
      farLeg: [0, -90],
      farFoot: -90,
    ),
    props: [Bench(16, 74, 86), Dumbbells(both: false)],
  ),
  'Deadlift': Diagram(
    anchor: Anchor.ground(J.footN, 50),
    a: Pose(torso: 100, arm: [-25, -25], leg: [45, -15]),
    b: Pose(),
    props: [Barbell()],
  ),
  'Face Pulls': Diagram(
    yaw: 40,
    pitch: 18,
    anchor: Anchor.ground(J.hip, 45),
    a: Pose(arm: [90, 90], armOut: [-10, -10]),
    b: Pose(arm: [-100, 150], armOut: [70, -20]),
    props: [
      Post(_o(88, 4), _o(88, 101), width: 3),
      Cable(_o(86, 30), to: J.handN),
      Cable(_o(86, 30), to: J.handF),
    ],
  ),

  // ---------------- Shoulders
  'Overhead Press': Diagram(
    a: Pose(arm: [40, 170], armOut: [25, 0]),
    b: Pose(arm: [178, 180], armOut: [15, 10]),
    props: [Barbell()],
  ),
  'Dumbbell Shoulder Press': Diagram(
    yaw: _front,
    a: Pose(arm: [0, 180], armOut: [90, 0]),
    b: Pose(arm: [180, 180], armOut: [20, 5]),
    props: [Dumbbells()],
  ),
  'Lateral Raise': Diagram(
    yaw: _front,
    a: Pose(arm: [0, 0], armOut: [8, 8]),
    b: Pose(arm: [0, 0], armOut: [85, 88]),
    props: [Dumbbells()],
  ),
  'Front Raise': Diagram(
    a: Pose(arm: [5, 5]),
    b: Pose(arm: [92, 92]),
    props: [Dumbbells()],
  ),
  'Rear Delt Fly': Diagram(
    yaw: 50,
    pitch: 20,
    anchor: Anchor.ground(J.footN, 50),
    a: Pose(torso: 110, arm: [0, 0], armOut: [5, 5], leg: [15, -5]),
    b: Pose(torso: 110, arm: [0, 0], armOut: [80, 85], leg: [15, -5]),
    props: [Dumbbells()],
  ),
  'Arnold Press': Diagram(
    yaw: 55,
    a: Pose(arm: [30, 175]),
    b: Pose(arm: [175, 180], armOut: [15, 5]),
    props: [Dumbbells()],
  ),
  'Upright Row': Diagram(
    yaw: _front,
    a: Pose(arm: [5, 5], armOut: [-3, -5]),
    b: Pose(arm: [20, 150], armOut: [55, -70]),
    props: [Barbell()],
  ),

  // ---------------- Biceps
  'Barbell Curl': Diagram(
    a: Pose(arm: [0, 0]),
    b: Pose(arm: [8, 148]),
    props: [Barbell()],
  ),
  'Dumbbell Curl': Diagram(
    a: Pose(arm: [0, 0], farArm: [8, 160]),
    b: Pose(arm: [8, 160], farArm: [0, 0]),
    props: [Dumbbells()],
  ),
  'Hammer Curl': Diagram(
    a: Pose(arm: [0, 5]),
    b: Pose(arm: [5, 150]),
    props: [Dumbbells()],
  ),
  'Preacher Curl': Diagram(
    anchor: Anchor.pin(J.hip, _o(40, 82)),
    a: Pose(torso: 170, arm: [45, 70], leg: [90, 0]),
    b: Pose(torso: 170, arm: [45, 170], leg: [90, 0]),
    props: [
      Pad([_o(44.5, 59), _o(53.7, 68.2)], w: 10),
      Post(_o(52, 67), _o(52, 101)),
      Pad([_o(30, 86), _o(52, 86)]),
      Post(_o(36, 86), _o(36, 101)),
      Barbell(),
    ],
  ),
  'Cable Curl': Diagram(
    anchor: Anchor.ground(J.footN, 40),
    a: Pose(arm: [0, 15]),
    b: Pose(arm: [8, 160]),
    props: [Cable(_o(72, 96))],
  ),
  'Concentration Curl': Diagram(
    anchor: Anchor.pin(J.hip, _o(40, 82)),
    a: Pose(torso: 140, arm: [0, 0], leg: [90, 0], legOut: [20, 10]),
    b: Pose(torso: 140, arm: [0, 165], leg: [90, 0], legOut: [20, 10]),
    props: [Bench(24, 50, 86), Dumbbells(both: false)],
  ),

  // ---------------- Triceps
  'Tricep Pushdown': Diagram(
    anchor: Anchor.ground(J.footN, 40),
    a: Pose(torso: 172, arm: [3, 150], armOut: [0, -15]),
    b: Pose(torso: 172, arm: [3, 8], armOut: [0, -10]),
    props: [
      Post(_o(66, 4), _o(66, 101)),
      Post(_o(56, 4), _o(66, 4)),
      Cable(_o(56, 6)),
    ],
  ),
  'Skull Crushers': Diagram(
    anchor: Anchor.pin(J.hip, _o(60, 79)),
    a: Pose(torso: -90, arm: [-170, -170], leg: [80, 0]),
    b: Pose(torso: -90, arm: [-170, -60], leg: [80, 0]),
    props: [Bench(20, 66, 84), Barbell()],
  ),
  'Overhead Tricep Extension': Diagram(
    a: Pose(arm: [172, 180], armOut: [0, -25]),
    b: Pose(arm: [172, 330], armOut: [0, -25]),
    props: [Dumbbells(both: false)],
  ),
  'Close-Grip Bench Press': Diagram(
    anchor: Anchor.pin(J.hip, _o(60, 79)),
    a: Pose(torso: -90, arm: [180, 180], leg: [80, 0]),
    b: Pose(torso: -90, arm: [80, 170], leg: [80, 0]),
    props: [Bench(20, 66, 84), Barbell()],
  ),
  'Bench Dips': Diagram(
    anchor: Anchor.pin(J.handN, _o(32, 80)),
    a: Pose(torso: 180, arm: [0, 0], feet: _o(64, 100)),
    b: Pose(torso: 175, arm: [-60, 10], feet: _o(64, 100)),
    props: [Bench(6, 34, 84)],
  ),
  'Tricep Kickback': Diagram(
    anchor: Anchor.ground(J.footN, 50),
    a: Pose(torso: 125, arm: [-90, 0], leg: [15, -5]),
    b: Pose(torso: 125, arm: [-90, -90], leg: [15, -5]),
    props: [Dumbbells()],
  ),

  // ---------------- Legs
  'Back Squat': Diagram(
    anchor: Anchor.ground(J.footN, 50),
    a: Pose(torso: 175, arm: [-20, 170], armOut: [40, 0]),
    b: Pose(
      torso: 140,
      arm: [-55, 135],
      armOut: [40, 0],
      leg: [80, -25],
      legOut: [12, 6],
    ),
    props: [Barbell()],
  ),
  'Leg Press': Diagram(
    anchor: Anchor.pin(J.hip, _o(35, 75)),
    a: Pose(torso: -140, arm: [60, 60], armOut: [25, 0], feet: _o(55, 55)),
    b: Pose(torso: -140, arm: [60, 60], armOut: [25, 0], feet: _o(60.5, 49.5)),
    props: [
      Post(_o(52, 66), _o(80, 38), width: 1.5, z: 10),
      Post(_o(52, 66), _o(80, 38), width: 1.5, z: -10),
      Pad([_o(44, 80), _o(32, 79), _o(13, 56)]),
      Post(_o(36, 80), _o(36, 101)),
      Sled(135),
    ],
  ),
  'Walking Lunges': Diagram(
    anchor: Anchor.ground(J.footN, 55),
    a: Pose(),
    b: Pose(leg: [85, 0], farLeg: [-35, -75], farFoot: -105),
  ),
  'Leg Extension': Diagram(
    anchor: Anchor.pin(J.hip, _o(40, 82)),
    a: Pose(arm: [5, 60], armOut: [25, 0], leg: [90, 0]),
    b: Pose(arm: [5, 60], armOut: [25, 0], leg: [90, 88]),
    props: [
      Pad([_o(30, 86), _o(60, 86)]),
      Pad([_o(36, 84), _o(36, 52)]),
      Post(_o(44, 86), _o(44, 101)),
      Roller(),
    ],
  ),
  'Leg Curl': Diagram(
    anchor: Anchor.pin(J.hip, _o(55, 74)),
    a: Pose(
      torso: -90,
      arm: [-60, 0],
      armOut: [20, 0],
      leg: [90, 90],
      foot: -180,
    ),
    b: Pose(
      torso: -90,
      arm: [-60, 0],
      armOut: [20, 0],
      leg: [90, 210],
      foot: -180,
    ),
    props: [Bench(18, 80, 78), Roller()],
  ),
  'Romanian Deadlift': Diagram(
    anchor: Anchor.ground(J.footN, 50),
    a: Pose(arm: [0, 0], leg: [3, -3]),
    b: Pose(torso: 110, arm: [-20, -20], leg: [25, -5]),
    props: [Barbell()],
  ),
  'Standing Calf Raise': Diagram(
    a: Pose(),
    b: Pose(foot: -50),
    props: [Dumbbells()],
  ),
  'Goblet Squat': Diagram(
    anchor: Anchor.ground(J.footN, 50),
    a: Pose(torso: 178, arm: [20, 160], armOut: [0, -30]),
    b: Pose(
      torso: 155,
      arm: [-3, 137],
      armOut: [0, -30],
      leg: [85, -30],
      legOut: [20, 8],
    ),
    props: [Dumbbells(both: false)],
  ),

  // ---------------- Glutes
  'Hip Thrust': Diagram(
    anchor: Anchor.pin(J.neck, _o(30, 72)),
    a: Pose(torso: -132, arm: [48, 48], armOut: [20, 0], feet: _o(64, 100)),
    b: Pose(torso: -90, arm: [75, 90], armOut: [20, 0], feet: _o(64, 100)),
    props: [
      Bench(8, 32, 76, w: 14),
      Barbell(at: J.hip),
    ],
  ),
  'Glute Bridge': Diagram(
    anchor: Anchor.pin(J.neck, _o(25, 96)),
    a: Pose(torso: -90, arm: [90, 90], armOut: [15, 0], feet: _o(68, 100)),
    b: Pose(torso: -70, arm: [90, 90], armOut: [15, 0], feet: _o(68, 100)),
  ),
  'Bulgarian Split Squat': Diagram(
    anchor: Anchor.pin(J.hip, _o(53, 65), _o(47, 80)),
    a: Pose(torso: 178, footN: _o(60, 100), footF: _o(25, 80), farFoot: -60),
    b: Pose(torso: 170, footN: _o(60, 100), footF: _o(25, 80), farFoot: -60),
    props: [Bench(6, 30, 84), Dumbbells()],
  ),
  'Cable Kickback': Diagram(
    anchor: Anchor.ground(J.footF, 45),
    a: Pose(torso: 160, arm: [90, 95], leg: [5, 5], farLeg: [0, 0]),
    b: Pose(torso: 160, arm: [90, 95], leg: [-40, -30], farLeg: [0, 0]),
    props: [
      Post(_o(84, 20), _o(84, 101), width: 3),
      Cable(_o(84, 95), to: J.footN),
    ],
  ),
  'Step-Ups': Diagram(
    anchor: Anchor.pin(J.hip, _o(40, 66), _o(55, 46)),
    a: Pose(torso: 175, footN: _o(57, 80), footF: _o(38, 100)),
    b: Pose(torso: 178, footN: _o(57, 80), footF: _o(62, 72)),
    props: [Block(Rect.fromLTRB(46, 82, 74, 101)), Dumbbells()],
  ),
  'Sumo Deadlift': Diagram(
    yaw: 55,
    anchor: Anchor.ground(J.footN, 50),
    a: Pose(
      torso: 140,
      arm: [0, 0],
      armOut: [-3, -3],
      leg: [60, -10],
      legOut: [35, 15],
    ),
    b: Pose(arm: [0, 0], armOut: [-3, -3], legOut: [24, 24]),
    props: [Barbell()],
  ),

  // ---------------- Core
  'Plank': Diagram(
    anchor: Anchor.ground(J.footN, 22),
    a: Pose(torso: 102, arm: [0, 90], leg: [-78, -78]),
    b: Pose(torso: 104, arm: [0, 90], leg: [-76, -76]),
  ),
  'Crunches': Diagram(
    anchor: Anchor.pin(J.hip, _o(55, 97)),
    a: Pose(torso: -90, arm: [-150, -7], armOut: [30, 0], feet: _o(78, 100)),
    b: Pose(torso: -120, arm: [-180, -37], armOut: [30, 0], feet: _o(78, 100)),
  ),
  'Hanging Leg Raise': Diagram(
    floor: false,
    anchor: Anchor.pin(J.handN, _o(50, 12)),
    a: Pose(arm: [180, 180], armOut: [12, 12]),
    b: Pose(torso: 188, arm: [180, 180], armOut: [12, 12], leg: [90, 90]),
    props: [Rod(V3(50, 10, -28), V3(50, 10, 28))],
  ),
  'Russian Twist': Diagram(
    yaw: 60,
    pitch: 20,
    anchor: Anchor.pin(J.hip, _o(50, 96)),
    a: Pose(
      torso: -140,
      twist: 40,
      arm: [100, 95],
      armOut: [-25, -15],
      leg: [125, 80],
    ),
    b: Pose(
      torso: -140,
      twist: -40,
      arm: [100, 95],
      armOut: [-25, -15],
      leg: [125, 80],
    ),
    props: [Dumbbells(both: false)],
  ),
  'Cable Crunch': Diagram(
    anchor: Anchor.ground(J.kneeN, 50),
    a: Pose(torso: 170, arm: [120, -98], leg: [0, -90], foot: -90),
    b: Pose(torso: 105, arm: [55, -163], leg: [-10, -90], foot: -90),
    props: [Cable(_o(54, 4))],
  ),
  'Ab Wheel Rollout': Diagram(
    anchor: Anchor.ground(J.kneeN, 30),
    a: Pose(torso: 120, arm: [0, 0], leg: [-5, -90], foot: -90),
    b: Pose(torso: 98, arm: [92, 92], leg: [-60, -90], foot: -90),
    props: [Wheel()],
  ),
  'Side Plank': Diagram(
    yaw: 80,
    anchor: Anchor.ground(J.footF, 50),
    a: Pose(
      roll: 70,
      arm: [180, 180],
      armOut: [70, 70],
      farArm: [0, 90],
      farArmOut: [70, 0],
    ),
    b: Pose(
      roll: 64,
      arm: [180, 180],
      armOut: [64, 64],
      farArm: [0, 90],
      farArmOut: [64, 0],
    ),
  ),

  // ---------------- Home, balance and power (weekly program)
  'Bodyweight Squat': Diagram(
    anchor: Anchor.ground(J.footN, 50),
    a: Pose(arm: [90, 90]),
    b: Pose(torso: 150, arm: [90, 90], leg: [85, -30], legOut: [20, 8]),
  ),
  'Split Squat': Diagram(
    anchor: Anchor.pin(J.hip, _o(47, 64), _o(46, 79)),
    a: Pose(torso: 178, footN: _o(62, 100), footF: _o(30, 100), farFoot: -60),
    b: Pose(torso: 176, footN: _o(62, 100), footF: _o(30, 100), farFoot: -60),
  ),
  'Single-Leg Romanian Deadlift': Diagram(
    anchor: Anchor.ground(J.footN, 50),
    a: Pose(arm: [0, 0], leg: [3, -3], farLeg: [-12, -25]),
    b: Pose(torso: 100, arm: [0, 0], leg: [12, -5], farLeg: [-80, -80]),
    props: [Dumbbells(both: false)],
  ),
  'Inverted Row': Diagram(
    anchor: Anchor.pin(J.handN, _o(40, 52)),
    a: Pose(torso: -110, arm: [180, 180], leg: [70, 70]),
    b: Pose(torso: -118, arm: [30, 180], leg: [62, 62]),
    props: [
      for (final z in [9.0, -9.0]) Post(_o(40, 52), _o(40, 101), z: z),
      Rod(V3(40, 52, -14), V3(40, 52, 14)),
    ],
  ),
  'Band Row': Diagram(
    a: Pose(arm: [90, 90]),
    b: Pose(arm: [-25, 90]),
    props: [
      Post(_o(96, 20), _o(96, 101), width: 3),
      Band(anchor: _o(96, 40)),
    ],
  ),
  'Band Pulldown': Diagram(
    a: Pose(arm: [160, 165], armOut: [25, 20]),
    b: Pose(arm: [-15, 170], armOut: [50, 15]),
    props: [
      Post(_o(66, -2), _o(78, -2), width: 3),
      Band(anchor: _o(70, -2)),
    ],
  ),
  'Pike Push-Up': Diagram(
    anchor: Anchor.pin(J.handN, _o(68, 100)),
    a: Pose(torso: 50, arm: [50, 50], leg: [-20, -20]),
    b: Pose(torso: 28, arm: [-35, 45], leg: [-35, -35]),
  ),
  'Incline Push-Up': Diagram(
    anchor: Anchor.ground(J.footN, 15),
    a: Pose(torso: 135, arm: [0, 0], leg: [-45, -45]),
    b: Pose(torso: 122, arm: [-110, 25], leg: [-58, -58]),
    props: [Block(Rect.fromLTRB(60, 72, 84, 101))],
  ),
  'Band Pull-Apart': Diagram(
    yaw: _front,
    a: Pose(arm: [90, 90], armOut: [12, 12]),
    b: Pose(arm: [90, 90], armOut: [80, 80]),
    props: [Band()],
  ),
  'Diamond Push-Up': Diagram(
    yaw: 40,
    anchor: Anchor.ground(J.footN, 18),
    a: Pose(torso: 115, arm: [0, 0], armOut: [-8, -8], leg: [-65, -65]),
    b: Pose(torso: 95, arm: [-120, 15], armOut: [30, -15], leg: [-85, -85]),
  ),
  'Fast Sit-to-Stand': Diagram(
    anchor: Anchor.pin(J.hip, _o(38, 76), _o(54, 55)),
    a: Pose(torso: 150, arm: [90, 90], feet: _o(58, 100)),
    b: Pose(arm: [90, 90], feet: _o(58, 100)),
    props: [Bench(18, 42, 80)],
  ),
  'Fast Step-Up': Diagram(
    anchor: Anchor.pin(J.hip, _o(40, 66), _o(55, 46)),
    a: Pose(
      torso: 175,
      arm: [-20, -10],
      farArm: [30, 60],
      footN: _o(57, 80),
      footF: _o(38, 100),
    ),
    b: Pose(
      torso: 178,
      arm: [30, 60],
      farArm: [-20, -10],
      footN: _o(57, 80),
      footF: _o(62, 72),
    ),
    props: [Block(Rect.fromLTRB(46, 82, 74, 101))],
  ),
  'Band Curl': Diagram(
    a: Pose(arm: [3, 3]),
    b: Pose(arm: [8, 150]),
    props: [Band(anchor: _o(50, 100))],
  ),
  'Single-Leg Stand': Diagram(
    yaw: 40,
    anchor: Anchor.ground(J.footN, 50),
    a: Pose(armOut: [25, 25], farLeg: [20, -10]),
    b: Pose(armOut: [30, 30], farLeg: [80, 0]),
  ),
  'Heel-to-Toe Walk': Diagram(
    yaw: 40,
    anchor: Anchor.ground(J.footN, 50),
    a: Pose(armOut: [40, 40], leg: [22, 0], farLeg: [-22, -22]),
    b: Pose(armOut: [40, 40], leg: [-22, -22], farLeg: [22, 0]),
    props: [Post(_o(10, 100), _o(90, 100), width: 2)],
  ),
};
