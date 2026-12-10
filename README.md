# PersoTrain

A minimalist Android app (Flutter) for tracking body weight, planning gym sessions and timing boxing workouts. All data stays on the device.

## Features

- **Weight** — a grid of the last 90 days. Tap a square to enter that day's weight in kg. The chart button shows your progress over time.
- **Gym** — pick the body parts to train today and get 10 exercises spread across them, each with sets × reps, rest times and an animated 3D figure you can turn. Swap any exercise with ↻. Press play to step through them one at a time with a rest timer.
- **Boxing** — heavy bag or shadowboxing. Set rounds, round length and rest; each round gets a drill (punch combination or defence) shown by a 3D figure. The timer rings a bell at the start and end of each round, a clapper at 10 s left, and beeps out the end of rest. The screen stays on while it runs.

## Run

```sh
flutter pub get
flutter run            # debug on a connected device
flutter build apk      # release APK in build/app/outputs/flutter-apk/
```

## Customize

- Exercises, sets and reps: `lib/exercises.dart`; their 3D poses: `lib/diagrams.dart`
- Boxing drills and timer rules: `lib/boxing.dart`
- Timer sounds: `python tool/make_sounds.py` (needs numpy) regenerates `assets/sounds/`
- Render all diagrams to PNG for review: `flutter test test/diagrams_test.dart --dart-define=DIAGRAM_SHEET=true` (output in `build/diagrams/`)
- App icon: edit colors/shapes in `tool/make_icon.py`, then run `python tool/make_icon.py` (needs Pillow) and rebuild.
