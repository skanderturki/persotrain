import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'l10n.dart';
import 'storage.dart';
import 'tips.dart';

/// Estimated maximum heart rate (Tanaka, Monahan & Seals 2001).
int estimatedMaxHeartRate(int age) => (208 - 0.7 * age).round();

/// Heart-rate zone bounds as a share of the estimated maximum
/// (American Heart Association target heart rates).
({int moderateLow, int moderateHigh, int vigorousHigh}) heartRateZones(
  int age,
) {
  final max = estimatedMaxHeartRate(age);
  return (
    moderateLow: (max * .50).round(),
    moderateHigh: (max * .70).round(),
    vigorousHigh: (max * .85).round(),
  );
}

class Reference {
  final String citation;
  final String? link;
  final String usedFor;
  const Reference(this.citation, this.usedFor, [this.link]);
}

const references = [
  Reference(
    'Currier BS, D\'Souza AC, Fiatarone Singh MA, et al. American College of '
        'Sports Medicine Position Stand. Resistance Training Prescription for '
        'Muscle Function, Hypertrophy, and Physical Performance in Healthy '
        'Adults: An Overview of Reviews. Med Sci Sports Exerc. '
        '2026;58(4):851–872.',
    'Main reference: frequency, sets, load, effort, exercise order and '
        'progression.',
    'https://doi.org/10.1249/MSS.0000000000003897',
  ),
  Reference(
    'American College of Sports Medicine. Position stand: Progression models '
        'in resistance training for healthy adults. Med Sci Sports Exerc. '
        '2009;41(3):687–708.',
    'Earlier ACSM guidance: rest periods and recovery between sessions.',
    'https://doi.org/10.1249/MSS.0b013e3181915670',
  ),
  Reference(
    'Schoenfeld BJ, Ogborn D, Krieger JW. Effects of resistance training '
        'frequency on measures of muscle hypertrophy: a systematic review and '
        'meta-analysis. Sports Med. 2016;46(11):1689–1697.',
    'Training each muscle at least twice a week.',
    'https://doi.org/10.1007/s40279-016-0543-8',
  ),
  Reference(
    'Pelland JC, Remmert JF, Robinson ZP, et al. The resistance training '
        'dose-response: meta-regressions exploring the effects of weekly volume '
        'and frequency on muscle hypertrophy and strength gain. SportRxiv '
        'preprint, 2024.',
    'Counting a helper muscle as half a set.',
    'https://sportrxiv.org/index.php/server/preprint/view/537',
  ),
  Reference(
    'Haff GG, Triplett NT, eds. Essentials of Strength Training and '
        'Conditioning. 4th ed. National Strength and Conditioning Association. '
        'Human Kinetics; 2016.',
    'Exercise order within a session (big lifts first).',
  ),
  Reference(
    'World Health Organization. WHO Guidelines on Physical Activity and '
        'Sedentary Behaviour. Geneva: WHO; 2020.',
    'Balance and strength work for adults aged 65 and over.',
    'https://www.who.int/publications/i/item/9789240015128',
  ),
  Reference(
    'Riebe D, Franklin BA, Thompson PD, et al. Updating ACSM\'s '
        'recommendations for exercise preparticipation health screening. '
        'Med Sci Sports Exerc. 2015;47(11):2473–2479.',
    'Health questions to ask before starting.',
    'https://doi.org/10.1249/MSS.0000000000000664',
  ),
  Reference(
    'Tanaka H, Monahan KD, Seals DR. Age-predicted maximal heart rate '
        'revisited. J Am Coll Cardiol. 2001;37(1):153–156.',
    'Estimated maximum heart rate: 208 − 0.7 × age.',
    'https://doi.org/10.1016/S0735-1097(00)01054-8',
  ),
  Reference(
    'American Heart Association. Target Heart Rates Chart.',
    'Heart-rate zones: moderate 50–70 %, vigorous 70–85 % of maximum.',
    'https://www.heart.org/en/healthy-living/fitness/fitness-basics/'
        'target-heart-rates',
  ),
];

/// The ⓘ button in each tab's app bar.
class AboutButton extends StatelessWidget {
  const AboutButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: context.tr('About'),
    icon: const Icon(Icons.info_outline),
    onPressed: () => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AboutPage()),
    ),
  );
}

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('About PersoTrain'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          const _Section(
            icon: Icons.translate,
            title: 'Language',
            children: [LanguagePicker()],
          ),
          const _Section(
            icon: Icons.science_outlined,
            title: 'How workouts are chosen',
            children: [
              _P(
                'PersoTrain follows the 2026 position stand of the American '
                'College of Sports Medicine (ACSM). It summarises 137 '
                'systematic reviews covering more than 30,000 people.',
              ),
              _H('Quick workout'),
              _Bullet(
                'Exercises are picked at random from the body parts you '
                'select, spread evenly between them.',
              ),
              _Bullet(
                'Big multi-joint lifts (squats, presses, rows) come first, '
                'then single-joint exercises, then core. Lifts done early in '
                'a session gain the most strength.',
              ),
              _Bullet(
                'Every exercise has at least 2 sets. Two sets work better '
                'than one, and each extra set adds a bit less.',
              ),
              _Bullet(
                'Rest is longer for heavy, low-rep sets (up to 2.5 min) and '
                'shorter for light ones. Rest length made no difference to '
                'strength in the research, so take more if you need it.',
              ),
              _H('Weekly program (Gym → My program)'),
              _P(
                'It is built from your goal, the days and time you have, your '
                'experience, equipment and age, and any joints to spare:',
              ),
              _Bullet('Every major muscle is trained at least twice a week.'),
              _Bullet(
                'Get stronger: heavy sets of 4–6 reps, 2–3 sets per '
                'exercise, main lifts first.',
              ),
              _Bullet(
                'Build muscle: at least 10 hard sets per muscle each week, '
                'never more than 20. Gains level off above that.',
              ),
              _Bullet(
                'Never to failure: stopping 2–3 reps short works just as '
                'well, and is safer.',
              ),
              _Bullet(
                'From age 60, or with the "move better every day" goal: '
                'balance and quick-step exercises, which improve walking '
                'and everyday movement.',
              ),
              _Bullet(
                'Progress: when you reach the top of the rep range on every '
                'set, add the smallest weight step next time.',
              ),
              _H('Boxing'),
              _P(
                'The bell and round and rest times follow the usual boxing '
                'gym format (3-minute rounds, 1-minute rest). This is '
                'tradition, not a scientific study.',
              ),
            ],
          ),
          const _Section(
            icon: Icons.menu_book_outlined,
            title: 'Scientific references',
            children: [_References()],
          ),
          _Section(
            icon: Icons.volunteer_activism_outlined,
            title: 'Support PersoTrain',
            children: [
              const _P(
                'PersoTrain is free, with no ads. If you find it useful, you '
                'can leave an optional tip.',
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const TipsPage()),
                  ),
                  icon: const Icon(Icons.favorite_outline),
                  label: Text(context.tr('Leave a tip')),
                ),
              ),
            ],
          ),
          const _Section(
            icon: Icons.shield_outlined,
            title: 'Your data',
            children: [DataNotice()],
          ),
          const _Section(
            icon: Icons.favorite_outline,
            title: 'Your health',
            children: [HealthNotice()],
          ),
          const _Section(
            icon: Icons.monitor_heart_outlined,
            title: 'Heart rate',
            children: [HeartRateGuide()],
          ),
          const SizedBox(height: 16),
          Center(
            child: TextButton(
              onPressed: () => showLicensePage(
                context: context,
                applicationName: 'PersoTrain',
              ),
              child: Text(context.tr('Open-source licences')),
            ),
          ),
        ],
      ),
    );
  }
}

/// How data is stored. Shown in About and on the first-start notice.
class DataNotice extends StatelessWidget {
  const DataNotice({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _Bullet(
        'Everything you enter is stored only on this phone: weights, workout '
        'choices, logged sets, boxing settings and program answers.',
      ),
      _Bullet(
        'The app never sends your data anywhere. Its only use of the internet '
        'is Google Play billing, and only when you choose to leave a tip. '
        'There is no account, no ads, no analytics and no tracking.',
      ),
      _Bullet(
        'Your unlock code protects the app. The code itself is never stored, '
        'only a scrambled fingerprint of it.',
      ),
      _Bullet(
        'Your data is left out of phone backups and transfers. It is deleted '
        'for good if you uninstall the app or use "Forgot code?". It will '
        'not move to a new phone.',
      ),
      _Bullet('Anyone who knows your code can see your data.'),
    ],
  );
}

/// See-a-doctor notice. Shown in About and on the first-start notice.
class HealthNotice extends StatelessWidget {
  const HealthNotice({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _P(
        'PersoTrain gives general guidance for healthy adults. It is not '
        'medical advice and does not replace a doctor or a coach.',
      ),
      _H('See a doctor before you start'),
      _P(
        'Ask a doctor to confirm that exercise is safe for you. This matters '
        'most if you:',
      ),
      _Bullet('have a heart condition or high blood pressure'),
      _Bullet('have had chest pain, dizziness or fainting'),
      _Bullet('have diabetes, or kidney or lung disease'),
      _Bullet('take medicine for your heart, blood pressure or blood sugar'),
      _Bullet('have a bone, joint or back problem'),
      _Bullet('are pregnant or have recently given birth'),
      _Bullet('have not exercised for a long time'),
      _H('Stop at once and get medical help if you feel'),
      _Bullet('pain, pressure or tightness in the chest, arm, neck or jaw'),
      _Bullet('unusual shortness of breath'),
      _Bullet('dizziness, light-headedness or fainting'),
      _Bullet('a racing, pounding or irregular heartbeat'),
      _Bullet('nausea or a cold sweat'),
      _Bullet('sharp pain in a joint or muscle'),
      _P('For bag work, always wear hand wraps and gloves.'),
    ],
  );
}

class HeartRateGuide extends StatefulWidget {
  const HeartRateGuide({super.key});

  @override
  State<HeartRateGuide> createState() => _HeartRateGuideState();
}

class _HeartRateGuideState extends State<HeartRateGuide> {
  int? _age;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final age = _age;
    final valid = age != null && age >= 18 && age <= 100;
    final z = valid ? heartRateZones(age) : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _P(
          'There is no single heart rate that is safe for everyone, and no '
          'official "never exceed" number. Your maximum can be estimated from '
          'your age, but your real maximum can differ by about 10 beats per '
          'minute or more.',
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: SizedBox(
            width: 160,
            child: TextField(
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(3),
              ],
              decoration: InputDecoration(
                labelText: context.tr('Your age'),
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _age = int.tryParse(v)),
            ),
          ),
        ),
        if (age != null && !valid)
          Text(
            context.tr('Enter an age between 18 and 100.'),
            style: t.bodyMedium?.copyWith(color: scheme.error),
          ),
        if (z != null) ...[
          _ZoneRow(
            context.tr('Estimated maximum'),
            context.tr('{n} bpm', {'n': estimatedMaxHeartRate(age!)}),
          ),
          _ZoneRow(
            context.tr('Moderate (50–70 %)'),
            context.tr('{n} bpm', {'n': '${z.moderateLow}–${z.moderateHigh}'}),
          ),
          _ZoneRow(
            context.tr('Vigorous (70–85 %)'),
            context.tr('{n} bpm', {'n': '${z.moderateHigh}–${z.vigorousHigh}'}),
          ),
          const SizedBox(height: 4),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.errorContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              context.tr(
                'Stay at or below {n} bpm (85 %) unless your doctor tells you '
                'otherwise. Never try to reach your maximum.',
                {'n': z.vigorousHigh},
              ),
              style: t.bodyMedium?.copyWith(color: scheme.onErrorContainer),
            ),
          ),
          const SizedBox(height: 8),
        ],
        const _Bullet(
          'Formula: maximum ≈ 208 − 0.7 × age (Tanaka et al., 2001). Zones: '
          'American Heart Association.',
        ),
        const _Bullet(
          'Heart and blood-pressure medicines such as beta-blockers change '
          'your heart rate, so these numbers do not apply. Ask your doctor '
          'for your personal limit.',
        ),
        const _Bullet(
          'In strength training, effort matters more than heart rate: stop '
          '2–3 reps before you could not do another.',
        ),
      ],
    );
  }
}

class _ZoneRow extends StatelessWidget {
  final String label;
  final String value;
  const _ZoneRow(this.label, this.value);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    ),
  );
}

class _References extends StatelessWidget {
  const _References();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, r) in references.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 24,
                  child: Text('${i + 1}.', style: t.bodyMedium),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Citations stay in English, as published.
                      SelectableText(
                        r.citation,
                        style: t.bodyMedium,
                        textDirection: TextDirection.ltr,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        context.tr(r.usedFor),
                        style: t.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                      if (r.link != null)
                        InkWell(
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: r.link!));
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                SnackBar(
                                  content: Text(context.tr('Link copied')),
                                ),
                              );
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Text(
                              r.link!,
                              textDirection: TextDirection.ltr,
                              style: t.bodySmall?.copyWith(
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        Text(
          context.tr('Tap a link to copy it.'),
          style: t.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// One-time notice after the first unlock: data use and seeing a doctor.
class AcknowledgePage extends StatefulWidget {
  final VoidCallback onAccept;
  const AcknowledgePage({super.key, required this.onAccept});

  @override
  State<AcknowledgePage> createState() => _AcknowledgePageState();
}

class _AcknowledgePageState extends State<AcknowledgePage> {
  bool _data = false;
  bool _health = false;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('Before you start')),
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          Text(context.tr('Your data'), style: t.titleMedium),
          const SizedBox(height: 6),
          const DataNotice(),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _data,
            onChanged: (v) => setState(() => _data = v ?? false),
            title: Text(context.tr('I understand how my data is kept.')),
          ),
          const Divider(height: 32),
          Text(context.tr('Your health'), style: t.titleMedium),
          const SizedBox(height: 6),
          const HealthNotice(),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _health,
            onChanged: (v) => setState(() => _health = v ?? false),
            title: Text(
              context.tr(
                'I will check with a doctor that exercise is safe for me, and '
                'I train at my own risk.',
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _data && _health ? widget.onAccept : null,
            child: Text(context.tr('Continue')),
          ),
          const SizedBox(height: 8),
          Text(
            context.tr('You can read this again any time under ⓘ About.'),
            textAlign: TextAlign.center,
            style: t.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// Automatic (phone language) / English / العربية. Saved on the phone.
class LanguagePicker extends StatelessWidget {
  const LanguagePicker({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: appLanguage,
    builder: (context, language, _) => SegmentedButton<AppLanguage>(
      showSelectedIcon: false,
      segments: [
        ButtonSegment(
          value: AppLanguage.system,
          label: _OneLine(context.tr('Automatic')),
        ),
        // Each language is named in itself.
        const ButtonSegment(value: AppLanguage.en, label: _OneLine('English')),
        const ButtonSegment(value: AppLanguage.ar, label: _OneLine('العربية')),
      ],
      selected: {language},
      onSelectionChanged: (s) {
        appLanguage.value = s.first;
        Storage.saveLanguage(s.first);
      },
    ),
  );
}

/// One line that shrinks with very large system fonts instead of wrapping.
class _OneLine extends StatelessWidget {
  final String text;
  const _OneLine(this.text);

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(text, maxLines: 1, softWrap: false),
  );
}

// ------------------------------------------------------------ text helpers

class _Section extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<Widget> children;
  const _Section({
    required this.icon,
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 22),
              const SizedBox(width: 10),
              Expanded(child: Text(context.tr(title), style: t.titleLarge)),
            ],
          ),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }
}

class _H extends StatelessWidget {
  final String text;
  const _H(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10, bottom: 4),
    child: Text(
      context.tr(text),
      style: Theme.of(context).textTheme.titleSmall,
    ),
  );
}

class _P extends StatelessWidget {
  final String text;
  const _P(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      context.tr(text),
      style: Theme.of(context).textTheme.bodyMedium,
    ),
  );
}

class _Bullet extends StatelessWidget {
  final String text;
  const _Bullet(this.text);

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('•  ', style: style),
          Expanded(child: Text(context.tr(text), style: style)),
        ],
      ),
    );
  }
}
