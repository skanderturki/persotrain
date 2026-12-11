import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'about_page.dart';
import 'app_lock.dart';
import 'l10n.dart';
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
    return List.generate(_daysShown, (i) => today.subtract(Duration(days: i)));
  }

  Future<void> _edit(DateTime day) async {
    final key = Storage.dateKey(day);
    final existing = _weights[key];
    final controller = TextEditingController(
      text: existing == null ? '' : _fmt(existing),
    );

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
          title: Text(ctx.date(day, 'EEEE d MMMM')),
          content: TextField(
            controller: controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
            ],
            decoration: InputDecoration(suffixText: ctx.tr('kg')),
            onSubmitted: (_) => submit(),
          ),
          actions: [
            if (existing != null)
              TextButton(
                onPressed: () => Navigator.pop(ctx, const _EditResult(null)),
                child: Text(ctx.tr('Clear')),
              ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(ctx.tr('Cancel')),
            ),
            FilledButton(onPressed: submit, child: Text(ctx.tr('Save'))),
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
        title: Text(context.tr('Weight')),
        actions: [
          IconButton(
            tooltip: context.tr('Chart'),
            // A rising line, not mirrored in Arabic.
            icon: const Icon(
              Icons.show_chart,
              textDirection: TextDirection.ltr,
            ),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => WeightChartPage(weights: _weights),
              ),
            ),
          ),
          const AboutButton(),
          PopupMenuButton<String>(
            tooltip: context.tr('More'),
            onSelected: (v) {
              if (v == 'lock') AppLockScope.of(context).lockNow();
              if (v == 'code') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ChangeCodePage()),
                );
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'lock',
                child: ListTile(
                  leading: const Icon(Icons.lock_outline),
                  title: Text(context.tr('Lock now')),
                ),
              ),
              PopupMenuItem(
                value: 'code',
                child: ListTile(
                  leading: const Icon(Icons.pin_outlined),
                  title: Text(context.tr('Change unlock code')),
                ),
              ),
            ],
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
          final dateColor = filled
              ? _onAccent.withValues(alpha: 0.7)
              : scheme.onSurfaceVariant;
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
                      context.date(day, 'd MMM'),
                      style: Theme.of(context).textTheme.labelSmall
                          ?.copyWith(color: dateColor),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      w == null ? '–' : _fmt(w),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: valueColor,
                      ),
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
      body = Center(
        child: Text(context.tr('Enter at least two days to see a chart.')),
      );
    } else {
      final first = DateTime.parse(entries.first.key);
      final spots = entries
          .map(
            (e) => FlSpot(
              DateTime.parse(e.key).difference(first).inDays.toDouble(),
              e.value,
            ),
          )
          .toList();
      final values = entries.map((e) => e.value);
      final axis = _YAxis.fit(values.reduce(min), values.reduce(max));
      final minY = axis.bottom;
      final maxY = axis.top;
      final span = spots.last.x;
      final labelStyle = Theme.of(context).textTheme.labelSmall
          ?.copyWith(color: scheme.onSurfaceVariant);

      // Size the axis label areas from the real text at the user's font scale,
      // so large system fonts don't wrap "115.5" onto two lines.
      final scaler = MediaQuery.textScalerOf(context);
      Size measure(String s) => (TextPainter(
        text: TextSpan(text: s, style: labelStyle),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 1,
      )..layout()).size;
      final yLabelWidth = [
        axis.bottom,
        axis.top,
      ].map((v) => measure(axis.label(v)).width).reduce(max);
      final xLabel = measure(context.date(DateTime(2026, 12, 30), 'd MMM'));
      final xLabelHeight = xLabel.height;

      body = Padding(
        // Right padding leaves room for half of the last date label.
        padding: EdgeInsets.fromLTRB(8, 24, max(24, xLabel.width / 2 + 8), 16),
        child: LineChart(
          LineChartData(
            minY: minY,
            maxY: maxY,
            gridData: FlGridData(
              drawVerticalLine: false,
              horizontalInterval: axis.step,
              getDrawingHorizontalLine: (_) =>
                  FlLine(color: scheme.outlineVariant, strokeWidth: 0.5),
            ),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(),
              rightTitles: const AxisTitles(),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: yLabelWidth + 10,
                  interval: axis.step,
                  getTitlesWidget: (v, meta) => axis.isTick(v)
                      ? Text(
                          axis.label(v),
                          style: labelStyle,
                          maxLines: 1,
                          softWrap: false,
                        )
                      : const SizedBox.shrink(),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: xLabelHeight + 10,
                  interval: span <= 4 ? 1 : (span / 4).ceilToDouble(),
                  getTitlesWidget: (v, meta) => Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      context.date(
                        first.add(Duration(days: v.round())),
                        'd MMM',
                      ),
                      style: labelStyle,
                    ),
                  ),
                ),
              ),
            ),
            lineTouchData: LineTouchData(
              touchTooltipData: LineTouchTooltipData(
                getTooltipItems: (spots) => spots
                    .map(
                      (s) => LineTooltipItem(
                        '${context.date(first.add(Duration(days: s.x.round())), 'd MMM')}\n'
                        '${s.y.toStringAsFixed(1)} ${context.tr('kg')}',
                        TextStyle(color: scheme.onInverseSurface),
                      ),
                    )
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
    final change = entries.length < 2
        ? null
        : entries.last.value - entries.first.value;

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Progress'))),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            if (latest != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    _Stat(
                      label: context.tr('Latest'),
                      value: '$latest ${context.tr('kg')}',
                    ),
                    if (change != null)
                      _Stat(
                        label: context.tr('Change'),
                        value:
                            '${change >= 0 ? '+' : ''}${change.toStringAsFixed(1)} '
                            '${context.tr('kg')}',
                      ),
                    _Stat(
                      label: context.tr('Entries'),
                      value: '${entries.length}',
                    ),
                  ],
                ),
              ),
            // Time runs left to right on the chart in both languages.
            Expanded(
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: body,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Y-axis range with a "nice" step (0.1, 0.2, 0.5, 1, 2, 5, 10…)
/// so every label is distinct and only shows the decimals it needs.
class _YAxis {
  final double bottom, top, step;
  final int decimals;

  _YAxis(this.bottom, this.top, this.step)
    : decimals = step >= 1
          ? 0
          : (step * 10 - (step * 10).round()).abs() < 1e-9
          ? 1
          : 2;

  factory _YAxis.fit(double lo, double hi, {int ticks = 5}) {
    // Always show at least ±0.5 kg around the data so a flat line isn't cramped.
    final range = max(hi - lo, 1.0);
    final raw = range / (ticks - 1);
    final mag = pow(10, (log(raw) / ln10).floor()).toDouble();
    final step = [
      1.0,
      2.0,
      5.0,
      10.0,
    ].map((m) => m * mag).firstWhere((s) => s >= raw - 1e-9);
    final mid = (lo + hi) / 2;
    var start = ((min(lo, mid - 0.5)) / step).floor() * step;
    var end = ((max(hi, mid + 0.5)) / step).ceil() * step;
    // Keep the line off the very top/bottom edge.
    if (lo - start < step * 0.25) start -= step;
    if (end - hi < step * 0.25) end += step;
    return _YAxis(start, end, step);
  }

  bool isTick(double v) {
    final k = (v - bottom) / step;
    return (k - k.round()).abs() < 1e-6;
  }

  /// Whole kilos print in full ("114"); in-between ticks print only the
  /// fraction (".5") so the axis stays uncluttered.
  String label(double v) {
    final rounded = double.parse(v.toStringAsFixed(decimals));
    final whole = rounded.floor();
    final frac = rounded - whole;
    if (frac.abs() < 1e-9) return '$whole';
    // The outermost ticks have no whole number beyond them, so print in full.
    final atEdge = (v - bottom).abs() < 1e-6 || (v - top).abs() < 1e-6;
    if (atEdge) return rounded.toStringAsFixed(decimals);
    return frac.toStringAsFixed(decimals).substring(1); // "0.5" -> ".5"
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
          Text(
            label,
            style: t.labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          Text(value, style: t.titleMedium),
        ],
      ),
    );
  }
}
