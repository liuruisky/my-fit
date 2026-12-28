import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/app_state.dart';
import '../../data/models/enums.dart';
import '../../data/models/records.dart';
import '../../shared/formatters.dart';
import '../../shared/widgets.dart';

Future<void> openWeightEditor(BuildContext context) async {
  await Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => const BodyEntryPage(type: BodyMetricType.weight)),
  );
  if (context.mounted) context.read<AppState>().bump();
}

class BodyHomeSection extends StatelessWidget {
  const BodyHomeSection({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return FutureBuilder(
      key: ValueKey(state.generation),
      future: () async {
        final weight = await state.body.latest(BodyMetricType.weight);
        return weight;
      }(),
      builder: (context, snapshot) {
        final weight = snapshot.data;
        return SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                weight == null
                    ? '体重  —'
                    : '体重  ${formatKg(weight.value)} kg',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (weight != null)
                Text(formatDateTime(weight.measuredAt)),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: () => openWeightEditor(context),
                      child: const Text('记体重'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonal(
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const MeasurementPage()),
                        );
                        state.bump();
                      },
                      child: const Text('记围度'),
                    ),
                  ),
                ],
              ),
              TextButton(
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const BodyHistoryPage()),
                  );
                  state.bump();
                },
                child: const Text('身体记录'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class BodyEntryPage extends StatefulWidget {
  const BodyEntryPage({super.key, required this.type});

  final BodyMetricType type;

  @override
  State<BodyEntryPage> createState() => _BodyEntryPageState();
}

class _BodyEntryPageState extends State<BodyEntryPage> {
  final _value = TextEditingController();
  DateTime _measuredAt = DateTime.now();

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('记${widget.type.label}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _value,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: '${widget.type.label}（${widget.type.unit}）',
            ),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('时间'),
            subtitle: Text(formatDateTime(_measuredAt)),
            onTap: () async {
              final date = await showDatePicker(
                context: context,
                initialDate: _measuredAt,
                firstDate: DateTime(2020),
                lastDate: DateTime.now().add(const Duration(days: 1)),
              );
              if (date == null || !context.mounted) return;
              final time = await showTimePicker(
                context: context,
                initialTime: TimeOfDay.fromDateTime(_measuredAt),
              );
              setState(() {
                _measuredAt = DateTime(
                  date.year,
                  date.month,
                  date.day,
                  time?.hour ?? _measuredAt.hour,
                  time?.minute ?? _measuredAt.minute,
                );
              });
            },
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () async {
              final value = parseDouble(_value.text);
              if (value == null || value <= 0) {
                showMessage(context, '请填写有效数值');
                return;
              }
              await context.read<AppState>().body.add(
                type: widget.type,
                value: value,
                measuredAt: _measuredAt,
              );
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }
}

class MeasurementPage extends StatefulWidget {
  const MeasurementPage({super.key});

  @override
  State<MeasurementPage> createState() => _MeasurementPageState();
}

class _MeasurementPageState extends State<MeasurementPage> {
  final _controllers = {
    for (final type in measurementTypes) type: TextEditingController(),
  };
  DateTime _measuredAt = DateTime.now();

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('记围度')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('只填关心的项即可。'),
          const SizedBox(height: 12),
          for (final type in measurementTypes) ...[
            TextField(
              controller: _controllers[type],
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: '${type.label}（cm）'),
            ),
            const SizedBox(height: 12),
          ],
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('时间'),
            subtitle: Text(formatDateTime(_measuredAt)),
            onTap: () async {
              final date = await showDatePicker(
                context: context,
                initialDate: _measuredAt,
                firstDate: DateTime(2020),
                lastDate: DateTime.now().add(const Duration(days: 1)),
              );
              if (date == null || !context.mounted) return;
              setState(() {
                _measuredAt = DateTime(
                  date.year,
                  date.month,
                  date.day,
                  _measuredAt.hour,
                  _measuredAt.minute,
                );
              });
            },
          ),
          FilledButton(
            onPressed: () async {
              final state = context.read<AppState>();
              var saved = 0;
              for (final type in measurementTypes) {
                final value = parseDouble(_controllers[type]!.text);
                if (value == null) continue;
                await state.body.add(
                  type: type,
                  value: value,
                  measuredAt: _measuredAt,
                );
                saved++;
              }
              if (!context.mounted) return;
              if (saved == 0) {
                showMessage(context, '至少填写一项围度');
                return;
              }
              Navigator.pop(context);
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }
}

class BodyHistoryPage extends StatelessWidget {
  const BodyHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('身体记录')),
      body: FutureBuilder<List<BodyMetric>>(
        key: ValueKey(state.generation),
        future: state.body.list(),
        builder: (context, snapshot) {
          final items = snapshot.data ?? const <BodyMetric>[];
          if (items.isEmpty) {
            return const Center(child: Text('还没有身体记录'));
          }
          return ListView(
            children: [
              for (final item in items)
                ListTile(
                  title: Text('${item.type.label}  ${formatNumber(item.value)} ${item.unit}'),
                  subtitle: Text('${formatDateTime(item.measuredAt)}  手动'),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      final ok = await confirmDelete(context, '删除这条记录？');
                      if (!ok) return;
                      await state.body.delete(item.id);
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
}
