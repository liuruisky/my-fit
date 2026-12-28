import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../data/models/enums.dart';
import '../../shared/formatters.dart';
import '../../shared/widgets.dart';

enum TrendMetric { weight, measurement, intake }

class TrendsPage extends StatefulWidget {
  const TrendsPage({super.key});

  @override
  State<TrendsPage> createState() => _TrendsPageState();
}

class _TrendsPageState extends State<TrendsPage> {
  TrendMetric _metric = TrendMetric.weight;
  BodyMetricType _measurement = BodyMetricType.waist;
  int _days = 30;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('趋势')),
      body: FutureBuilder(
        key: ValueKey('${state.generation}-$_metric-$_measurement-$_days'),
        future: _load(state),
        builder: (context, snapshot) {
          final points = snapshot.data ?? const <({DateTime at, double value})>[];
          final values = points.map((e) => e.value).toList();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('体重'),
                    selected: _metric == TrendMetric.weight,
                    onSelected: (_) => setState(() => _metric = TrendMetric.weight),
                  ),
                  ChoiceChip(
                    label: const Text('围度'),
                    selected: _metric == TrendMetric.measurement,
                    onSelected: (_) =>
                        setState(() => _metric = TrendMetric.measurement),
                  ),
                  ChoiceChip(
                    label: const Text('摄入'),
                    selected: _metric == TrendMetric.intake,
                    onSelected: (_) => setState(() => _metric = TrendMetric.intake),
                  ),
                ],
              ),
              if (_metric == TrendMetric.measurement)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      for (final type in measurementTypes)
                        ChoiceChip(
                          label: Text(type.label),
                          selected: _measurement == type,
                          onSelected: (_) => setState(() => _measurement = type),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final days in [7, 30, 90, 0])
                    ChoiceChip(
                      label: Text(days == 0 ? '全部' : '$days天'),
                      selected: _days == days,
                      onSelected: (_) => setState(() => _days = days),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 240,
                child: points.isEmpty
                    ? const Center(child: Text('这段时间还没有数据'))
                    : _metric == TrendMetric.intake
                    ? BarChart(_barData(points))
                    : LineChart(_lineData(points)),
              ),
              const SizedBox(height: 12),
              if (values.isNotEmpty)
                SectionCard(
                  child: Row(
                    children: [
                      BigStat(
                        label: '最近',
                        value: _formatStat(values.last),
                        unit: _unit,
                      ),
                      BigStat(
                        label: '最低',
                        value: _formatStat(values.reduce((a, b) => a < b ? a : b)),
                        unit: _unit,
                      ),
                      BigStat(
                        label: '最高',
                        value: _formatStat(values.reduce((a, b) => a > b ? a : b)),
                        unit: _unit,
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  String get _unit => switch (_metric) {
    TrendMetric.weight => 'kg',
    TrendMetric.measurement => 'cm',
    TrendMetric.intake => '千卡',
  };

  int? get _axisDecimals => switch (_metric) {
    TrendMetric.weight || TrendMetric.measurement => 1,
    TrendMetric.intake => 0,
  };

  String _formatStat(double value) {
    if (_metric == TrendMetric.intake) return formatKcal(value);
    return value.toStringAsFixed(1);
  }

  Future<List<({DateTime at, double value})>> _load(AppState state) async {
    final now = DateTime.now();
    final from = _days == 0
        ? DateTime(2020)
        : dateOnly(now).subtract(Duration(days: _days - 1));
    if (_metric == TrendMetric.intake) {
      final rows = await state.meals.dailyIntake(from: from, to: now);
      return [
        for (final row in rows)
          if (row.kcal > 0) (at: row.date, value: row.kcal),
      ];
    }
    final type = _metric == TrendMetric.weight
        ? BodyMetricType.weight
        : _measurement;
    final rows = await state.body.list(
      type: type,
      from: from,
      to: now.add(const Duration(days: 1)),
    );
    return [
      for (final row in rows.reversed) (at: row.measuredAt, value: row.value),
    ];
  }

  LineChartData _lineData(List<({DateTime at, double value})> points) {
    final values = points.map((e) => e.value).toList();
    final scale = _scale(values, includeZero: false);
    return LineChartData(
      minY: scale.min,
      maxY: scale.max,
      gridData: const FlGridData(show: false),
      titlesData: _titles(points, scale),
      borderData: FlBorderData(show: false),
      lineBarsData: [
        LineChartBarData(
          spots: [
            for (var i = 0; i < points.length; i++)
              FlSpot(i.toDouble(), points[i].value),
          ],
          color: seedGreen,
          barWidth: 3,
          dotData: const FlDotData(show: true),
        ),
      ],
    );
  }

  BarChartData _barData(List<({DateTime at, double value})> points) {
    final values = points.map((e) => e.value).toList();
    final scale = _scale(values, includeZero: true);
    return BarChartData(
      minY: scale.min,
      maxY: scale.max,
      gridData: const FlGridData(show: false),
      titlesData: _titles(points, scale),
      borderData: FlBorderData(show: false),
      barGroups: [
        for (var i = 0; i < points.length; i++)
          BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(toY: points[i].value, color: intakeColor, width: 10),
            ],
          ),
      ],
    );
  }

  FlTitlesData _titles(
    List<({DateTime at, double value})> points,
    ({double min, double max, double interval}) scale,
  ) {
    return FlTitlesData(
      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      leftTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 52,
          interval: scale.interval,
          getTitlesWidget: (value, meta) {
            if (value < scale.min - 0.0001 || value > scale.max + 0.0001) {
              return const SizedBox.shrink();
            }
            return SideTitleWidget(
              meta: meta,
              space: 6,
              fitInside: SideTitleFitInsideData.fromTitleMeta(
                meta,
                distanceFromEdge: 2,
              ),
              child: Text(
                formatAxisNumber(value, decimals: _axisDecimals),
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.visible,
                style: const TextStyle(fontSize: 11, height: 1),
              ),
            );
          },
        ),
      ),
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 36,
          interval: points.length <= 1 ? 1 : (points.length - 1).toDouble(),
          getTitlesWidget: (value, meta) {
            final index = value.round();
            if (index < 0 || index >= points.length) {
              return const SizedBox.shrink();
            }
            if (index != 0 && index != points.length - 1) {
              return const SizedBox.shrink();
            }
            return SideTitleWidget(
              meta: meta,
              space: 10,
              fitInside: SideTitleFitInsideData.fromTitleMeta(
                meta,
                distanceFromEdge: 2,
              ),
              child: Text(
                formatShortDate(points[index].at),
                maxLines: 1,
                softWrap: false,
                style: const TextStyle(fontSize: 11, height: 1),
              ),
            );
          },
        ),
      ),
    );
  }

  ({double min, double max, double interval}) _scale(
    List<double> values, {
    required bool includeZero,
  }) {
    final dataMin = values.reduce((a, b) => a < b ? a : b);
    final dataMax = values.reduce((a, b) => a > b ? a : b);
    final interval = _interval(dataMin, dataMax, includeZero: includeZero);
    var min = includeZero ? 0.0 : dataMin - interval;
    var max = dataMax + interval;
    min = (min / interval).floor() * interval;
    max = (max / interval).ceil() * interval;
    if (max <= min) max = min + interval;
    return (min: min, max: max, interval: interval);
  }

  double _interval(double min, double max, {required bool includeZero}) {
    if (_metric == TrendMetric.intake) {
      final span = (includeZero ? max : (max - min)).abs();
      if (span <= 50) return 10;
      if (span <= 120) return 20;
      if (span <= 300) return 50;
      return 100;
    }
    final span = (max - min).abs();
    if (span <= 1) return 0.1;
    if (span <= 4) return 0.5;
    return 1;
  }
}
