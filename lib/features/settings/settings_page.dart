import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/app_state.dart';
import '../../shared/widgets.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final TextEditingController _weight;
  late final TextEditingController _target;
  late final TextEditingController _breakfast;
  late final TextEditingController _lunch;
  late final TextEditingController _dinner;
  late final TextEditingController _snack;
  bool? _notifyGranted;

  @override
  void initState() {
    super.initState();
    final settings = context.read<AppState>().currentSettings;
    _weight = TextEditingController(
      text: settings.defaultWeightKg?.toString() ?? '',
    );
    _target = TextEditingController(
      text: settings.dailyKcalTarget?.toString() ?? '',
    );
    _breakfast = TextEditingController(text: settings.breakfastLabel);
    _lunch = TextEditingController(text: settings.lunchLabel);
    _dinner = TextEditingController(text: settings.dinnerLabel);
    _snack = TextEditingController(text: settings.snackLabel);
    _loadPermission();
  }

  Future<void> _loadPermission() async {
    final granted = await context.read<AppState>().notifications.hasPermission();
    if (mounted) setState(() => _notifyGranted = granted);
  }

  @override
  void dispose() {
    _weight.dispose();
    _target.dispose();
    _breakfast.dispose();
    _lunch.dispose();
    _dinner.dispose();
    _snack.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _weight,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: '默认体重 kg',
              helperText: '还没有体重记录时，用来估算消耗',
            ),
          ),
          const SizedBox(height: 12),
          const ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('单位'),
            subtitle: Text('体重 kg · 长度 cm · 热量 千卡'),
          ),
          TextField(
            controller: _target,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: '每日热量目标（可空）',
            ),
          ),
          const SizedBox(height: 12),
          TextField(controller: _breakfast, decoration: const InputDecoration(labelText: '早餐名称')),
          const SizedBox(height: 12),
          TextField(controller: _lunch, decoration: const InputDecoration(labelText: '午餐名称')),
          const SizedBox(height: 12),
          TextField(controller: _dinner, decoration: const InputDecoration(labelText: '晚餐名称')),
          const SizedBox(height: 12),
          TextField(controller: _snack, decoration: const InputDecoration(labelText: '加餐名称')),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('通知权限'),
            subtitle: Text(_notifyGranted == true ? '已开启' : '未开启'),
            trailing: TextButton(
              onPressed: () async {
                await context.read<AppState>().notifications.requestPermission();
                await _loadPermission();
              },
              child: const Text('去开启'),
            ),
          ),
          const SizedBox(height: 12),
          const SectionCard(
            child: Text(
              '数据说明：饮食、训练、体重都只存在这台设备上。这一版没有账号，也不连接服务器。以后如果加服务器，会从本地仓库这一层接出去，页面不用改记账方式。',
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () async {
              final state = context.read<AppState>();
              final next = state.currentSettings.copyWith(
                defaultWeightKg: parseDouble(_weight.text),
                clearDefaultWeight: _weight.text.trim().isEmpty,
                dailyKcalTarget: parseDouble(_target.text),
                clearDailyKcalTarget: _target.text.trim().isEmpty,
                breakfastLabel: _breakfast.text.trim().isEmpty
                    ? '早餐'
                    : _breakfast.text.trim(),
                lunchLabel: _lunch.text.trim().isEmpty ? '午餐' : _lunch.text.trim(),
                dinnerLabel: _dinner.text.trim().isEmpty
                    ? '晚餐'
                    : _dinner.text.trim(),
                snackLabel: _snack.text.trim().isEmpty ? '加餐' : _snack.text.trim(),
              );
              await state.saveSettings(next);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }
}
