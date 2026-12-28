import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../data/models/enums.dart';
import '../../data/models/records.dart';
import '../../shared/calorie_estimator.dart';
import '../../shared/formatters.dart';
import '../../shared/widgets.dart';

Future<void> openMealEditor(
  BuildContext context, {
  required DateTime day,
  required MealType mealType,
}) async {
  await Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => MealEditorPage(day: day, mealType: mealType),
    ),
  );
  if (context.mounted) context.read<AppState>().bump();
}

class DietHomePage extends StatefulWidget {
  const DietHomePage({super.key});

  @override
  State<DietHomePage> createState() => _DietHomePageState();
}

class _DietHomePageState extends State<DietHomePage> {
  DateTime _day = dateOnly(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('饮食')),
      body: FutureBuilder(
        key: ValueKey('${state.generation}-$_day'),
        future: () async {
          final meals = await state.meals.forDay(_day);
          final intake = meals.fold<double>(0, (sum, meal) => sum + meal.totalKcal);
          return (meals, intake);
        }(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final meals = snapshot.data!.$1;
          final intake = snapshot.data!.$2;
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
                    Text('今日摄入', style: Theme.of(context).textTheme.bodySmall),
                    Text(
                      formatKcal(intake),
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: intakeColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Text('千卡'),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              for (final meal in meals) ...[
                InkWell(
                  onTap: () => openMealEditor(
                    context,
                    day: _day,
                    mealType: meal.mealType,
                  ),
                  child: SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              state.currentSettings.mealLabel(meal.mealType),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          TextButton(
                            onPressed: () => openMealEditor(
                              context,
                              day: _day,
                              mealType: meal.mealType,
                            ),
                            child: Text(meal.items.isEmpty ? '记录' : '编辑'),
                          ),
                        ],
                      ),
                      if (meal.items.isEmpty)
                        const Text('未记录')
                      else ...[
                        for (final item in meal.items)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${item.nameSnapshot}  ${formatNumber(item.amount)} ${item.unit}',
                                  ),
                                ),
                                Text(formatKcal(item.kcal)),
                              ],
                            ),
                          ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text('小计 ${formatKcal(meal.totalKcal)}'),
                        ),
                      ],
                    ],
                  ),
                ),
                ),
                const SizedBox(height: 8),
              ],
              Row(
                children: [
                  TextButton(
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const FoodLibraryPage()),
                      );
                      state.bump();
                    },
                    child: const Text('食物库'),
                  ),
                  TextButton(
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const DietCalendarPage()),
                      );
                      state.bump();
                    },
                    child: const Text('饮食日历'),
                  ),
                  TextButton(
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const FoodSearchPage()),
                      );
                    },
                    child: const Text('搜索'),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class MealEditorPage extends StatefulWidget {
  const MealEditorPage({super.key, required this.day, required this.mealType});

  final DateTime day;
  final MealType mealType;

  @override
  State<MealEditorPage> createState() => _MealEditorPageState();
}

class _MealEditorPageState extends State<MealEditorPage> {
  final _search = TextEditingController();
  final _items = <DraftMealItem>[];
  List<Food> _recent = [];
  List<Food> _results = [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final state = context.read<AppState>();
    final meals = await state.meals.forDay(widget.day);
    final meal = meals.firstWhere((item) => item.mealType == widget.mealType);
    _items
      ..clear()
      ..addAll(
        meal.items.map(
          (item) => DraftMealItem(
            foodId: item.foodId,
            name: item.nameSnapshot,
            amount: item.amount,
            unit: item.unit,
            kcal: item.kcal,
            proteinG: item.proteinG,
            carbG: item.carbG,
            fatG: item.fatG,
          ),
        ),
      );
    _recent = await state.foods.recent();
    _results = await state.foods.list();
    if (mounted) setState(() => _loaded = true);
  }

  Future<void> _runSearch(String value) async {
    final state = context.read<AppState>();
    _results = await state.foods.search(value);
    setState(() {});
  }

  Future<void> _addFood(Food food) async {
    final draft = await showModalBottomSheet<DraftMealItem>(
      context: context,
      isScrollControlled: true,
      builder: (_) => FoodAmountSheet(food: food),
    );
    if (draft == null) return;
    setState(() => _items.add(draft));
    await _loadKeepDrafts();
  }

  Future<void> _loadKeepDrafts() async {
    final state = context.read<AppState>();
    _recent = await state.foods.recent();
    _results = await state.foods.search(_search.text);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final total = _items.fold<double>(0, (sum, item) => sum + item.kcal);
    final protein = _sum(_items.map((e) => e.proteinG));
    final carb = _sum(_items.map((e) => e.carbG));
    final fat = _sum(_items.map((e) => e.fatG));
    return Scaffold(
      appBar: AppBar(
        title: Text(state.currentSettings.mealLabel(widget.mealType)),
        actions: [
          TextButton(
            onPressed: !_loaded
                ? null
                : () async {
                    await state.meals.saveMeal(
                      day: widget.day,
                      mealType: widget.mealType,
                      items: _items,
                    );
                    if (context.mounted) Navigator.pop(context);
                  },
            child: const Text('保存'),
          ),
        ],
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextField(
                  controller: _search,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: '搜索食物',
                  ),
                  onChanged: _runSearch,
                ),
                const SizedBox(height: 12),
                Text('已添加', style: Theme.of(context).textTheme.titleMedium),
                if (_items.isEmpty) const Text('还没有食物'),
                for (var i = 0; i < _items.length; i++)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(_items[i].name),
                    subtitle: Text(
                      '${formatNumber(_items[i].amount)} ${_items[i].unit}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(formatKcal(_items[i].kcal)),
                        IconButton(
                          onPressed: () => setState(() => _items.removeAt(i)),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                Text('最近', style: Theme.of(context).textTheme.titleMedium),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final food in _recent)
                      ActionChip(
                        label: Text(food.name),
                        onPressed: () => _addFood(food),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text('全部食物', style: Theme.of(context).textTheme.titleMedium),
                if (_results.isEmpty)
                  ListTile(
                    title: const Text('没有找到。新建这个食物'),
                    onTap: () async {
                      final created = await Navigator.push<Food>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => FoodEditPage(initialName: _search.text),
                        ),
                      );
                      if (created != null) await _addFood(created);
                    },
                  ),
                for (final food in _results)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(food.name),
                    subtitle: Text(
                      '${formatKcal(food.kcalPerDefault)} 千卡 / ${formatNumber(food.defaultAmount)}${food.defaultUnit}',
                    ),
                    onTap: () => _addFood(food),
                  ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () async {
                    final kcal = TextEditingController();
                    final name = TextEditingController(text: '未命名');
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('只记热量'),
                        content: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextField(
                              controller: name,
                              decoration: const InputDecoration(labelText: '名称'),
                            ),
                            TextField(
                              controller: kcal,
                              keyboardType: const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: const InputDecoration(labelText: '千卡'),
                            ),
                          ],
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('取消'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text('加入'),
                          ),
                        ],
                      ),
                    );
                    if (ok == true) {
                      final value = parseDouble(kcal.text);
                      if (value != null) {
                        setState(() {
                          _items.add(
                            DraftMealItem(
                              name: name.text.trim().isEmpty ? '未命名' : name.text.trim(),
                              amount: 1,
                              unit: '份',
                              kcal: value,
                            ),
                          );
                        });
                      }
                    }
                  },
                  child: const Text('只记热量'),
                ),
                const SizedBox(height: 16),
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('本餐合计  ${formatKcal(total)} 千卡'),
                      Text(
                        '蛋白 ${formatNumber(protein)}  碳水 ${formatNumber(carb)}  脂肪 ${formatNumber(fat)}',
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  double? _sum(Iterable<double?> values) {
    final present = values.whereType<double>().toList();
    if (present.isEmpty) return null;
    return present.fold<double>(0, (sum, value) => sum + value);
  }
}

class FoodAmountSheet extends StatefulWidget {
  const FoodAmountSheet({super.key, required this.food});

  final Food food;

  @override
  State<FoodAmountSheet> createState() => _FoodAmountSheetState();
}

class _FoodAmountSheetState extends State<FoodAmountSheet> {
  late final TextEditingController _amount;
  final _math = const FoodMath();
  Food? _food;

  @override
  void initState() {
    super.initState();
    _food = widget.food;
    _amount = TextEditingController(text: widget.food.defaultAmount.toString());
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final food = _food ?? widget.food;
    final amount = parseDouble(_amount.text) ?? food.defaultAmount;
    final kcal = _math.scale(
      perDefault: food.kcalPerDefault,
      defaultAmount: food.defaultAmount,
      amount: amount,
    );
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(food.name, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          TextField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: '份量  ${food.defaultUnit}'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          Text('热量  ${formatKcal(kcal)} 千卡'),
          TextButton(
            onPressed: () async {
              final updated = await Navigator.push<Food>(
                context,
                MaterialPageRoute(builder: (_) => FoodEditPage(food: food)),
              );
              if (updated != null) setState(() => _food = updated);
            },
            child: const Text('编辑该食物的营养'),
          ),
          FilledButton(
            onPressed: () {
              final current = _food ?? widget.food;
              final qty = parseDouble(_amount.text) ?? current.defaultAmount;
              Navigator.pop(
                context,
                DraftMealItem(
                  foodId: current.id,
                  name: current.name,
                  amount: qty,
                  unit: current.defaultUnit,
                  kcal: _math.scale(
                    perDefault: current.kcalPerDefault,
                    defaultAmount: current.defaultAmount,
                    amount: qty,
                  ),
                  proteinG: _math.scaleOptional(
                    perDefault: current.proteinG,
                    defaultAmount: current.defaultAmount,
                    amount: qty,
                  ),
                  carbG: _math.scaleOptional(
                    perDefault: current.carbG,
                    defaultAmount: current.defaultAmount,
                    amount: qty,
                  ),
                  fatG: _math.scaleOptional(
                    perDefault: current.fatG,
                    defaultAmount: current.defaultAmount,
                    amount: qty,
                  ),
                ),
              );
            },
            child: const Text('加入本餐'),
          ),
        ],
      ),
    );
  }
}

class FoodLibraryPage extends StatelessWidget {
  const FoodLibraryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('食物库')),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const FoodEditPage()),
          );
          state.bump();
        },
        child: const Icon(Icons.add),
      ),
      body: FutureBuilder(
        key: ValueKey(state.generation),
        future: state.foods.list(),
        builder: (context, snapshot) {
          final items = snapshot.data ?? const <Food>[];
          return ListView(
            children: [
              for (final food in items)
                ListTile(
                  title: Text(food.name),
                  subtitle: Text(
                    '${formatKcal(food.kcalPerDefault)} 千卡 / ${formatNumber(food.defaultAmount)}${food.defaultUnit}',
                  ),
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => FoodEditPage(food: food)),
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

class FoodEditPage extends StatefulWidget {
  const FoodEditPage({super.key, this.food, this.initialName});

  final Food? food;
  final String? initialName;

  @override
  State<FoodEditPage> createState() => _FoodEditPageState();
}

class _FoodEditPageState extends State<FoodEditPage> {
  late final TextEditingController _name;
  late final TextEditingController _amount;
  late final TextEditingController _unit;
  late final TextEditingController _kcal;
  late final TextEditingController _protein;
  late final TextEditingController _carb;
  late final TextEditingController _fat;
  late final TextEditingController _note;

  @override
  void initState() {
    super.initState();
    final food = widget.food;
    _name = TextEditingController(text: food?.name ?? widget.initialName ?? '');
    _amount = TextEditingController(text: (food?.defaultAmount ?? 100).toString());
    _unit = TextEditingController(text: food?.defaultUnit ?? 'g');
    _kcal = TextEditingController(text: food?.kcalPerDefault.toString() ?? '');
    _protein = TextEditingController(text: food?.proteinG?.toString() ?? '');
    _carb = TextEditingController(text: food?.carbG?.toString() ?? '');
    _fat = TextEditingController(text: food?.fatG?.toString() ?? '');
    _note = TextEditingController(text: food?.note ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _unit.dispose();
    _kcal.dispose();
    _protein.dispose();
    _carb.dispose();
    _fat.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.food == null ? '新建食物' : '编辑食物'),
        actions: [
          if (widget.food != null)
            IconButton(
              onPressed: () async {
                final ok = await confirmDelete(context, '归档这个食物？历史餐次仍保留当时数字。');
                if (!ok || !context.mounted) return;
                await context.read<AppState>().foods.archive(widget.food!.id);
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
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _amount,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: '默认份量'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _unit,
                  decoration: const InputDecoration(labelText: '单位'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _kcal,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: '热量（千卡，必填）'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _protein,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: '蛋白质 克（可选）'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _carb,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: '碳水 克（可选）'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _fat,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: '脂肪 克（可选）'),
          ),
          const SizedBox(height: 12),
          TextField(controller: _note, decoration: const InputDecoration(labelText: '备注')),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () async {
              final kcal = parseDouble(_kcal.text);
              final amount = parseDouble(_amount.text);
              if (_name.text.trim().isEmpty || kcal == null || amount == null) {
                showMessage(context, '名称、份量和热量必填');
                return;
              }
              final saved = await context.read<AppState>().foods.save(
                id: widget.food?.id,
                name: _name.text,
                defaultAmount: amount,
                defaultUnit: _unit.text.trim().isEmpty ? 'g' : _unit.text.trim(),
                kcalPerDefault: kcal,
                proteinG: parseDouble(_protein.text),
                carbG: parseDouble(_carb.text),
                fatG: parseDouble(_fat.text),
                note: _note.text.trim().isEmpty ? null : _note.text.trim(),
              );
              if (context.mounted) Navigator.pop(context, saved);
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }
}

class DietCalendarPage extends StatefulWidget {
  const DietCalendarPage({super.key});

  @override
  State<DietCalendarPage> createState() => _DietCalendarPageState();
}

class _DietCalendarPageState extends State<DietCalendarPage> {
  DateTime _day = dateOnly(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('饮食日历')),
      body: FutureBuilder(
        key: ValueKey('${state.generation}-$_day'),
        future: state.meals.forDay(_day),
        builder: (context, snapshot) {
          final meals = snapshot.data ?? const <Meal>[];
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              DateSwitcher(
                date: _day,
                onChanged: (value) => setState(() => _day = dateOnly(value)),
              ),
              CalendarDatePicker(
                initialDate: _day,
                firstDate: DateTime(2020),
                lastDate: DateTime.now().add(const Duration(days: 365)),
                onDateChanged: (value) => setState(() => _day = dateOnly(value)),
              ),
              for (final meal in meals)
                ListTile(
                  title: Text(state.currentSettings.mealLabel(meal.mealType)),
                  subtitle: Text(meal.summary),
                  trailing: Text(formatKcal(meal.totalKcal)),
                  onTap: () => openMealEditor(
                    context,
                    day: _day,
                    mealType: meal.mealType,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class FoodSearchPage extends StatefulWidget {
  const FoodSearchPage({super.key});

  @override
  State<FoodSearchPage> createState() => _FoodSearchPageState();
}

class _FoodSearchPageState extends State<FoodSearchPage> {
  final _query = TextEditingController();
  List<Food> _foods = [];
  List<FoodSearchHit> _hits = [];

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search(String value) async {
    final state = context.read<AppState>();
    _foods = await state.foods.search(value);
    _hits = await state.meals.searchHistory(value);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('搜索食物')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _query,
            decoration: const InputDecoration(hintText: '例如 鸡胸'),
            onChanged: _search,
          ),
          const SizedBox(height: 12),
          Text('食物库', style: Theme.of(context).textTheme.titleMedium),
          for (final food in _foods)
            ListTile(
              title: Text(food.name),
              subtitle: Text('${formatKcal(food.kcalPerDefault)} 千卡'),
            ),
          const SizedBox(height: 12),
          Text('历史餐次', style: Theme.of(context).textTheme.titleMedium),
          if (_hits.isEmpty) const Text('没有匹配的历史记录'),
          for (final hit in _hits)
            ListTile(
              title: Text(hit.item.nameSnapshot),
              subtitle: Text(
                '${formatDayTitle(hit.date)}  ${state.currentSettings.mealLabel(hit.mealType)}',
              ),
              trailing: Text(formatKcal(hit.item.kcal)),
              onTap: () => openMealEditor(
                context,
                day: hit.date,
                mealType: hit.mealType,
              ),
            ),
        ],
      ),
    );
  }
}
