import 'package:flutter_test/flutter_test.dart';
import 'package:persotrain/boxing.dart';
import 'package:persotrain/diagrams.dart';

/// The punching fist must land near the centre line (z ≈ 0, where the
/// target is) and stay on the boxer's side for hooks; otherwise a left jab
/// reads as a right-hand punch.
void main() {
  // pose -> (hand, allowed |z| at the end)
  const checks = {
    'jab': (J.handN, 4.0),
    'cross': (J.handF, 4.0),
    'leadUpper': (J.handN, 4.0),
    'rearUpper': (J.handF, 4.0),
    'bodyJab': (J.handN, 4.0),
    'leadHook': (J.handN, 6.0),
    'rearHook': (J.handF, 6.0),
  };

  test('punches finish on the centre line', () {
    final poses = boxingPoses;
    for (final MapEntry(key: name, value: (hand, tol)) in checks.entries) {
      final m = Diagram(a: poses[name]!).bodyAt(0);
      final z = m[hand]!.z - m[J.hip]!.z;
      // ignore: avoid_print
      print(
        '$name: fist z = ${z.toStringAsFixed(1)}, '
        'reach x = ${(m[hand]!.x - m[J.hip]!.x).toStringAsFixed(1)}',
      );
      expect(z.abs(), lessThanOrEqualTo(tol), reason: name);
    }
  });
}
