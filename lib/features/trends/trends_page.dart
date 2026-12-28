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
                        value: formatNumber(values.last),
                        unit: _unit,
                      ),
                      BigStat(
                        label: '最低',
                        value: formatNumber(values.reduce((a, b) => a < b ? a : b)),
                        unit: _unit,
                      ),
                      BigStat(
                        label: '最高',
                        value: formatNumber(values.reduce((a, b) => a > b ? a : b)),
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
    return LineChartData(
      gridData: const FlGridData(show: false),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        leftTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: true, reservedSize: 42),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 28,
            interval: points.length <= 1 ? 1 : (points.length - 1).toDouble(),
            getTitlesWidget: (value, meta) {
              final index = value.round();
              if (index < 0 || index >= points.length) {
                return const SizedBox.shrink();
              }
              if (index != 0 && index != points.length - 1) {
                return const SizedBox.shrink();
              }
              return Text(
                formatShortDate(points[index].at),
                style: const TextStyle(fontSize: 11),
              );
            },
          ),
        ),
      ),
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
    return BarChartData(
      gridData: const FlGridData(show: false),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        leftTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: true, reservedSize: 42),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 28,
            getTitlesWidget: (value, meta) {
              final index = value.round();
              if (index < 0 || index >= points.length) {
                return const SizedBox.shrink();
              }
              if (index != 0 && index != points.length - 1) {
                return const SizedBox.shrink();
              }
              return Text(
                formatShortDate(points[index].at),
                style: const TextStyle(fontSize: 11),
              );
            },
          ),
        ),
      ),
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
}
