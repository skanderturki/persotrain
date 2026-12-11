# Weekly program: design

Status: draft for review, no code yet.

Main reference: ACSM Position Stand, *Resistance Training Prescription for Muscle
Function, Hypertrophy, and Physical Performance in Healthy Adults: An Overview of
Reviews*. Currier et al., Med Sci Sports Exerc 58(4):851–872, 2026,
doi:10.1249/MSS.0000000000003897. It is called **[ACSM26]** below.

Every rule says where it comes from:

- **[ACSM26]**: a finding of the paper.
- **[ACSM09]**: the 2009 ACSM position stand.
- **[WHO20]**: the WHO 2020 physical activity guidelines.
- **[conv]**: common coaching practice. These are not tested by the paper and can be changed freely.

---

## 1. Profile (the user's answers)

| Field | Values | Required |
|---|---|---|
| `goal` | `health` · `muscle` · `strength` · `function` (internal names; the user sees the labels in 1.0) | yes |
| `days` | 2 · 3 · 4 · 5 | yes |
| `minutes` | 30 · 45 · 60 | yes |
| `experience` | `new` (under 3 months) · `some` (3–12 months) · `experienced` (over 1 year) | yes |
| `equipment` | `gym` · `dumbbells` (home, with dumbbells and a bench) · `bodyweight` (bodyweight and bands), plus a `pullUpBar` checkbox for the two home options | yes |
| `ageBand` | 18–39 · 40–59 · 60–69 · 70+ | yes |
| `avoid` | any of `knees` · `back` · `shoulders` · `wrists` | optional |
| `screening` | answers to the health check (section 1.1) | optional, but shown |

An age band is enough for the rules below, and it stores less personal data than a
birth date. The app is not for under-18s: [ACSM26] covers adults (18 and over) only.

The profile is stored locally under `program_profile` behind the existing unlock code.
**Erase all data** removes it too.

### 1.0 Goal labels shown to the user

The internal names never appear in the app. The goal question shows a title and a
one-line example on each choice:

| Internal | Title | Subtitle |
|---|---|---|
| `health` | **Stay fit and healthy** | A balanced workout for the whole body |
| `muscle` | **Build muscle** | Bigger, more defined muscles |
| `strength` | **Get stronger** | Lift heavier weights |
| `function` | **Move better every day** | Climb stairs, get up from a chair, keep your balance, carry shopping |

Users aged 60 and over also get the "move better" exercises (power and balance) whatever
goal they pick. The program screen says so in one line: *"Balance and quick-step
exercises added for your age group."*

### 1.1 Health check

These questions are adapted from the ACSM pre-participation screening:

1. Has a doctor ever said you have a heart condition or high blood pressure?
2. Do you get chest pain, or feel faint or dizzy, during physical activity?
3. Do you have a bone, joint or back problem that exercise could make worse?
4. Are you pregnant, or have you given birth in the last 6 months?
5. Are you taking medicine for your heart, blood pressure or blood sugar?

If any answer is yes, show a non-blocking card: *"Check with your doctor before starting
this program."* The user can still continue.

A fixed disclaimer appears on the program screen: *general guidance for healthy adults,
not medical advice.*

---

## 2. Exercise data (tags on every exercise)

```dart
enum Move { squat, hinge, singleLeg, hPush, vPush, hPull, vPull,
               isolation, core, balance, power }
enum Equip  { barbell, dumbbell, machine, cable, bodyweight, band, bar }
enum Area   { knees, back, shoulders, wrists }
enum Muscle { chest, back, shoulders, biceps, triceps,
              quads, hamstrings, glutes, calves, core }

class ExerciseInfo {
  Move move;
  bool compound;                 // multi-joint
  Set<Equip> equip;              // any one of these is enough
  Set<Area> stress;              // left out if the user avoids one of these
  int level;                     // 0 new, 1 some, 2 experienced (minimum)
  Map<Muscle, double> muscles;   // set counting: 1 = prime mover, 0.5 = helper
}
```

**Set counting.** The weekly set count for each muscle uses fractional counting, as in
Pelland et al. 2024. A set counts 1 for each prime-mover muscle and 0.5 for each helper.
For example, one set of bench press counts as chest 1, triceps 0.5 and shoulders 0.5.

The current part **Legs** is split into **quads**, **hamstrings** and **calves** for
counting. The body-part picker in the quick workout keeps its 8 parts.

### 2.1 Tags for the existing 55 exercises

Muscle shorthand: Ch chest, Bk back, Sh shoulders, Bi biceps, Tri triceps, Q quads,
H hamstrings, G glutes, Ca calves, Co core.

Equipment shorthand: BB barbell, DB dumbbell, M machine, C cable, BW bodyweight.

| Exercise | Pattern | Cmp | Equip | Stress | Lvl | Muscles |
|---|---|---|---|---|---|---|
| Bench Press | hPush | ✔ | BB | shoulders, wrists | 1 | Ch 1, Tri .5, Sh .5 |
| Incline Dumbbell Press | hPush | ✔ | DB | shoulders | 0 | Ch 1, Sh .5, Tri .5 |
| Dumbbell Fly | isolation | | DB | shoulders | 0 | Ch 1 |
| Cable Crossover | isolation | | C | | 0 | Ch 1 |
| Push-Ups | hPush | ✔ | BW | wrists | 0 | Ch 1, Tri .5, Sh .5 |
| Chest Dips | hPush | ✔ | bar | shoulders | 2 | Ch 1, Tri .5, Sh .5 |
| Machine Chest Press | hPush | ✔ | M | | 0 | Ch 1, Tri .5, Sh .5 |
| Pull-Ups | vPull | ✔ | bar | shoulders | 1 | Bk 1, Bi .5 |
| Lat Pulldown | vPull | ✔ | C | | 0 | Bk 1, Bi .5 |
| Barbell Row | hPull | ✔ | BB | back | 1 | Bk 1, Bi .5 |
| Seated Cable Row | hPull | ✔ | C | | 0 | Bk 1, Bi .5 |
| One-Arm Dumbbell Row | hPull | ✔ | DB | | 0 | Bk 1, Bi .5 |
| Deadlift | hinge | ✔ | BB | back | 2 | G 1, H 1, Bk .5 |
| Face Pulls | isolation | | C | | 0 | Sh 1, Bk .5 |
| Overhead Press | vPush | ✔ | BB | shoulders, back | 1 | Sh 1, Tri .5 |
| Dumbbell Shoulder Press | vPush | ✔ | DB | shoulders | 0 | Sh 1, Tri .5 |
| Lateral Raise | isolation | | DB | | 0 | Sh 1 |
| Front Raise | isolation | | DB | | 0 | Sh 1 |
| Rear Delt Fly | isolation | | DB | | 0 | Sh 1, Bk .5 |
| Arnold Press | vPush | ✔ | DB | shoulders | 1 | Sh 1, Tri .5 |
| Upright Row | isolation | | BB | shoulders, wrists | 1 | Sh 1 |
| Barbell Curl | isolation | | BB | wrists | 0 | Bi 1 |
| Dumbbell Curl | isolation | | DB | | 0 | Bi 1 |
| Hammer Curl | isolation | | DB | | 0 | Bi 1 |
| Preacher Curl | isolation | | M | | 0 | Bi 1 |
| Cable Curl | isolation | | C | | 0 | Bi 1 |
| Concentration Curl | isolation | | DB | | 0 | Bi 1 |
| Tricep Pushdown | isolation | | C | | 0 | Tri 1 |
| Skull Crushers | isolation | | BB | wrists | 1 | Tri 1 |
| Overhead Tricep Extension | isolation | | DB | shoulders | 0 | Tri 1 |
| Close-Grip Bench Press | hPush | ✔ | BB | wrists | 1 | Tri 1, Ch .5 |
| Bench Dips | isolation | | BW | shoulders, wrists | 0 | Tri 1 |
| Tricep Kickback | isolation | | DB | | 0 | Tri 1 |
| Back Squat | squat | ✔ | BB | knees, back | 1 | Q 1, G 1 |
| Leg Press | squat | ✔ | M | knees | 0 | Q 1, G .5 |
| Walking Lunges | singleLeg | ✔ | DB/BW | knees | 0 | Q 1, G 1 |
| Leg Extension | isolation | | M | knees | 0 | Q 1 |
| Leg Curl | isolation | | M | | 0 | H 1 |
| Romanian Deadlift | hinge | ✔ | BB/DB | back | 0 | H 1, G .5 |
| Standing Calf Raise | isolation | | M/BW | | 0 | Ca 1 |
| Goblet Squat | squat | ✔ | DB | knees | 0 | Q 1, G .5 |
| Hip Thrust | hinge | ✔ | BB | | 0 | G 1, H .5 |
| Glute Bridge | hinge | ✔ | BW | | 0 | G 1, H .5 |
| Bulgarian Split Squat | singleLeg | ✔ | DB | knees | 1 | Q 1, G 1 |
| Cable Kickback | isolation | | C | | 0 | G 1 |
| Step-Ups | singleLeg | ✔ | DB/BW | knees | 0 | Q 1, G 1 |
| Sumo Deadlift | hinge | ✔ | BB | back | 2 | G 1, Q .5, H .5 |
| Plank | core | | BW | | 0 | Co 1 |
| Crunches | core | | BW | | 0 | Co 1 |
| Hanging Leg Raise | core | | bar | shoulders | 1 | Co 1 |
| Russian Twist | core | | BW | back | 0 | Co 1 |
| Cable Crunch | core | | C | | 0 | Co 1 |
| Ab Wheel Rollout | core | | BW | back | 1 | Co 1 |
| Side Plank | core | | BW | | 0 | Co 1 |

"A/B" in the Equip column means either piece of equipment works, so the exercise counts
as available with either one.

### 2.2 Home, balance and power exercises (added)

These exercises support the **bodyweight**, **dumbbells** and **move better every day**
options. Each has a 3D figure in `diagrams.dart`.

| Exercise | Pattern | Equip | Lvl | Muscles | Why |
|---|---|---|---|---|---|
| Bodyweight Squat | squat | BW | 0 | Q 1, G .5 | squat with no equipment |
| Split Squat | singleLeg | BW/DB | 0 | Q 1, G 1 | easier than Bulgarian |
| Single-Leg Romanian Deadlift | hinge | BW/DB | 1 | H 1, G 1 | hinge with no barbell |
| Inverted Row (table or bar) | hPull | BW | 0 | Bk 1, Bi .5 | horizontal pull at home |
| Band Row | hPull | band | 0 | Bk 1, Bi .5 | horizontal pull at home |
| Band Pulldown | vPull | band | 0 | Bk 1, Bi .5 | vertical pull without a bar |
| Pike Push-Up | vPush | BW | 2 | Sh 1, Tri .5 | overhead push with no equipment (head-down, so experienced only) |
| Incline Push-Up | hPush | BW | 0 | Ch 1, Tri .5, Sh .5 | easier push-up for beginners and older users |
| Band Pull-Apart | isolation | band | 0 | Sh 1, Bk .5 | rear shoulder and upper back |
| Diamond Push-Up | hPush | BW | 1 | Tri 1, Ch .5 | triceps |
| Band Curl | isolation | band | 0 | Bi 1 | biceps with no weights |
| Fast Sit-to-Stand | power | BW | 0 | Q 1, G .5 | power for older users |
| Fast Step-Up | power | BW | 0 | Q 1, G .5 | power for older users |
| Single-Leg Stand | balance | BW | 0 | Co 1 | balance |
| Heel-to-Toe Walk | balance | BW | 0 | Co 1 | balance |

That makes 15 new exercises and 70 in total. The power and balance exercises are used
only by the program (sections 3.3 and 3.5); the quick workout leaves them out.

---

## 3. Generation

`generateProgram(profile, {seed})` is a pure function. The same profile and seed always
give the same plan, which makes it testable. The steps run in order.

### 3.1 Choose the split

The split depends on the number of days.

| days | Split | Weekly frequency per muscle |
|---|---|---|
| 2 | Full body A · B | 2× |
| 3 | Full body A · B · C | 3× |
| 4 | Upper · Lower · Upper · Lower | 2× |
| 5 | Upper · Lower · Push · Pull · Legs | 2× |

- Every muscle group is trained at least twice a week. [ACSM26: at least 2 sessions a week, with every major muscle group; frequency helps strength]
- If the goal is `function` or the age band is 70+, the split is always full body, capped at 3 days. Extra days become optional "walk and balance" days. [conv; WHO20 recommends 3 or more days of varied balance and strength activity for older adults]

### 3.2 Day templates (slots)

Each day is an ordered list of **slots**. A slot is a movement pattern plus a role:

- `main`: a heavy multi-joint lift, placed first;
- `second`: another multi-joint lift;
- `accessory`: usually an isolation exercise;
- `core`.

Multi-joint lifts come first. [ACSM26: lifts done at the start of a session gain more strength; NSCA puts multi-joint lifts before single-joint ones]

```
Full body A : squat(main) · hPush(main) · hPull(second) · hinge(second) · vPush(acc) · isolation-biceps · core
Full body B : hinge(main) · vPull(main) · hPush(second) · singleLeg(second) · isolation-shoulders · isolation-triceps · core
Full body C : singleLeg(main) · hPush(main) · vPull(second) · hinge(second) · isolation-shoulders · isolation-biceps · calves
              (strength goal: squat(main) instead of singleLeg, so the main lifts repeat)
Upper       : hPush(main) · hPull(main) · vPush(second) · vPull(second) · isolation-shoulders · isolation-biceps · isolation-triceps
Lower       : squat(main) · hinge(main) · singleLeg(second) · isolation-hamstrings · calves · core
Push        : vPush(main) · hPush(second) · isolation-chest · isolation-shoulders · isolation-triceps
Pull        : vPull(main) · hPull(second) · isolation-shoulders(rear) · isolation-biceps · core
Legs        : hinge(main) · squat(second) · singleLeg(acc) · isolation-quads · calves
```

Every full-body day has an upper push, an upper pull, a knee move and a hip move, so
each muscle is trained on at least 2 days even when short sessions drop the accessories.

Over a week, this covers the four movement groups the authors suggest: upper push, upper
pull, lower push (squat and single-leg) and lower pull (hinge). The upper body is also split
into horizontal and vertical, giving six groups in total. [ACSM26, discussion]

### 3.3 Fit the session length

A rough time cost per exercise:

`5 min warm-up + Σ sets × (work + rest) + 30 s changeover`

For 60+, the quick-step power exercise straight after the warm-up adds to it.

Work is 40 s a set, 20 s for power sets, and the hold time for timed exercises
(twice for "per side").

Until the day fits in `minutes`:

1. drop core and accessory slots, from the end of the day;
2. cut main and second lifts to 2 sets (the paper's minimum), one at a time;
3. shorten their rests to 60 s (rest length made no difference to strength in the paper);
4. drop second slots, from the end.

Main slots are never dropped.

Roughly, 30 minutes fits about 4 exercises, 45 minutes about 5–6, and 60 minutes about 7.

For `function` and for ages 60 and over, add **1 power slot** after the warm-up and
**1 balance slot** at the end. [ACSM26: power training improves gait, walking and physical function]

### 3.4 Fill the slots

These are the candidates for each slot:

1. **Pattern.** The exercise's pattern matches the slot. For an isolation slot, its
   prime-mover muscle matches the slot's muscle. A multi-joint slot also needs its
   target muscle as prime mover: chest for a horizontal push, shoulders for an overhead
   push, back for pulls, quads for squats, quads or glutes for single-leg, glutes or
   hamstrings for hinges. So a close-grip bench press, which is mainly triceps, cannot
   stand in for a chest press.
   If no exercise fits, try the related pattern: vertical ↔ horizontal pull,
   vertical ↔ horizontal push, squat ↔ single-leg.
2. **Equipment.** The user has one of the pieces of equipment the exercise can be done with.
3. **Level.** The exercise's level is at most the user's experience. For ages 70 and over,
   the level is capped at 1. [conv]
4. **Stress.** The exercise puts no stress on an area the user avoids. If nothing is
   left, the slot stays empty and the program shows a note. An avoided joint is never
   loaded.
5. **Main slots.** `main` slots prefer lifts that can be loaded heavy with the user's
   equipment (barbell, dumbbell, machine or cable). For the `strength` goal they prefer
   barbell lifts.
6. **Variety.** Never the same exercise twice in a day. The same exercise is not used twice in a week if another fits, except main lifts for
   the `strength` goal. Those repeat 2× a week because skill and strength are specific
   to the lift. [ACSM26 specificity principle; conv]

From the candidates left, one is picked at random using the seed.

The ↻ replace button on each program exercise re-runs this same filtering. It never picks an
exercise already in that day, and it prefers one not used elsewhere in the week. The new
exercise keeps the slot's sets and rest. Swaps are stored with the program as
"day:position → exercise" and re-applied each time the plan is rebuilt. A swap that no longer
fits is ignored. Editing the answers or asking for a new variation clears the swaps.

### 3.5 Dose per goal

| Goal | Main slots | Other slots | Effort | Rest |
|---|---|---|---|---|
| `strength` | 3 sets × 4–6 reps (heavy, about 80–85% of one-rep max) | 3 × 8–12 (second), 2 × 8–12 (accessory) | 2 reps in reserve (stop 2 short of failure) | 2 min main, 75 s others |
| `muscle` | 3 × 6–10 | 3 × 10–15 | 2 reps in reserve | 90 s main, 60 s others |
| `health` | 2 × 8–12 | 2 × 10–15 | 2 reps in reserve | 75 s main, 60 s others |
| `function` | 2 × 8–12 | 2 × 10–15 | 3 reps in reserve | 75 s main, 60 s others |
| Power slot | 3 × 5, moving as fast as possible with control, light or moderate load | | stop well before slowing down | 45 s |
| Balance slot | 2–3 × 30 s per side | | | 30 s |

Where these come from:

- **Strength:** heavy loads (about 80% of one-rep max or more), 2–3 sets, and full range of motion. [ACSM26]
- **Muscle size:** any load works as long as the effort is hard, so rep ranges are free. [ACSM26]
- **Failure:** no benefit, so every rep target keeps some reps in reserve. Sets taken close to failure are enough. [ACSM26]
- **Rest:** rest made no difference to strength, so the rest times above are comfort defaults. [ACSM26, conv]
- **Power:** 30–70% of one-rep max, moved fast, with reps × sets ≤ 24. [ACSM26]

**Experience** sets the starting volume:

- `new`: 2 sets on every slot for weeks 1–2, then the table above.
- `some` and `experienced`: the table above from the start.

**Age modifiers:**

- 60 and over: at least 3 reps in reserve on every set. [ACSM26 says lifting to failure may be inadvisable for older adults]
- 60 and over: power and balance slots are added (section 3.3).

### 3.6 Check the weekly volume

The app adds up the fractional sets for each muscle across the week (section 2). Power
and balance work is not counted: it is not the hard sets the targets refer to.

| Goal | Target sets per muscle per week |
|---|---|
| `muscle` | new 10 · some 12 · experienced 14 (starting targets) · never above 20 |
| `strength` | no sets added: 2–3 sets per exercise, more adds little |
| `health` / `function` | every major muscle trained at least once (≥ 2 sets) on at least 2 days a week |

The `muscle` targets come from [ACSM26]: 10 or more sets per week, levelling off at about
18–20 weekly sets. The `strength` and `health` targets follow the paper's 2–3 sets per
exercise and 2 or more sessions per week.

If a muscle is **below** its target:

1. add 1 set to an existing slot that trains it (at most 4 sets per exercise);
2. otherwise, if the time budget allows, add an isolation slot for it.

If a muscle is **above** 20 sets, remove sets from its isolation slots.

The program screen shows the result as a small bar per muscle, so the user can see that
the plan meets its target.

---

## 4. Progression

**Double progression** for every exercise [conv; ACSM26 says progression is needed for
long-term gains]:

- The target is a rep range, for example 8–12.
- When every set reaches the top of the range with at least the target reps in reserve,
  next time use the smallest weight increase available: about 2.5 kg for upper-body lifts
  and 5 kg for lower-body lifts, or the next dumbbell.
- After a weight increase, go back to the bottom of the range.

**Volume** (`muscle` goal only):

- After every 4 completed weeks, offer +1 set per week on the user's lagging muscles, up to the cap in section 3.6.
- The user accepts or declines. Nothing changes automatically.

**No forced periodization.** [ACSM26: periodization gave no benefit for muscle size and an
unclear one for strength]

If an exercise's weight has not gone up for 3 sessions in a row, and the top of the range
was not reached in any of them, its tip suggests an easier week: half the sets at the same
weight. [conv]

**Set log** (built in `lib/training_log.dart`):

- In a program session, each set records its weight (kg; 0 = bodyweight) and reps. Timed
  holds record only that the set was done.
- It is saved after every set, so stopping a session early keeps what was done.
- The tip compares against the last session: "add weight" (prefilled with the new weight),
  "one more rep" or "keep this weight".
- Weights entered in lb keep lb steps: +5 lb for the upper body, +10 lb for the lower body.
- Fewer sets than planned never counts as reaching the top of the range.

---

## 5. Week tracking

- Program days are not tied to weekday names. "Next session" simply moves through
  A → B → C. This means a missed day never breaks the plan.
- Suggest at least 1 rest day before training the same muscles again, about 48 hours.
  This is a hint only, and never blocks a session. [conv; ACSM09]
- The week view shows each session (done ✓ / to do) and the sets per muscle done so far.
- The weekly targets reset every Monday.

---

## 6. Screens

The **Gym** tab gets a segmented switch: **Quick workout** (today's random picker) or
**My program**.

1. **Setup wizard.** It shows once, with one question per page and a progress dot:
   - Goal
   - Days per week
   - Session length
   - Experience
   - Equipment
   - Age band
   - Areas to avoid (optional)
   - Health check

   The wizard ends with a summary of the generated program.
2. **Program screen.**
   - It shows the next session card (Start ▶), the week strip, the days list (tap a day to
     see its exercises) and the weekly sets bars per muscle.
   - The ⋮ menu has *Edit answers* (which regenerates the plan after a confirmation),
     *New variation* (a new seed, same rules) and *Why these choices?*. The last one lists
     the rules applied, with their sources.
3. **Session player.**
   - It reuses `WorkoutPlayer`, keeping the diagram, rest timers and replace button.
   - New on each set: a weight and reps entry (prefilled from last time), the target reps
     in reserve, and a "↑ add weight" tip from the progression rule.

The quick workout also gets two fixes from this design:

- multi-joint lifts are sorted before isolation exercises;
- no exercise gets fewer than 2 sets.

[ACSM26]

---

## 7. Data and code

| Type or file | Role |
|---|---|
| `lib/exercise_info.dart` | Enums and the `ExerciseInfo` tags for each exercise (section 2.1) |
| `lib/program.dart` | `UserProfile`, `Program`, `ProgramDay`, `Slot`, `Prescription`, `generateProgram()`, `weeklySets()`, `nextLoad()`. No Flutter imports |
| `lib/program_page.dart` | Wizard, program screen and week view |
| `lib/storage.dart` | New keys: `program_profile`, `program` (including the seed and edits), `session_log` |
| `test/program_test.dart` | Rule tests (below) |

All new data is stored as JSON in SharedPreferences, like the existing weight data.

The rule tests check, for every combination of goal, days, experience, equipment and age
band:

- the program generates without errors;
- every day fits its time budget;
- every major muscle is trained on at least 2 days, or meets the weekly target for `muscle`;
- no muscle goes above 20 sets per week;
- no exercise needs missing equipment or stresses an avoided area;
- main lifts come before isolation exercises;
- ages 60 and over always get power and balance slots, and keep at least 3 reps in reserve;
- the same seed always gives the same program.

---

## 8. Suggested build order

1. Add the exercise tags (section 2.1) and fix the quick-workout ordering. This is small
   and useful on its own.
2. Write `generateProgram` and its tests, with no UI yet.
3. Build the wizard and the program screen, reading the plan only.
4. Add the set log in the player, then the progression tips.
5. Add the 15 home, balance and power exercises and their diagrams. (Done.)

## 9. Decisions

- **Open-ended.** A program runs until the user edits their answers or asks for a new
  variation. Progression (section 4) continues indefinitely, and there is no end date.
- **Weights in kg, tap for lb.** Every weight is stored and shown in kg. Tapping a weight
  number shows the same weight in lb (`60 kg` → `132.3 lb`). Tapping again switches back.
  The lb view is temporary and is not saved.
  - Weight entry fields have a small `kg | lb` toggle. A value typed in lb is converted and
    stored in kg (1 lb = 0.45359237 kg), so gyms with lb plates work.
  - Weight steps follow the unit in use: 2.5 or 5 kg, or 5 or 10 lb. A weight typed in lb
    shows the lb step.
  - lb is shown with 1 decimal place, kg with up to 1 decimal place.

- **Daily-movement goal.** It stays as a fourth goal, shown to the user as "Move better
  every day" (section 1.0). It is also added automatically for ages 60 and over.
