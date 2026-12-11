import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:persotrain/exercise_info.dart';
import 'package:persotrain/exercises.dart';

void main() {
  test('every exercise is tagged, and every tag names an exercise', () {
    final names = exerciseLibrary.map((e) => e.name).toSet();
    expect(names.difference(exerciseInfo.keys.toSet()), isEmpty);
    expect(exerciseInfo.keys.toSet().difference(names), isEmpty);
  });

  test('tags are consistent', () {
    exerciseInfo.forEach((name, info) {
      expect(info.equip, isNotEmpty, reason: name);
      expect(
        info.muscles.values.where((v) => v == 1),
        isNotEmpty,
        reason: '$name needs a prime mover',
      );
      expect(info.level, inInclusiveRange(0, 2), reason: name);
      final multiJoint = {
        Move.squat,
        Move.hinge,
        Move.singleLeg,
        Move.hPush,
        Move.vPush,
        Move.hPull,
        Move.vPull,
      }.contains(info.move);
      expect(info.compound, multiJoint, reason: name);
    });
  });

  test('every body part except core and biceps has a multi-joint lift', () {
    for (final part in bodyParts.where((p) => p != 'Core' && p != 'Biceps')) {
      expect(
        exerciseLibrary.any(
          (e) => e.part == part && exerciseInfo[e.name]!.compound,
        ),
        isTrue,
        reason: part,
      );
    }
  });

  test('quick workout: multi-joint first, then single-joint, then core', () {
    for (var seed = 0; seed < 50; seed++) {
      final w = pickWorkout(bodyParts.toSet(), rng: Random(seed));
      int rank(Exercise e) {
        final i = exerciseInfo[e.name]!;
        return i.move == Move.core ? 2 : (i.compound ? 0 : 1);
      }

      final ranks = w.map(rank).toList();
      expect(ranks, [...ranks]..sort(), reason: 'seed $seed');
      expect(w.every((e) => e.sets >= 2), isTrue);
    }
  });
}
