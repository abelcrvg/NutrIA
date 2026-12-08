import 'package:flutter/material.dart';

import '../models/meal_feedback.dart';
import '../models/meal_log.dart';
import '../supabase_config.dart';
import '../theme.dart';
import 'barcode_scanner_page.dart';
import 'meal_adjustment_page.dart';
import 'meal_entry.dart';
import 'profile_edit_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tab = 0;
  bool _loading = true;
  bool _waterLoading = true;
  bool _profileLoading = true;
  List<MealLog> _meals = [];
  List<Map<String, dynamic>> _waterLogs = [];
  Map<String, dynamic>? _profile;
  String? _mealsError;
  String? _waterError;
  String? _profileError;
  String? _deletingMealId;

  int get _calorieGoal => _metadataGoal('calorie_goal', 2100);
  int get _waterGoal => _metadataGoal('water_goal_ml', 2000);

  int _metadataGoal(String key, int fallback) {
    final value = supabase.auth.currentUser?.userMetadata?[key];
    final parsed = value is num
        ? value.round()
        : int.tryParse(value?.toString() ?? '');
    return parsed == null || parsed <= 0 ? fallback : parsed;
  }

  String get _name {
    final profileName = _profile?['full_name']?.toString().trim();
    if (profileName != null && profileName.isNotEmpty) return profileName;
    final metadataName =
        supabase.auth.currentUser?.userMetadata?['full_name']?.toString().trim();
    return metadataName?.isNotEmpty == true ? metadataName! : 'Tudo bem por aí?';
  }

  String get _initial =>
      _name.trim().isEmpty ? 'N' : _name.trim()[0].toUpperCase();

  String _formatGoal(int value) {
    final text = value.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < text.length; i++) {
      if (i > 0 && (text.length - i) % 3 == 0) buffer.write('.');
      buffer.write(text[i]);
    }
    return buffer.toString();
  }

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    await Future.wait([_loadMeals(), _loadWater(), _loadProfile()]);
  }

  Future<void> _loadMeals() async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) throw StateError('Usuário não autenticado.');
      final rows = await supabase
          .from('meals')
          .select(
            'id,meal_name,meal_type,created_at,calories,protein_g,carbs_g,fat_g,ingredients',
          )
          .eq('user_id', user.id)
          .order('created_at', ascending: false)
          .limit(100);
      if (!mounted) return;
      setState(() {
        _meals = (rows as List)
            .map((row) => MealLog.fromMap(Map<String, dynamic>.from(row)))
            .toList();
        _loading = false;
        _mealsError = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _mealsError = 'Não foi possível carregar suas refeições.';
      });
    }
  }

  DateTime _startOfTodayUtc() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day).toUtc();
  }

  Future<void> _loadWater() async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) throw StateError('Usuário não autenticado.');
      final start = _startOfTodayUtc();
      final end = start.add(const Duration(days: 1));
      final rows = await supabase
          .from('water_logs')
          .select('id,amount_ml,consumed_at')
          .eq('user_id', user.id)
          .gte('consumed_at', start.toIso8601String())
          .lt('consumed_at', end.toIso8601String())
          .order('consumed_at', ascending: false);
      if (!mounted) return;
      setState(() {
        _waterLogs = (rows as List)
            .map((row) => Map<String, dynamic>.from(row))
            .toList();
        _waterLoading = false;
        _waterError = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _waterLoading = false;
        _waterError = 'Não foi possível carregar sua hidratação.';
      });
    }
  }

  Future<void> _loadProfile() async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) throw StateError('Usuário não autenticado.');
      final row = await supabase
          .from('profiles')
          .select('full_name,height_cm,weight_kg,goal')
          .eq('id', user.id)
          .maybeSingle();
      if (!mounted) return;
      setState(() {
        _profile = row == null ? null : Map<String, dynamic>.from(row);
        _profileLoading = false;
        _profileError = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _profileLoading = false;
        _profileError = 'Não foi possível carregar seu perfil.';
      });
    }
  }

  int get _water => _waterLogs.fold(
        0,
        (sum, row) => sum + ((row['amount_ml'] as num?)?.toInt() ?? 0),
      );

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _addWater(int amount) async {
    final user = supabase.auth.currentUser;
    if (user == null || _waterLoading) return;
    try {
      await supabase.from('water_logs').insert({
        'user_id': user.id,
        'amount_ml': amount,
        'consumed_at': DateTime.now().toUtc().toIso8601String(),
      });
      await _loadWater();
    } catch (_) {
      _showMessage('Não foi possível registrar a água. Tente novamente.');
    }
  }

  Future<void> _removeLastWater() async {
    final user = supabase.auth.currentUser;
    if (_waterLogs.isEmpty || user == null) return;
    try {
      await supabase
          .from('water_logs')
          .delete()
          .eq('id', _waterLogs.first['id'])
          .eq('user_id', user.id);
      await _loadWater();
    } catch (_) {
      _showMessage('Não foi possível desfazer o registro de água.');
    }
  }

  Future<void> _openMealEntry() async {
    final added = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const MealEntryPage()),
    );
    if (added == true) await _loadMeals();
  }

  Future<void> _openBarcodeScanner() async {
    final added = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const BarcodeScannerPage()),
    );
    if (added == true) await _loadMeals();
  }

  List<MealItemAnalysis> _itemsFromMeal(MealLog meal) {
    final ingredients = meal.ingredients ?? const [];
    return ingredients.whereType<Map>().map((raw) {
      final item = Map<String, dynamic>.from(raw);
      double number(String key) => (item[key] as num?)?.toDouble() ?? 0;
      final type = item['type']?.toString() ?? 'unknown';
      final savedQuantity = number('quantity');
      final savedUnit = item['unit']?.toString().trim();
      return MealItemAnalysis(
        name: type == 'processed'
            ? 'Ultraprocessado'
            : type == 'protein'
                ? 'Proteína'
                : type == 'carb'
                    ? 'Carboidrato'
                    : type == 'fiber'
                        ? 'Fibra'
                        : 'Alimento',
        foodName: item['name']?.toString() ?? 'Alimento',
        type: type,
        isWarning: item['is_warning'] == true,
        detail: item['detail']?.toString() ?? 'Alimento identificado.',
        quantity: savedQuantity > 0 ? savedQuantity : 1,
        unit: savedUnit == null || savedUnit.isEmpty ? 'porção' : savedUnit,
        actualCalories: number('calories'),
        actualProtein: number('protein'),
        actualCarbs: number('carbs'),
        actualFat: number('fat'),
        actualFiber: number('fiber'),
      );
    }).toList();
  }

  Future<void> _editMeal(MealLog meal) async {
    final items = _itemsFromMeal(meal);
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => items.isEmpty
            ? MealEntryPage(
                initialName: meal.name,
                initialMealType: meal.type,
                editingMealId: meal.id,
              )
            : MealAdjustmentPage(
                mealName: meal.name,
                mealType: meal.type,
                items: items,
                editingMealId: meal.id,
              ),
      ),
    );
    if (saved == true) await _loadMeals();
  }

  Future<void> _deleteMeal(MealLog meal) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Excluir refeição?'),
        content: Text(
          'A refeição "${meal.name}" será removida do seu diário. '
          'Essa ação não pode ser desfeita.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final user = supabase.auth.currentUser;
    if (user == null) {
      _showMessage('Entre na sua conta para excluir a refeição.');
      return;
    }
    setState(() => _deletingMealId = meal.id);
    try {
      await supabase
          .from('meals')
          .delete()
          .eq('id', meal.id)
          .eq('user_id', user.id);
      await _loadMeals();
      _showMessage('Refeição excluída.');
    } catch (_) {
      _showMessage('Não foi possível excluir a refeição. Tente novamente.');
    } finally {
      if (mounted) setState(() => _deletingMealId = null);
    }
  }

  Future<void> _openProfileEdit() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ProfileEditPage()),
    );
    if (saved == true) {
      await _loadProfile();
      if (mounted) setState(() {});
    }
  }

  String _dateKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  bool _sameDay(DateTime a, DateTime b) => _dateKey(a) == _dateKey(b);
  List<MealLog> _mealsForDay(DateTime day) =>
      _meals.where((meal) => _sameDay(meal.createdAt, day)).toList();
  List<MealLog> get _todayMeals => _mealsForDay(DateTime.now());
  num get _todayCalories =>
      _todayMeals.fold<num>(0, (sum, meal) => sum + (meal.calories ?? 0));

  List<String> get _loadErrors => [
        if (_mealsError != null) _mealsError!,
        if (_waterError != null) _waterError!,
        if (_profileError != null) _profileError!,
      ];

  Widget _errorCard() {
    final errors = _loadErrors;
    if (errors.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: NutrIACard(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.cloud_off_outlined, color: Colors.orange),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    errors.join('\n'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  const Text('Verifique sua conexão e tente novamente.'),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _loadAll,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Tentar novamente'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _tab,
          children: [_dashboard(), _progress(), _profilePage()],
        ),
      ),
      floatingActionButton: _tab == 0
          ? FloatingActionButton.extended(
              onPressed: _openMealEntry,
              icon: const Icon(Icons.add),
              label: const Text('Registrar'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() => _tab = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Início',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights),
            label: 'Progresso',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }

  Widget _mealTile(MealLog meal) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _MealTile(
        meal: meal,
        deleting: _deletingMealId == meal.id,
        onEdit: () => _editMeal(meal),
        onDelete: () => _deleteMeal(meal),
      ),
    );
  }

  Widget _dashboard() {
    final meals = _todayMeals;
    final calorieProgress =
        (_todayCalories / _calorieGoal).clamp(0.0, 1.0).toDouble();
    final waterProgress = (_water / _waterGoal).clamp(0.0, 1.0).toDouble();

    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 120),
        children: [
          _errorCard(),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Olá, $_name 👋',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Seu resumo de hoje',
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
              CircleAvatar(
                radius: 23,
                backgroundColor: NutriTheme.mint,
                child: Text(
                  _initial,
                  style: const TextStyle(
                    color: NutriTheme.green,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          NutrIACard(
            child: Column(
              children: [
                Row(
                  children: [
                    const NutrIABadge(
                      text: 'Hoje',
                      icon: Icons.today_outlined,
                    ),
                    const Spacer(),
                    Text(
                      'Meta ${_formatGoal(_calorieGoal)} kcal',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: 175,
                  height: 175,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.expand(
                        child: CircularProgressIndicator(
                          value: calorieProgress,
                          strokeWidth: 16,
                          strokeCap: StrokeCap.round,
                          backgroundColor: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                          color: NutriTheme.green,
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _todayCalories > 0
                                ? _todayCalories.toStringAsFixed(0)
                                : '—',
                            style: Theme.of(context)
                                .textTheme
                                .headlineMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w900,
                                  color: NutriTheme.greenDark,
                                ),
                          ),
                          Text(
                            _todayCalories > 0 ? 'kcal' : 'pendentes',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    _StatValue(label: 'Refeições', value: '${meals.length}'),
                    _StatValue(
                      label: 'Meta',
                      value: _formatGoal(_calorieGoal),
                    ),
                    _StatValue(label: 'Água', value: '$_water ml'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _openBarcodeScanner,
              icon: const Icon(Icons.qr_code_scanner_outlined),
              label: const Text('Escanear produto'),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Refeições de hoje',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              if (meals.isNotEmpty)
                TextButton(
                  onPressed: () => setState(() => _tab = 1),
                  child: const Text('Ver análise'),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (_loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(30),
                child: CircularProgressIndicator(),
              ),
            )
          else if (meals.isEmpty)
            _EmptyMealCard(onPressed: _openMealEntry)
          else
            ...meals.take(8).map(_mealTile),
          const SizedBox(height: 8),
          NutrIACard(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: Colors.blue.withValues(alpha: .10),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.water_drop_outlined,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Hidratação',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _waterLoading
                                ? 'Carregando...'
                                : '$_water ml de ${_formatGoal(_waterGoal)} ml hoje',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _waterLogs.isEmpty ? null : _removeLastWater,
                      tooltip: 'Desfazer último registro',
                      icon: const Icon(Icons.undo),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: waterProgress,
                    minHeight: 9,
                    backgroundColor:
                        Theme.of(context).colorScheme.surfaceContainerHighest,
                    color: Colors.blue,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _addWater(200),
                        child: const Text('+200 ml'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _addWater(250),
                        child: const Text('+250 ml'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _addWater(500),
                        child: const Text('+500 ml'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _progress() {
    final today = DateTime.now();
    final days = List.generate(
      7,
      (index) => DateTime(today.year, today.month, today.day - index),
    );
    final meals = days.expand(_mealsForDay).toList();
    final protein = meals
        .where(
          (meal) => (meal.ingredients ?? []).any(
            (item) => item is Map && item['type'] == 'protein',
          ),
        )
        .length;
    final fiber = meals
        .where(
          (meal) => (meal.ingredients ?? []).any(
            (item) => item is Map && item['type'] == 'fiber',
          ),
        )
        .length;
    final alerts = meals
        .where(
          (meal) => (meal.ingredients ?? []).any(
            (item) => item is Map && item['is_warning'] == true,
          ),
        )
        .length;
    final score = meals.isEmpty
        ? 0
        : ((protein / meals.length) * 35 +
                (fiber / meals.length) * 35 +
                (1 - alerts / meals.length) * 30)
            .round();

    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 40),
        children: [
          _errorCard(),
          Text(
            'Como você se alimentou?',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          const Text(
            'Uma leitura dos seus últimos 7 dias, baseada nos registros reais do diário.',
          ),
          const SizedBox(height: 18),
          NutrIACard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const NutrIABadge(
                  text: 'Últimos 7 dias',
                  icon: Icons.auto_graph_outlined,
                ),
                const SizedBox(height: 14),
                Text(
                  meals.isEmpty ? 'Ainda faltam registros' : '$score/100',
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: NutriTheme.greenDark,
                      ),
                ),
                const SizedBox(height: 8),
                if (meals.isEmpty)
                  const Text(
                    'Registre refeições para o NutrIA começar a identificar seus padrões.',
                  )
                else
                  Text(
                    '$protein refeições com proteína • $fiber com fibras/vegetais • $alerts com alerta',
                    style: const TextStyle(height: 1.4),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Dia a dia',
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          ...days.expand((day) {
            final dayMeals = _mealsForDay(day);
            final label = _sameDay(day, today)
                ? 'Hoje'
                : '${day.day.toString().padLeft(2, '0')}/${day.month.toString().padLeft(2, '0')}';
            return [
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: NutrIACard(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              label,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              dayMeals.isEmpty
                                  ? 'Nenhuma refeição registrada'
                                  : '${dayMeals.length} refeição(s) • ${dayMeals.fold<num>(0, (sum, meal) => sum + (meal.calories ?? 0)).toStringAsFixed(0)} kcal',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              ...dayMeals.map(_mealTile),
            ];
          }),
        ],
      ),
    );
  }

  String _goalLabel(String? goal) {
    switch (goal) {
      case 'lose_weight':
        return 'Perder peso';
      case 'gain_weight':
        return 'Ganhar peso';
      case 'gain_muscle':
        return 'Ganhar massa muscular';
      case 'maintain':
        return 'Manter o peso';
      default:
        return 'Não informado';
    }
  }

  Widget _profilePage() {
    final height = _profile?['height_cm'];
    final weight = _profile?['weight_kg'];
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 32),
        children: [
          _errorCard(),
          Text(
            'Seu perfil',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 20),
          NutrIACard(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: NutriTheme.mint,
                  child: Text(
                    _initial,
                    style: const TextStyle(
                      fontSize: 25,
                      color: NutriTheme.green,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _name,
                  textAlign: TextAlign.center,
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  supabase.auth.currentUser?.email ?? '',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 18),
                if (_profileLoading)
                  const CircularProgressIndicator()
                else ...[
                  _ProfileRow(
                    label: 'Altura',
                    value: height == null ? 'Não informada' : '$height cm',
                  ),
                  _ProfileRow(
                    label: 'Peso',
                    value: weight == null ? 'Não informado' : '$weight kg',
                  ),
                  _ProfileRow(
                    label: 'Objetivo',
                    value: _goalLabel(_profile?['goal']?.toString()),
                  ),
                  _ProfileRow(
                    label: 'Meta de calorias',
                    value: '${_formatGoal(_calorieGoal)} kcal/dia',
                  ),
                  _ProfileRow(
                    label: 'Meta de água',
                    value: '${_formatGoal(_waterGoal)} ml/dia',
                  ),
                ],
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: _openProfileEdit,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Editar perfil e metas'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => supabase.auth.signOut(),
                  icon: const Icon(Icons.logout),
                  label: const Text('Sair da conta'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  final String label;
  final String value;

  const _ProfileRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _StatValue extends StatelessWidget {
  final String label;
  final String value;

  const _StatValue({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: NutriTheme.greenDark,
              ),
            ),
            const SizedBox(height: 4),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _MealTile extends StatelessWidget {
  final MealLog meal;
  final bool deleting;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _MealTile({
    required this.meal,
    required this.deleting,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return NutrIACard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          const Icon(Icons.restaurant_outlined, color: NutriTheme.green),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  meal.type.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  meal.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          Text(
            meal.calories == null
                ? '—'
                : '${meal.calories!.toStringAsFixed(0)} kcal',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          IconButton(
            tooltip: 'Editar refeição',
            onPressed: deleting ? null : onEdit,
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Excluir refeição',
            onPressed: deleting ? null : onDelete,
            icon: deleting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.delete_outline),
          ),
        ],
      ),
    );
  }
}

class _EmptyMealCard extends StatelessWidget {
  final VoidCallback onPressed;

  const _EmptyMealCard({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return NutrIACard(
      child: Column(
        children: [
          const Icon(
            Icons.restaurant_outlined,
            color: NutriTheme.green,
            size: 32,
          ),
          const SizedBox(height: 12),
          const Text(
            'Nenhuma refeição registrada',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          const Text('Registre uma refeição para começar.'),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: onPressed,
            icon: const Icon(Icons.add),
            label: const Text('Registrar primeira refeição'),
          ),
        ],
      ),
    );
  }
}
