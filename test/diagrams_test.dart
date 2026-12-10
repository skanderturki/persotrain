import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:persotrain/diagrams.dart';
import 'package:persotrain/exercises.dart';

/// Render contact sheets of every diagram with:
///   flutter test test/diagrams_test.dart --dart-define=DIAGRAM_SHEET=true
/// Output: one PNG per body part in build/diagrams/
/// (columns: start, middle, end at the default view, then the middle of
/// the movement seen from the side, the front, behind-left and above).
const _sheet = bool.fromEnvironment('DIAGRAM_SHEET');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every exercise has a diagram that lays out', () {
    for (final e in exerciseLibrary) {
      final dg = exerciseDiagrams[e.name];
      expect(dg, isNotNull, reason: e.name);
      expect(dg!.bounds.isFinite, isTrue, reason: e.name);
      expect(dg.bounds.r, greaterThan(5), reason: e.name);
    }
  });

  test('render contact sheets', () async {
    if (!_sheet) return;
    const cell = 200.0;
    const ink = DiagramInk(
      Color(0xFF1C1C1E),
      Color(0xFF8A8A8A),
      Color(0xFF6E9400),
      Colors.white,
    );
    // (t, yaw, pitch); null = diagram default.
    const cols = <(double, double?, double?)>[
      (0, null, null),
      (0.5, null, null),
      (1, null, null),
      (0.5, 0, 0),
      (0.5, 90, 5),
      (0.5, -135, 20),
      (0.5, 30, 75),
    ];
    Directory('build/diagrams').createSync(recursive: true);
    for (final part in bodyParts) {
      final list = exerciseLibrary.where((e) => e.part == part).toList();
      final rec = ui.PictureRecorder();
      final canvas = Canvas(rec);
      final size = Size(cell * cols.length, cell * list.length);
      canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
      for (var r = 0; r < list.length; r++) {
        for (var c = 0; c < cols.length; c++) {
          final (t, yaw, pitch) = cols[c];
          canvas.save();
          canvas.translate(c * cell, r * cell);
          canvas.drawRect(
            const Rect.fromLTWH(0, 0, cell, cell),
            Paint()
              ..style = PaintingStyle.stroke
              ..color = const Color(0xFFDDDDDD),
          );
          DiagramPainter(
            exerciseDiagrams[list[r].name]!,
            AlwaysStoppedAnimation(t),
            ink,
            yaw: yaw,
            pitch: pitch,
          ).paint(canvas, const Size(cell, cell));
          canvas.restore();
        }
      }
      final img = await rec.endRecording().toImage(
        size.width.toInt(),
        size.height.toInt(),
      );
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('build/diagrams/$part.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
    }
  });
}
