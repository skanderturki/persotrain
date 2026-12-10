import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import 'storage.dart';

class WeightPage extends StatefulWidget {
  const WeightPage({super.key});

  @override
  State<WeightPage> createState() => _WeightPageState();
}

class _WeightPageState extends State<WeightPage> {
  static const _daysShown = 90;
  // Same lime as the app icon; dark text on it reads well in light and dark mode.
  static const _accent = Color(0xFFC6F432);
  static const _onAccent = Color(0xFF1C1C1E);
  Map<String, double> _weights = {};

  @override
  void initState() {
    super.initState();
    Storage.loadWeights().then((w) => setState(() => _weights = w));
  }

  List<DateTime> get _days {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return List.generate(
        _daysShown, (i) => today.subtract(Duration(days: i)));
  }

  Future<void> _edit(DateTime day) async {
    final key = Storage.dateKey(day);
    final existing = _weights[key];
    final controller = TextEditingController(
        text: existing == null ? '' : _fmt(existing));

    final result = await showDialog<_EditResult>(
      context: context,
      builder: (ctx) {
        void submit() {
          final v = double.tryParse(controller.text.replaceAll(',', '.'));
          if (v != null && v > 0 && v < 500) {
            Navigator.pop(ctx, _EditResult(v));
          }
        }

        return AlertDialog(
          title: Text(DateFormat('EEEE d MMMM').format(day)),
          content: TextField(
            controller: controller,
            autofocus: true,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
            ],
            decoration: const InputDecoration(suffixText: 'kg'),
            onSubmitted: (_) => submit(),
          ),
          actions: [
            if (existing != null)
              TextButton(
                onPressed: () => Navigator.pop(ctx, const _EditResult(null)),
                child: const Text('Clear'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(onPressed: submit, child: const Text('Save')),
          ],
        );
      },
    );

    if (result == null) return;
    setState(() {
      if (result.value == null) {
        _weights.remove(key);
      } else {
        _weights[key] = result.value!;
      }
    });
    await Storage.saveWeights(_weights);
  }

  static String _fmt(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final todayKey = Storage.dateKey(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Weight'),
        actions: [
          IconButton(
            tooltip: 'Chart',
            icon: const Icon(Icons.show_chart),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => WeightChartPage(weights: _weights)),
            ),
          ),
        ],
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(12),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 96,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
        ),
        itemCount: _daysShown,
        itemBuilder: (context, i) {
          final day = _days[i];
          final key = Storage.dateKey(day);
          final w = _weights[key];
          final isToday = key == todayKey;
          final filled = w != null;
          final dateColor =
              filled ? _onAccent.withValues(alpha: 0.7) : scheme.onSurfaceVariant;
          final valueColor = filled ? _onAccent : scheme.onSurfaceVariant;
          return Material(
            color: filled ? _accent : scheme.surfaceContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: isToday
                  ? BorderSide(color: scheme.primary, width: 2)
                  : BorderSide.none,
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => _edit(day),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      DateFormat('d MMM').format(day),
                      style: Theme.of(context)
                          .textTheme
                          .labelSmall
                          ?.copyWith(color: dateColor),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      w == null ? '–' : _fmt(w),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700, color: valueColor),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _EditResult {
  final double? value; // null = clear
  const _EditResult(this.value);
}

class WeightChartPage extends StatelessWidget {
  final Map<String, double> weights;
  const WeightChartPage({super.key, required this.weights});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final entries = weights.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    Widget body;
    if (entries.length < 2) {
      body = const Center(child: Text('Enter at least two days to see a chart.'));
    } else {
      final first = DateTime.parse(entries.first.key);
      final spots = entries
          .map((e) => FlSpot(
                DateTime.parse(e.key).difference(first).inDays.toDouble(),
                e.value,
              ))
          .toList();
      final values = entries.map((e) => e.value);
      final minY = (values.reduce((a, b) => a < b ? a : b) - 1).floorToDouble();
      final maxY = (values.reduce((a, b) => a > b ? a : b) + 1).ceilToDouble();
      final span = spots.last.x;
      final labelStyle = Theme.of(context)
          .textTheme
          .labelSmall
          ?.copyWith(color: scheme.onSurfaceVariant);

      body = Padding(
        padding: const EdgeInsets.fromLTRB(8, 24, 24, 16),
        child: LineChart(
          LineChartData(
            minY: minY,
            maxY: maxY,
            gridData: FlGridData(
              drawVerticalLine: false,
              getDrawingHorizontalLine: (_) => FlLine(
                  color: scheme.outlineVariant, strokeWidth: 0.5),
            ),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(),
              rightTitles: const AxisTitles(),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 40,
                  getTitlesWidget: (v, meta) =>
                      Text(v.toStringAsFixed(0), style: labelStyle),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 28,
                  interval: span <= 4 ? 1 : (span / 4).ceilToDouble(),
                  getTitlesWidget: (v, meta) => Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      DateFormat('d MMM')
                          .format(first.add(Duration(days: v.round()))),
                      style: labelStyle,
                    ),
                  ),
                ),
              ),
            ),
            lineTouchData: LineTouchData(
              touchTooltipData: LineTouchTooltipData(
                getTooltipItems: (spots) => spots
                    .map((s) => LineTooltipItem(
                          '${DateFormat('d MMM').format(first.add(Duration(days: s.x.round())))}\n${s.y} kg',
                          TextStyle(color: scheme.onInverseSurface),
                        ))
                    .toList(),
                getTooltipColor: (_) => scheme.inverseSurface,
              ),
            ),
            lineBarsData: [
              LineChartBarData(
                spots: spots,
                isCurved: true,
                preventCurveOverShooting: true,
                color: scheme.primary,
                barWidth: 2.5,
                dotData: FlDotData(show: spots.length <= 31),
                belowBarData: BarAreaData(
                  show: true,
                  color: scheme.primary.withValues(alpha: 0.08),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final latest = entries.isEmpty ? null : entries.last.value;
    final change =
        entries.length < 2 ? null : entries.last.value - entries.first.value;

    return Scaffold(
      appBar: AppBar(title: const Text('Progress')),
      body: Column(
        children: [
          if (latest != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  _Stat(label: 'Latest', value: '$latest kg'),
                  if (change != null)
                    _Stat(
                      label: 'Change',
                      value:
                          '${change >= 0 ? '+' : ''}${change.toStringAsFixed(1)} kg',
                    ),
                  _Stat(label: 'Entries', value: '${entries.length}'),
                ],
              ),
            ),
          Expanded(child: body),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  const _Stat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: t.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
          Text(value, style: t.titleMedium),
        ],
      ),
    );
  }
}
