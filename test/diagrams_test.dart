import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:persotrain/boxing.dart';
import 'package:persotrain/diagrams.dart';
import 'package:persotrain/exercises.dart';

/// Render contact sheets of every diagram with:
///   flutter test test/diagrams_test.dart --dart-define=DIAGRAM_SHEET=true
/// Output: one PNG per body part in build/diagrams/
/// (columns: start, middle, end at the default view, then the middle of
/// the movement seen from the side, the front, behind-left and above).
const _sheet = bool.fromEnvironment('DIAGRAM_SHEET');

/// Comma-separated exercise names: render only these, to Only.png.
const _only = String.fromEnvironment('DIAGRAM_ONLY');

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

  test('every boxing drill lays out, with and without a bag', () {
    for (final d in boxingDrills) {
      for (final bag in [true, false]) {
        final dg = d.diagram(bag: bag);
        expect(dg.bounds.isFinite, isTrue, reason: d.name);
        expect(dg.loop, isTrue);
      }
    }
  });

  test('render boxing sheet', () async {
    if (!_sheet) return;
    const cell = 200.0;
    const ink = DiagramInk(
      Color(0xFF1C1C1E),
      Color(0xFF8A8A8A),
      Color(0xFF6E9400),
      Colors.white,
    );
    // Each frame of the drill at the default view, then the second frame
    // seen from the front and from above.
    const cols = 7;
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec);
    final size = Size(cell * cols, cell * boxingDrills.length);
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    for (var r = 0; r < boxingDrills.length; r++) {
      final d = boxingDrills[r];
      final dg = d.diagram(bag: r.isEven);
      final n = dg.frames.length;
      final shots = <(double, double?, double?)>[
        for (var i = 0; i < n; i++) (i / n, null, null),
        (1 / n, 90, 8),
        (1 / n, 20, 70),
      ];
      for (var c = 0; c < shots.length && c < cols; c++) {
        final (t, yaw, pitch) = shots[c];
        canvas.save();
        canvas.translate(c * cell, r * cell);
        DiagramPainter(
          dg,
          AlwaysStoppedAnimation(t),
          ink,
          yaw: yaw,
          pitch: pitch,
        ).paint(canvas, const Size(cell, cell));
        canvas.restore();
      }
      final tp = TextPainter(
        text: TextSpan(
          text: d.calls,
          style: const TextStyle(color: Colors.black, fontSize: 14),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(4, r * cell + 4));
    }
    final img = await rec.endRecording().toImage(
      size.width.toInt(),
      size.height.toInt(),
    );
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory('build/diagrams').createSync(recursive: true);
    File('build/diagrams/Boxing.png')
        .writeAsBytesSync(png!.buffer.asUint8List());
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
    final sheets = _only.isNotEmpty
        ? {'Only': _only.split(',')}
        : {
            for (final part in bodyParts)
              part: [
                for (final e in exerciseLibrary)
                  if (e.part == part) e.name,
              ],
          };
    for (final MapEntry(key: part, value: list) in sheets.entries) {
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
            exerciseDiagrams[list[r]]!,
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
