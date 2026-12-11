# Google Play listing: PersoTrain

Arabic version: listing-ar.md.

Text to paste into Play Console, and answers for the App content forms.

## Store listing (Grow → Store presence → Main store listing)

**App name** (max 30 characters)

    PersoTrain: Weight & Workouts

**Short description** (max 80 characters)

    Private weight log, science-based gym programs and a boxing round timer.

**Full description** (max 4000 characters)

    PersoTrain keeps your training simple and your data private: everything stays on your
    phone, behind your own unlock code. No account, no ads, no tracking, and your data is
    never sent anywhere.

    WEIGHT
    • Log your weight in one tap on a clear grid of days
    • See your trend on a chart

    GYM
    • Quick workout: pick body parts and get 10 exercises, big lifts first
    • My program: answer 8 short questions and get a weekly program built on the 2026
      position stand of the American College of Sports Medicine
    • Goals: stay fit and healthy, build muscle, get stronger, or move better every day
    • For the gym, home with dumbbells, or bodyweight and bands
    • 70 exercises shown as 3D figures you can turn to see from any angle
    • Log weight and reps (kg, tap for lb) and get "add weight next time" tips
    • Rest timers between sets and exercises
    • Replace any exercise with one that fits the same slot

    BOXING
    • Heavy-bag or shadowboxing rounds with a boxing bell and 10-second clapper
    • Combos explained: what 1-2-3 means, with animated figures
    • Choose rounds, round length and rest

    SAFETY
    • Health check before starting, heart-rate guide with age-based zones
    • Clear advice to check with a doctor before you start

    Available in English and Arabic. Free, with optional tips to support development
    (tips unlock nothing).

    PersoTrain gives general guidance for healthy adults. It is not medical advice.

**App category:** Health & Fitness
**Contact email:** skanderturki@gmail.com (shown on the listing)
**Privacy policy URL:** https://github.com/skanderturki/persotrain/blob/main/docs/privacy-policy.md

**Graphics** (in this folder)

- App icon: `icon-512.png` (512 × 512)
- Feature graphic: `feature-graphic-1024x500.png`
- Phone screenshots: `screenshots/`, 7 images, 1080 × 2160 (Play allows at most 2:1).
  Upload them in this order:
  1. `1-quick-workout.png`
  2. `3-weekly-program.png`
  3. `4-week-plan.png`
  4. `5-log-weights.png`
  5. `2-exercise-player.png`
  6. `6-boxing-rounds.png`
  7. `7-punch-numbers.png`

## Optional tips (Monetize → Products → In-app products)

Tips use Google Play billing (lib/tips.dart). Play Console only lets you create in-app
products after a build with billing has been uploaded to a test track, and you need a
payments profile (Monetize → Setup).

Create three **consumable** (one-time) products with exactly these IDs, then activate them:

| Product ID | Name | Suggested price |
|---|---|---|
| `tip_small` | Small tip / إكرامية صغيرة | €1.99 |
| `tip_medium` | Medium tip / إكرامية متوسطة | €4.99 |
| `tip_large` | Large tip / إكرامية كبيرة | €9.99 |

Description, for example: "A one-off tip to support PersoTrain. Unlocks nothing; every
feature stays free." To try a purchase without paying, add your Google account under
Settings → License testing.

## App content (Policy → App content)

| Form | Answer |
|---|---|
| Privacy policy | URL of docs/privacy-policy.md |
| Ads | No, the app does not contain ads |
| App access | All functionality is available without special access. No login: on first start the user creates their own 4-digit unlock code. |
| Content rating | Questionnaire: Reference, news or educational… no; choose "All other app types". No violence, sexual content, gambling, user interaction or sharing of location. |
| Target audience | 18 and over |
| News app | No |
| Data safety | Does your app collect or share any of the required user data types? **No.** All fitness data stays on the device. Optional tips are processed by Google Play billing; payment data is handled by Google, not the app. |
| Government app | No |
| Financial features | None |
| Health apps | Fitness / exercise tracking. Not a medical device; no clinical claims. |

## Release notes for the first version

    First release: weight log, gym quick workouts and weekly programs, boxing rounds.
