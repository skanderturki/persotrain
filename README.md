# PersoTrain

A minimalist Android app (Flutter) for tracking body weight and planning gym sessions. All data stays on the device.

## Features

- **Weight** — a grid of the last 90 days. Tap a square to enter that day's weight in kg. The chart button shows your progress over time.
- **Gym** — pick the body parts to train today and get 10 exercises spread across them, each with sets × reps. Press play to step through them one at a time with **Next**.

## Run

```sh
flutter pub get
flutter run            # debug on a connected device
flutter build apk      # release APK in build/app/outputs/flutter-apk/
```

## Customize

- Exercises, sets and reps: `lib/exercises.dart`
- App icon: edit colors/shapes in `tool/make_icon.py`, then run `python tool/make_icon.py` (needs Pillow) and rebuild.
