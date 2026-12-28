import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/app_state.dart';
import '../../data/models/enums.dart';
import '../../data/models/records.dart';
import '../../shared/formatters.dart';
import '../../shared/widgets.dart';
import '../../timing/workout_clock.dart';

Future<void> startWorkoutFlow(BuildContext context) async {
  final state = context.read<AppState>();
  final active = await state.workouts.inProgress();
  if (!context.mounted) return;
  if (active != null) {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => WorkoutSessionPage(workoutId: active.id)),
    );
    state.bump();
    return;
  }
  await Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => const ExercisePickerPage(startAfterPick: true)),
  );
  state.bump();
}

Future<void> openWorkoutDetail(BuildContext context, String workoutId) async {
  await Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => WorkoutDetailPage(workoutId: workoutId)),
  );
  if (context.mounted) context.read<AppState>().bump();
}

class WorkoutHomePage extends StatelessWidget {
  const WorkoutHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('锻炼'),
        actions: [
          TextButton(
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ExerciseLibraryPage()),
              );
              state.bump();
            },
            child: const Text('动作库'),
          ),
        ],
      ),
      body: FutureBuilder(
        key: ValueKey(state.generation),
        future: () async {
          final recent = await state.exercises.recent();
          final history = await state.workouts.listRecent();
          final week = await state.workouts.weekStats();
          final active = await state.workouts.inProgress();
          return (recent, history, week, active);
        }(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final recent = snapshot.data!.$1;
          final history = snapshot.data!.$2;
          final week = snapshot.data!.$3;
          final active = snapshot.data!.$4;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              if (active != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: FilledButton(
                    onPressed: () => startWorkoutFlow(context),
                    child: const Text('继续进行中的训练'),
                  ),
                )
              else
                FilledButton(
                  onPressed: () => startWorkoutFlow(context),
                  child: const Text('开始锻炼'),
                ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const BackfillWorkoutPage()),
                  );
                  state.bump();
                },
                child: const Text('补记训练'),
              ),
              const SizedBox(height: 16),
              Text('最近动作', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final exercise in recent)
                    ActionChip(
                      label: Text(exercise.name),
                      onPressed: () async {
                        final active = await state.workouts.inProgress();
                        if (!context.mounted) return;
                        if (active != null) {
                          await startWorkoutFlow(context);
                          return;
                        }
                        final workout = await state.workouts.start(selected: [exercise]);
                        if (!context.mounted) return;
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => WorkoutSessionPage(workoutId: workout.id),
                          ),
                        );
                        state.bump();
                      },
                    ),
                ],
              ),
              const SizedBox(height: 16),
              SectionCard(
                child: Row(
                  children: [
                    BigStat(label: '本周', value: '${week.count}', unit: '次'),
                    BigStat(
                      label: '时长',
                      value: week.durationSec > 0 && week.durationSec < 60
                          ? '${week.durationSec}'
                          : '${(week.durationSec / 60).round()}',
                      unit: week.durationSec > 0 && week.durationSec < 60
                          ? '秒'
                          : '分钟',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text('历史', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              if (history.isEmpty)
                const SectionCard(child: Text('还没有训练记录'))
              else
                SectionCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (final workout in history)
                        ListTile(
                          title: Text(workout.title),
                          subtitle: Text(
                            '${formatDayTitle(workout.startedAt)}  ${formatMinutes(workout.durationSec)}',
                          ),
                          trailing: CalorieTrailing(
                            kcal: workout.caloriesKcal,
                            source: workout.calorieSource,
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
}

class ExercisePickerPage extends StatefulWidget {
  const ExercisePickerPage({super.key, this.startAfterPick = false});

  final bool startAfterPick;

  @override
  State<ExercisePickerPage> createState() => _ExercisePickerPageState();
}

class _ExercisePickerPageState extends State<ExercisePickerPage> {
  final _selected = <String>{};
  TimerMode _mode = TimerMode.countUp;
  final _countdownMin = TextEditingController(text: '10');

  @override
  void dispose() {
    _countdownMin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('选择动作')),
      body: FutureBuilder(
        future: state.exercises.list(),
        builder: (context, snapshot) {
          final items = snapshot.data ?? const <Exercise>[];
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    SegmentedButton<TimerMode>(
                      segments: const [
                        ButtonSegment(value: TimerMode.countUp, label: Text('正计时')),
                        ButtonSegment(value: TimerMode.countDown, label: Text('倒计时')),
                      ],
                      selected: {_mode},
                      onSelectionChanged: (value) => setState(() => _mode = value.first),
                    ),
                    if (_mode == TimerMode.countDown) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: _countdownMin,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: '倒计时分钟'),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  children: [
                    for (final exercise in items)
                      CheckboxListTile(
                        value: _selected.contains(exercise.id),
                        title: Text(exercise.name),
                        subtitle: Text(
                          '${exercise.category.label} · ${exercise.measureType.label}',
                        ),
                        onChanged: (checked) {
                          setState(() {
                            if (checked == true) {
                              _selected.add(exercise.id);
                            } else {
                              _selected.remove(exercise.id);
                            }
                          });
                        },
                      ),
                  ],
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: FilledButton(
                    onPressed: _selected.isEmpty
                        ? null
                        : () async {
                            final selected = items
                                .where((item) => _selected.contains(item.id))
                                .toList();
                            if (!widget.startAfterPick) {
                              Navigator.pop(context, selected);
                              return;
                            }
                            final minutes = parseInt(_countdownMin.text) ?? 10;
                            final workout = await state.workouts.start(
                              selected: selected,
                              timerMode: _mode,
                              countdownTargetSec: _mode == TimerMode.countDown
                                  ? minutes * 60
                                  : null,
                            );
                            if (!context.mounted) return;
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    WorkoutSessionPage(workoutId: workout.id),
                              ),
                            );
                            if (context.mounted) Navigator.pop(context);
                          },
                    child: const Text('开始'),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class WorkoutSessionPage extends StatefulWidget {
  const WorkoutSessionPage({super.key, required this.workoutId});

  final String workoutId;

  @override
  State<WorkoutSessionPage> createState() => _WorkoutSessionPageState();
}

class _WorkoutSessionPageState extends State<WorkoutSessionPage>
    with WidgetsBindingObserver {
  Timer? _ticker;
  Workout? _workout;
  bool _countdownNotified = false;
  final _clock = const WorkoutClock();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _reload();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
      _maybeNotifyCountdown();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _reload();
    }
  }

  Future<void> _reload() async {
    final workout = await context.read<AppState>().workouts.getById(widget.workoutId);
    if (mounted) setState(() => _workout = workout);
  }

  int get _elapsed {
    final workout = _workout;
    if (workout == null) return 0;
    return context.read<AppState>().workouts.liveDurationSec(workout);
  }

  Future<void> _maybeNotifyCountdown() async {
    final workout = _workout;
    if (workout == null ||
        workout.timerMode != TimerMode.countDown ||
        workout.countdownTargetSec == null ||
        _countdownNotified) {
      return;
    }
    if (_clock.countdownFinished(
      targetSec: workout.countdownTargetSec!,
      elapsedSec: _elapsed,
    )) {
      _countdownNotified = true;
      await context.read<AppState>().notifications.showTimerFinished(workout.title);
    }
  }

  @override
  Widget build(BuildContext context) {
    final workout = _workout;
    if (workout == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final elapsed = _elapsed;
    final display = workout.timerMode == TimerMode.countDown &&
            workout.countdownTargetSec != null
        ? _clock.remainingCountdownSec(
            targetSec: workout.countdownTargetSec!,
            elapsedSec: elapsed,
          )
        : elapsed;
    return Scaffold(
      appBar: AppBar(
        title: Text(workout.title),
        actions: [
          TextButton(onPressed: _finish, child: const Text('结束')),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SizedBox(height: 12),
          Text(
            formatDuration(display),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.displayMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            workout.timerMode == TimerMode.countDown ? '倒计时' : '正计时',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () async {
              final state = context.read<AppState>();
              if (workout.isPaused) {
                await state.workouts.resume(workout.id);
              } else {
                await state.workouts.pause(workout.id);
              }
              await _reload();
            },
            child: Text(workout.isPaused ? '继续' : '暂停'),
          ),
          const SizedBox(height: 16),
          for (final item in workout.items) _SessionItemCard(item: item, onChanged: _reload),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () async {
              final selected = await Navigator.push<List<Exercise>>(
                context,
                MaterialPageRoute(
                  builder: (_) => const ExercisePickerPage(startAfterPick: false),
                ),
              );
              if (selected == null || !context.mounted) return;
              final state = context.read<AppState>();
              for (final exercise in selected) {
                await state.workouts.addExercise(workout.id, exercise);
              }
              await _reload();
            },
            child: const Text('添加动作'),
          ),
        ],
      ),
    );
  }

  Future<void> _finish() async {
    final state = context.read<AppState>();
    var workout = await state.workouts.getById(widget.workoutId);
    if (workout == null || !mounted) return;
    if (workout.isPaused) {
      await state.workouts.resume(workout.id);
      workout = await state.workouts.getById(widget.workoutId);
    }
    if (workout == null || !mounted) return;
    final duration = state.workouts.liveDurationSec(workout);
    final weight = await state.estimateWeight();
    final estimate = await state.workouts.estimateCalories(
      workout: workout,
      durationSec: duration,
      weightKg: weight,
    );
    if (!mounted) return;
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => WorkoutFinishPage(
          workout: workout!,
          durationSec: duration,
          estimateKcal: estimate,
        ),
      ),
    );
    if (saved == true && mounted) Navigator.pop(context);
  }
}

class _SessionItemCard extends StatefulWidget {
  const _SessionItemCard({required this.item, required this.onChanged});

  final WorkoutItem item;
  final Future<void> Function() onChanged;

  @override
  State<_SessionItemCard> createState() => _SessionItemCardState();
}

class _SessionItemCardState extends State<_SessionItemCard> {
  final _reps = TextEditingController();
  final _weight = TextEditingController();
  final _distance = TextEditingController();
  MeasureType _measureType = MeasureType.duration;

  @override
  void initState() {
    super.initState();
    _loadMeasureType();
  }

  Future<void> _loadMeasureType() async {
    final exercise = await context.read<AppState>().exercises.getById(
      widget.item.exerciseId,
    );
    if (exercise != null && mounted) {
      setState(() => _measureType = exercise.measureType);
    }
  }

  @override
  void dispose() {
    _reps.dispose();
    _weight.dispose();
    _distance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final showSets = _measureType != MeasureType.duration;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.exerciseNameSnapshot, style: Theme.of(context).textTheme.titleMedium),
            if (showSets)
              for (final set in item.sets)
                Text(
                  '第${set.setIndex}组  ${formatNumber(set.weightKg)} kg × ${set.reps ?? '—'}',
                ),
            if (showSets) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _weight,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: '重量 kg'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _reps,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: '次数'),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            TextField(
              controller: _distance,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: '距离 米（可选）'),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                if (showSets) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        await context.read<AppState>().workouts.addSet(
                          workoutItemId: item.id,
                          reps: parseInt(_reps.text),
                          weightKg: parseDouble(_weight.text),
                        );
                        _reps.clear();
                        await widget.onChanged();
                      },
                      child: const Text('记一组'),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      final meters = parseDouble(_distance.text);
                      if (meters == null) return;
                      await context.read<AppState>().workouts.updateItem(
                        itemId: item.id,
                        distanceM: meters,
                      );
                      await widget.onChanged();
                    },
                    child: const Text('保存距离'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class WorkoutFinishPage extends StatefulWidget {
  const WorkoutFinishPage({
    super.key,
    required this.workout,
    required this.durationSec,
    required this.estimateKcal,
  });

  final Workout workout;
  final int durationSec;
  final double? estimateKcal;

  @override
  State<WorkoutFinishPage> createState() => _WorkoutFinishPageState();
}

class _WorkoutFinishPageState extends State<WorkoutFinishPage> {
  late final TextEditingController _minutes;
  late final TextEditingController _kcal;
  final _note = TextEditingController();
  late CalorieSource _source;

  @override
  void initState() {
    super.initState();
    _minutes = TextEditingController(
      text: (widget.durationSec / 60).toStringAsFixed(1),
    );
    _kcal = TextEditingController(
      text: widget.estimateKcal == null
          ? ''
          : widget.estimateKcal!.toStringAsFixed(0),
    );
    _source = widget.estimateKcal == null
        ? CalorieSource.manual
        : CalorieSource.estimate;
  }

  @override
  void dispose() {
    _minutes.dispose();
    _kcal.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('确认训练')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _minutes,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: '时长（分钟）'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _kcal,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: '消耗（千卡）',
              helperText: widget.estimateKcal == null
                  ? '没有体重或 MET，请手填。可在「我的」里补体重。'
                  : '估算值可改，改完后记为手动',
            ),
            onChanged: (_) {
              if (widget.estimateKcal != null &&
                  parseDouble(_kcal.text) !=
                      double.parse(widget.estimateKcal!.toStringAsFixed(0))) {
                setState(() => _source = CalorieSource.manual);
              }
            },
          ),
          const SizedBox(height: 8),
          SourceChip(source: _source),
          const SizedBox(height: 12),
          TextField(
            controller: _note,
            decoration: const InputDecoration(labelText: '备注（可选）'),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () async {
              final minutes = parseDouble(_minutes.text) ?? 0;
              final kcal = parseDouble(_kcal.text);
              await context.read<AppState>().workouts.complete(
                workoutId: widget.workout.id,
                durationSec: (minutes * 60).round(),
                caloriesKcal: kcal,
                calorieSource: kcal == null ? CalorieSource.manual : _source,
                note: _note.text.trim().isEmpty ? null : _note.text.trim(),
              );
              if (context.mounted) Navigator.pop(context, true);
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }
}

class WorkoutDetailPage extends StatelessWidget {
  const WorkoutDetailPage({super.key, required this.workoutId});

  final String workoutId;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return FutureBuilder(
      key: ValueKey(state.generation),
      future: state.workouts.getById(workoutId),
      builder: (context, snapshot) {
        final workout = snapshot.data;
        if (workout == null) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        return Scaffold(
          appBar: AppBar(
            title: const Text('训练详情'),
            actions: [
              IconButton(
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => BackfillWorkoutPage(existing: workout),
                    ),
                  );
                  state.bump();
                },
                icon: const Icon(Icons.edit),
              ),
              IconButton(
                onPressed: () async {
                  final ok = await confirmDelete(context, '删除这次训练？');
                  if (!ok) return;
                  await state.workouts.delete(workout.id);
                  if (context.mounted) Navigator.pop(context);
                },
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(workout.title, style: Theme.of(context).textTheme.headlineSmall),
              Text(formatDateTime(workout.startedAt)),
              const SizedBox(height: 12),
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('时长  ${formatMinutes(workout.durationSec)}'),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text('消耗  ${kcalLabel(workout.caloriesKcal)}'),
                        const SizedBox(width: 8),
                        SourceChip(source: workout.calorieSource),
                      ],
                    ),
                    if (workout.note != null) Text('备注  ${workout.note}'),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              for (final item in workout.items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.exerciseNameSnapshot),
                        if (item.distanceM != null)
                          Text('距离 ${formatNumber(item.distanceM)} 米'),
                        for (final set in item.sets)
                          Text(
                            '第${set.setIndex}组  ${formatNumber(set.weightKg)} kg × ${set.reps ?? '—'}',
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class BackfillWorkoutPage extends StatefulWidget {
  const BackfillWorkoutPage({super.key, this.existing});

  final Workout? existing;

  @override
  State<BackfillWorkoutPage> createState() => _BackfillWorkoutPageState();
}

class _BackfillWorkoutPageState extends State<BackfillWorkoutPage> {
  late DateTime _startedAt;
  late final TextEditingController _minutes;
  late final TextEditingController _kcal;
  late final TextEditingController _note;
  List<Exercise> _selected = [];
  CalorieSource _source = CalorieSource.estimate;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _startedAt = existing?.startedAt ?? DateTime.now().subtract(const Duration(days: 1));
    _minutes = TextEditingController(
      text: existing == null ? '30' : (existing.durationSec / 60).toStringAsFixed(0),
    );
    _kcal = TextEditingController(
      text: existing?.caloriesKcal?.toStringAsFixed(0) ?? '',
    );
    _note = TextEditingController(text: existing?.note ?? '');
    _source = existing?.calorieSource ?? CalorieSource.estimate;
  }

  @override
  void dispose() {
    _minutes.dispose();
    _kcal.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.existing == null ? '补记训练' : '编辑训练')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('开始时间'),
            subtitle: Text(formatDateTime(_startedAt)),
            onTap: () async {
              final date = await showDatePicker(
                context: context,
                initialDate: _startedAt,
                firstDate: DateTime(2020),
                lastDate: DateTime.now().add(const Duration(days: 1)),
              );
              if (date == null || !context.mounted) return;
              final time = await showTimePicker(
                context: context,
                initialTime: TimeOfDay.fromDateTime(_startedAt),
              );
              setState(() {
                _startedAt = DateTime(
                  date.year,
                  date.month,
                  date.day,
                  time?.hour ?? _startedAt.hour,
                  time?.minute ?? _startedAt.minute,
                );
              });
            },
          ),
          if (widget.existing == null)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('动作'),
              subtitle: Text(
                _selected.isEmpty
                    ? '请选择'
                    : _selected.map((e) => e.name).join('、'),
              ),
              onTap: () async {
                final selected = await Navigator.push<List<Exercise>>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ExercisePickerPage(startAfterPick: false),
                  ),
                );
                if (selected != null) setState(() => _selected = selected);
              },
            ),
          TextField(
            controller: _minutes,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: '时长（分钟）'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _kcal,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: '消耗（千卡，可空则估算）'),
            onChanged: (_) => setState(() => _source = CalorieSource.manual),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _note,
            decoration: const InputDecoration(labelText: '备注（可选）'),
          ),
          const SizedBox(height: 24),
          FilledButton(onPressed: _save, child: const Text('保存')),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final state = context.read<AppState>();
    final minutes = parseDouble(_minutes.text) ?? 0;
    final durationSec = (minutes * 60).round();
    var kcal = parseDouble(_kcal.text);
    var source = _source;
    if (widget.existing != null) {
      if (kcal == null) {
        kcal = await state.workouts.estimateCalories(
          workout: widget.existing!,
          durationSec: durationSec,
          weightKg: await state.estimateWeight(),
        );
        source = kcal == null ? CalorieSource.manual : CalorieSource.estimate;
      }
      await state.workouts.updateCompleted(
        workoutId: widget.existing!.id,
        startedAt: _startedAt,
        durationSec: durationSec,
        caloriesKcal: kcal,
        calorieSource: source,
        note: _note.text.trim().isEmpty ? null : _note.text.trim(),
      );
    } else {
      if (_selected.isEmpty) {
        showMessage(context, '请选择动作');
        return;
      }
      if (kcal == null) {
        final temp = Workout(
          id: '',
          startedAt: _startedAt,
          durationSec: durationSec,
          pausedAccumulatedSec: 0,
          timerMode: TimerMode.countUp,
          status: WorkoutStatus.completed,
          createdAt: _startedAt,
          updatedAt: _startedAt,
          items: [
            for (var i = 0; i < _selected.length; i++)
              WorkoutItem(
                id: '',
                workoutId: '',
                exerciseId: _selected[i].id,
                exerciseNameSnapshot: _selected[i].name,
                sortOrder: i,
              ),
          ],
        );
        kcal = await state.workouts.estimateCalories(
          workout: temp,
          durationSec: durationSec,
          weightKg: await state.estimateWeight(),
        );
        source = kcal == null ? CalorieSource.manual : CalorieSource.estimate;
      }
      await state.workouts.backfill(
        startedAt: _startedAt,
        durationSec: durationSec,
        selected: _selected,
        caloriesKcal: kcal,
        calorieSource: source,
        note: _note.text.trim().isEmpty ? null : _note.text.trim(),
      );
    }
    if (mounted) Navigator.pop(context);
  }
}

class ExerciseLibraryPage extends StatelessWidget {
  const ExerciseLibraryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('动作库')),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ExerciseEditPage()),
          );
          state.bump();
        },
        child: const Icon(Icons.add),
      ),
      body: FutureBuilder(
        key: ValueKey(state.generation),
        future: state.exercises.list(),
        builder: (context, snapshot) {
          final items = snapshot.data ?? const <Exercise>[];
          return ListView(
            children: [
              for (final exercise in items)
                ListTile(
                  title: Text(exercise.name),
                  subtitle: Text(
                    '${exercise.category.label} · MET ${formatNumber(exercise.defaultMet)}',
                  ),
                  trailing: exercise.isFavorite ? const Icon(Icons.star) : null,
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ExerciseEditPage(exercise: exercise),
                      ),
                    );
                    state.bump();
                  },
                ),
            ],
          );
        },
      ),
    );
  }
}

class ExerciseEditPage extends StatefulWidget {
  const ExerciseEditPage({super.key, this.exercise});

  final Exercise? exercise;

  @override
  State<ExerciseEditPage> createState() => _ExerciseEditPageState();
}

class _ExerciseEditPageState extends State<ExerciseEditPage> {
  late final TextEditingController _name;
  late final TextEditingController _met;
  late final TextEditingController _note;
  late ExerciseCategory _category;
  late MeasureType _measureType;
  late bool _favorite;

  @override
  void initState() {
    super.initState();
    final exercise = widget.exercise;
    _name = TextEditingController(text: exercise?.name ?? '');
    _met = TextEditingController(text: exercise?.defaultMet?.toString() ?? '');
    _note = TextEditingController(text: exercise?.note ?? '');
    _category = exercise?.category ?? ExerciseCategory.other;
    _measureType = exercise?.measureType ?? MeasureType.duration;
    _favorite = exercise?.isFavorite ?? false;
  }

  @override
  void dispose() {
    _name.dispose();
    _met.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.exercise == null ? '新建动作' : '编辑动作'),
        actions: [
          if (widget.exercise != null)
            IconButton(
              onPressed: () async {
                final ok = await confirmDelete(context, '归档这个动作？历史训练仍会保留名称。');
                if (!ok || !context.mounted) return;
                await context.read<AppState>().exercises.archive(widget.exercise!.id);
                if (context.mounted) Navigator.pop(context);
              },
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(controller: _name, decoration: const InputDecoration(labelText: '名称')),
          const SizedBox(height: 12),
          DropdownButtonFormField<ExerciseCategory>(
            initialValue: _category,
            decoration: const InputDecoration(labelText: '类型'),
            items: [
              for (final value in ExerciseCategory.values)
                DropdownMenuItem(value: value, child: Text(value.label)),
            ],
            onChanged: (value) => setState(() => _category = value ?? _category),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<MeasureType>(
            initialValue: _measureType,
            decoration: const InputDecoration(labelText: '计量方式'),
            items: [
              for (final value in MeasureType.values)
                DropdownMenuItem(value: value, child: Text(value.label)),
            ],
            onChanged: (value) => setState(() => _measureType = value ?? _measureType),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _met,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'MET（可空）'),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('常用'),
            value: _favorite,
            onChanged: (value) => setState(() => _favorite = value),
          ),
          TextField(controller: _note, decoration: const InputDecoration(labelText: '备注')),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () async {
              if (_name.text.trim().isEmpty) {
                showMessage(context, '请填写名称');
                return;
              }
              await context.read<AppState>().exercises.save(
                id: widget.exercise?.id,
                name: _name.text,
                category: _category,
                measureType: _measureType,
                defaultMet: parseDouble(_met.text),
                isFavorite: _favorite,
                note: _note.text.trim().isEmpty ? null : _note.text.trim(),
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
