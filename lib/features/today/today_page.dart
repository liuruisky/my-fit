import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../data/models/enums.dart';
import '../../data/models/records.dart';
import '../../shared/formatters.dart';
import '../../shared/widgets.dart';
import '../body/body_pages.dart';
import '../diet/diet_pages.dart';
import '../workout/workout_pages.dart';

class TodayPage extends StatefulWidget {
  const TodayPage({super.key});

  @override
  State<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends State<TodayPage> {
  DateTime _day = dateOnly(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('今日')),
      body: FutureBuilder<TodaySummary>(
        key: ValueKey('${state.generation}-$_day'),
        future: state.today.load(_day),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final summary = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              DateSwitcher(
                date: _day,
                onChanged: (value) => setState(() => _day = dateOnly(value)),
              ),
              SectionCard(
                child: Column(
                  children: [
                    Row(
                      children: [
                        BigStat(
                          label: '摄入',
                          value: formatKcal(summary.intakeKcal),
                          unit: '千卡',
                          color: intakeColor,
                          onTap: () => state.setTab(2),
                        ),
                        BigStat(
                          label: '消耗',
                          value: formatKcal(summary.burnedKcal),
                          unit: '千卡',
                          color: burnColor,
                          onTap: () => state.setTab(1),
                        ),
                        BigStat(
                          label: '体重',
                          value: formatKg(summary.latestWeightKg),
                          unit: 'kg',
                          onTap: () => state.setTab(3),
                        ),
                      ],
                    ),
                    if (summary.dailyKcalTarget != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        '目标 ${formatKcal(summary.dailyKcalTarget)} 千卡',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: () => _logMeal(context),
                      child: const Text('记一餐'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonal(
                      onPressed: () => startWorkoutFlow(context),
                      child: const Text('开始锻炼'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonal(
                      onPressed: () => openWeightEditor(context),
                      child: const Text('记体重'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text('饮食', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              SectionCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (final meal in summary.meals)
                      ListTile(
                        title: Text(state.currentSettings.mealLabel(meal.mealType)),
                        subtitle: Text(meal.summary),
                        trailing: meal.items.isEmpty
                            ? const Text('＋', style: TextStyle(fontSize: 22))
                            : Text(formatKcal(meal.totalKcal)),
                        onTap: () => openMealEditor(
                          context,
                          day: _day,
                          mealType: meal.mealType,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text('锻炼', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              if (summary.workouts.isEmpty)
                const SectionCard(child: Text('今天还没有训练'))
              else
                SectionCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (final workout in summary.workouts)
                        ListTile(
                          title: Text(workout.title),
                          subtitle: Text(formatMinutes(workout.durationSec)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SourceChip(source: workout.calorieSource),
                              const SizedBox(width: 8),
                              Text(formatKcal(workout.caloriesKcal)),
                            ],
                          ),
                          onTap: () => openWorkoutDetail(context, workout.id),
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

  Future<void> _logMeal(BuildContext context) async {
    final type = await showModalBottomSheet<MealType>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final mealType in MealType.values)
              ListTile(
                title: Text(context.read<AppState>().currentSettings.mealLabel(mealType)),
                onTap: () => Navigator.pop(context, mealType),
              ),
          ],
        ),
      ),
    );
    if (type != null && context.mounted) {
      await openMealEditor(context, day: _day, mealType: type);
    }
  }
}
