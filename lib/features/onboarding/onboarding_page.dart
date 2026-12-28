import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/app_state.dart';
import '../../data/models/enums.dart';
import '../../notifications/notification_service.dart';
import '../../shared/widgets.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _weight = TextEditingController();
  bool _enableReminders = false;

  @override
  void dispose() {
    _weight.dispose();
    super.dispose();
  }

  Future<void> _finish({required bool skip}) async {
    final state = context.read<AppState>();
    var settings = state.currentSettings.copyWith(hasCompletedOnboarding: true);
    if (!skip) {
      final weight = parseDouble(_weight.text);
      if (weight != null && weight > 0) {
        settings = settings.copyWith(defaultWeightKg: weight);
        await state.body.add(type: BodyMetricType.weight, value: weight);
      }
      if (_enableReminders) {
        await state.notifications.requestPermission();
        await _ensureDefaultReminders(state);
      }
    }
    await state.saveSettings(settings);
  }

  Future<void> _ensureDefaultReminders(AppState state) async {
    final existing = await state.reminders.list();
    if (existing.isNotEmpty) {
      await state.resyncReminders();
      return;
    }
    await state.reminders.save(
      type: ReminderType.meal,
      mealType: MealType.breakfast,
      title: defaultReminderTitle(ReminderType.meal, mealType: MealType.breakfast),
      body: '花一分钟记下早餐。',
      timeLocal: '08:00',
      repeatRule: RepeatRule.daily,
    );
    await state.reminders.save(
      type: ReminderType.meal,
      mealType: MealType.lunch,
      title: defaultReminderTitle(ReminderType.meal, mealType: MealType.lunch),
      body: '花一分钟记下午餐。',
      timeLocal: '12:30',
      repeatRule: RepeatRule.daily,
    );
    await state.reminders.save(
      type: ReminderType.meal,
      mealType: MealType.dinner,
      title: defaultReminderTitle(ReminderType.meal, mealType: MealType.dinner),
      body: '花一分钟记下晚餐。',
      timeLocal: '19:00',
      repeatRule: RepeatRule.daily,
    );
    await state.reminders.save(
      type: ReminderType.workout,
      title: defaultReminderTitle(ReminderType.workout),
      body: '今天练一会儿就好。',
      timeLocal: '19:30',
      repeatRule: RepeatRule.weekly,
      weekdays: const [1, 3, 5],
    );
    await state.reminders.save(
      type: ReminderType.weigh,
      title: defaultReminderTitle(ReminderType.weigh),
      body: '称一下今天的体重。',
      timeLocal: '07:30',
      repeatRule: RepeatRule.daily,
      enabled: false,
    );
    await state.resyncReminders();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 24),
              Text('欢迎使用 myfit', style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 8),
              const Text('数据只存在这台手机上。下面两项都可以跳过，之后随时能改。'),
              const SizedBox(height: 24),
              TextField(
                controller: _weight,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: '当前体重（kg，可选）',
                  helperText: '用于估算锻炼消耗',
                ),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('开启提醒'),
                subtitle: const Text('到点提醒记餐、锻炼和称重。现在才会申请通知权限。'),
                value: _enableReminders,
                onChanged: (value) => setState(() => _enableReminders = value),
              ),
              const Spacer(),
              FilledButton(
                onPressed: () => _finish(skip: false),
                child: const Text('开始使用'),
              ),
              TextButton(
                onPressed: () => _finish(skip: true),
                child: const Text('跳过'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
