import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/app_state.dart';
import '../../data/models/enums.dart';
import '../../data/models/records.dart';
import '../../notifications/notification_service.dart';
import '../../shared/formatters.dart';
import '../../shared/widgets.dart';

class RemindersPage extends StatefulWidget {
  const RemindersPage({super.key});

  @override
  State<RemindersPage> createState() => _RemindersPageState();
}

class _RemindersPageState extends State<RemindersPage> {
  bool? _granted;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final granted = await context.read<AppState>().notifications.hasPermission();
    if (mounted) setState(() => _granted = granted);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('提醒'),
        actions: [
          TextButton(
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ReminderEditPage()),
              );
              state.bump();
              await _check();
            },
            child: const Text('新建'),
          ),
        ],
      ),
      body: FutureBuilder<List<Reminder>>(
        key: ValueKey(state.generation),
        future: state.reminders.list(),
        builder: (context, snapshot) {
          final items = snapshot.data ?? const <Reminder>[];
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (_granted == false)
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('通知未开启。提醒需要系统通知权限。'),
                      TextButton(
                        onPressed: () async {
                          await state.notifications.requestPermission();
                          await state.resyncReminders();
                          await _check();
                        },
                        child: const Text('去开启'),
                      ),
                    ],
                  ),
                ),
              if (items.isEmpty)
                EmptyHint(
                  text: '还没有提醒。可以设锻炼、记餐或称重。',
                  actionLabel: '新建提醒',
                  onAction: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ReminderEditPage()),
                    );
                    state.bump();
                  },
                ),
              for (final reminder in items)
                SwitchListTile(
                  title: Text(reminder.title),
                  subtitle: Text(_subtitle(reminder)),
                  value: reminder.enabled,
                  onChanged: (value) async {
                    await state.reminders.setEnabled(reminder.id, value);
                    await state.resyncReminders();
                    state.bump();
                  },
                  secondary: IconButton(
                    icon: const Icon(Icons.edit),
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ReminderEditPage(reminder: reminder),
                        ),
                      );
                      state.bump();
                    },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  String _subtitle(Reminder reminder) {
    if (reminder.repeatRule == RepeatRule.weekly) {
      final days = reminder.weekdays.map((d) => '周${weekdayLabels[d - 1]}').join('');
      return '$days ${reminder.timeLocal}';
    }
    return '${reminder.repeatRule.label} ${reminder.timeLocal}';
  }
}

class ReminderEditPage extends StatefulWidget {
  const ReminderEditPage({super.key, this.reminder});

  final Reminder? reminder;

  @override
  State<ReminderEditPage> createState() => _ReminderEditPageState();
}

class _ReminderEditPageState extends State<ReminderEditPage> {
  late ReminderType _type;
  late MealType _mealType;
  late RepeatRule _repeat;
  late TimeOfDay _time;
  late Set<int> _weekdays;
  late bool _enabled;
  late final TextEditingController _title;
  late final TextEditingController _body;

  @override
  void initState() {
    super.initState();
    final reminder = widget.reminder;
    _type = reminder?.type ?? ReminderType.meal;
    _mealType = reminder?.mealType ?? MealType.lunch;
    _repeat = reminder?.repeatRule ?? RepeatRule.daily;
    final parts = (reminder?.timeLocal ?? '12:30').split(':');
    _time = TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
    _weekdays = {...(reminder?.weekdays ?? const [1, 3, 5])};
    _enabled = reminder?.enabled ?? true;
    _title = TextEditingController(
      text: reminder?.title ?? defaultReminderTitle(_type, mealType: _mealType),
    );
    _body = TextEditingController(text: reminder?.body ?? '到点了，打开 myfit 记一下。');
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.reminder == null ? '新建提醒' : '编辑提醒'),
        actions: [
          if (widget.reminder != null)
            IconButton(
              onPressed: () async {
                final ok = await confirmDelete(context, '删除这条提醒？');
                if (!ok || !context.mounted) return;
                final state = context.read<AppState>();
                await state.notifications.cancelReminder(widget.reminder!);
                await state.reminders.delete(widget.reminder!.id);
                await state.resyncReminders();
                if (context.mounted) Navigator.pop(context);
              },
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<ReminderType>(
            initialValue: _type,
            decoration: const InputDecoration(labelText: '类型'),
            items: [
              for (final type in ReminderType.values)
                DropdownMenuItem(value: type, child: Text(type.label)),
            ],
            onChanged: (value) {
              setState(() {
                _type = value ?? _type;
                _title.text = defaultReminderTitle(_type, mealType: _mealType);
              });
            },
          ),
          if (_type == ReminderType.meal) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<MealType>(
              initialValue: _mealType,
              decoration: const InputDecoration(labelText: '餐次'),
              items: [
                for (final type in MealType.values)
                  DropdownMenuItem(value: type, child: Text(type.defaultLabel)),
              ],
              onChanged: (value) {
                setState(() {
                  _mealType = value ?? _mealType;
                  _title.text = defaultReminderTitle(_type, mealType: _mealType);
                });
              },
            ),
          ],
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('时间'),
            subtitle: Text(_time.format(context)),
            onTap: () async {
              final picked = await showTimePicker(context: context, initialTime: _time);
              if (picked != null) setState(() => _time = picked);
            },
          ),
          DropdownButtonFormField<RepeatRule>(
            initialValue: _repeat,
            decoration: const InputDecoration(labelText: '重复'),
            items: [
              for (final rule in RepeatRule.values)
                DropdownMenuItem(value: rule, child: Text(rule.label)),
            ],
            onChanged: (value) => setState(() => _repeat = value ?? _repeat),
          ),
          if (_repeat == RepeatRule.weekly)
            Wrap(
              spacing: 8,
              children: [
                for (var i = 1; i <= 7; i++)
                  FilterChip(
                    label: Text('周${weekdayLabels[i - 1]}'),
                    selected: _weekdays.contains(i),
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _weekdays.add(i);
                        } else {
                          _weekdays.remove(i);
                        }
                      });
                    },
                  ),
              ],
            ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('开启'),
            value: _enabled,
            onChanged: (value) => setState(() => _enabled = value),
          ),
          TextField(controller: _title, decoration: const InputDecoration(labelText: '标题')),
          const SizedBox(height: 12),
          TextField(controller: _body, decoration: const InputDecoration(labelText: '提示语')),
          const SizedBox(height: 24),
          FilledButton(onPressed: _save, child: const Text('保存')),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final state = context.read<AppState>();
    final granted = await state.notifications.hasPermission();
    if (!granted) {
      final ok = await state.notifications.requestPermission();
      if (!ok && mounted) {
        showMessage(context, '未获得通知权限，提醒可能无法弹出');
      }
    }
    final hh = _time.hour.toString().padLeft(2, '0');
    final mm = _time.minute.toString().padLeft(2, '0');
    await state.reminders.save(
      id: widget.reminder?.id,
      type: _type,
      mealType: _type == ReminderType.meal ? _mealType : null,
      title: _title.text.trim(),
      body: _body.text.trim(),
      timeLocal: '$hh:$mm',
      repeatRule: _repeat,
      weekdays: _repeat == RepeatRule.weekly ? (_weekdays.toList()..sort()) : const [],
      enabled: _enabled,
    );
    try {
      await state.resyncReminders();
    } catch (_) {
      if (mounted) {
        showMessage(context, '提醒已保存，但这台设备暂时无法登记系统通知');
      }
    }
    if (mounted) Navigator.pop(context);
  }
}
