import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../supabase_config.dart';
import '../theme.dart';

class ProfileEditPage extends StatefulWidget {
  const ProfileEditPage({super.key});

  @override
  State<ProfileEditPage> createState() => _ProfileEditPageState();
}

class _ProfileEditPageState extends State<ProfileEditPage> {
  final _name = TextEditingController();
  final _height = TextEditingController();
  final _weight = TextEditingController();
  final _calorieGoal = TextEditingController();
  final _waterGoal = TextEditingController();

  String _goal = 'maintain';
  bool _loading = true;
  bool _saving = false;
  String? _loadError;

  static const _goals = [
    ('lose_weight', 'Perder peso'),
    ('maintain', 'Manter o peso'),
    ('gain_weight', 'Ganhar peso'),
    ('gain_muscle', 'Ganhar massa muscular'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _height.dispose();
    _weight.dispose();
    _calorieGoal.dispose();
    _waterGoal.dispose();
    super.dispose();
  }

  String _formatNumber(Object? value) {
    if (value is num) {
      return value % 1 == 0
          ? value.toInt().toString()
          : value.toString().replaceAll('.', ',');
    }
    return value?.toString() ?? '';
  }

  int _metadataGoal(String key, int fallback) {
    final value = supabase.auth.currentUser?.userMetadata?[key];
    if (value is num) return value.round();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final user = supabase.auth.currentUser;
      if (user == null) throw StateError('Usuário não autenticado.');
      final row = await supabase
          .from('profiles')
          .select('full_name,height_cm,weight_kg,goal')
          .eq('id', user.id)
          .maybeSingle();
      if (!mounted) return;
      _name.text =
          (row?['full_name']?.toString().trim().isNotEmpty == true
                  ? row!['full_name'].toString()
                  : user.userMetadata?['full_name']?.toString() ?? '')
              .trim();
      _height.text = _formatNumber(row?['height_cm']);
      _weight.text = _formatNumber(row?['weight_kg']);
      final goal = row?['goal']?.toString();
      if (_goals.any((item) => item.$1 == goal)) _goal = goal!;
      _calorieGoal.text = _metadataGoal('calorie_goal', 2100).toString();
      _waterGoal.text = _metadataGoal('water_goal_ml', 2000).toString();
      setState(() => _loading = false);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = 'Não foi possível carregar seu perfil.';
      });
    }
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final height = double.tryParse(_height.text.trim().replaceAll(',', '.'));
    final weight = double.tryParse(_weight.text.trim().replaceAll(',', '.'));
    final calorieGoal = int.tryParse(_calorieGoal.text.trim());
    final waterGoal = int.tryParse(_waterGoal.text.trim());

    if (name.isEmpty ||
        height == null ||
        height < 80 ||
        height > 250 ||
        weight == null ||
        weight < 25 ||
        weight > 500 ||
        calorieGoal == null ||
        calorieGoal < 800 ||
        calorieGoal > 6000 ||
        waterGoal == null ||
        waterGoal < 500 ||
        waterGoal > 6000) {
      _message(
        'Confira os valores: altura de 80 a 250 cm, peso de 25 a 500 kg, '
        'calorias de 800 a 6.000 kcal e água de 500 a 6.000 ml.',
      );
      return;
    }

    final user = supabase.auth.currentUser;
    if (user == null) {
      _message('Entre na sua conta para salvar o perfil.');
      return;
    }

    setState(() => _saving = true);
    try {
      await supabase.from('profiles').upsert({
        'id': user.id,
        'full_name': name,
        'height_cm': height,
        'weight_kg': weight,
        'goal': _goal,
      });
      // As metas ficam nos metadados do próprio usuário no Supabase Auth.
      // Assim o app não depende de colunas novas que ainda não foram
      // aplicadas ao banco, e as metas acompanham a conta em outros aparelhos.
      await supabase.auth.updateUser(
        UserAttributes(
          data: {
            'full_name': name,
            'calorie_goal': calorieGoal,
            'water_goal_ml': waterGoal,
          },
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        _message('Não foi possível salvar seu perfil. Tente novamente.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Editar perfil e metas')),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _loadError != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.cloud_off_outlined, size: 42),
                          const SizedBox(height: 14),
                          Text(
                            _loadError!,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: _load,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Tentar novamente'),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                    children: [
                      const NutrIABadge(text: 'Seu perfil NutrIA'),
                      const SizedBox(height: 18),
                      TextField(
                        controller: _name,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Nome',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _height,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: const InputDecoration(
                                labelText: 'Altura',
                                suffixText: 'cm',
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: _weight,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: const InputDecoration(
                                labelText: 'Peso',
                                suffixText: 'kg',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: _goal,
                        decoration: const InputDecoration(
                          labelText: 'Objetivo',
                          prefixIcon: Icon(Icons.flag_outlined),
                        ),
                        items: _goals
                            .map(
                              (goal) => DropdownMenuItem(
                                value: goal.$1,
                                child: Text(goal.$2),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) setState(() => _goal = value);
                        },
                      ),
                      const SizedBox(height: 26),
                      Text(
                        'Metas diárias',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Defina metas que façam sentido para você. Os valores '
                        'do app são estimativas e não substituem orientação '
                        'profissional.',
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _calorieGoal,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Calorias',
                                suffixText: 'kcal',
                                prefixIcon:
                                    Icon(Icons.local_fire_department_outlined),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: _waterGoal,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Água',
                                suffixText: 'ml',
                                prefixIcon: Icon(Icons.water_drop_outlined),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        onPressed: _saving ? null : _save,
                        icon: _saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.check),
                        label: Text(_saving ? 'Salvando...' : 'Salvar perfil'),
                      ),
                    ],
                  ),
      ),
    );
  }
}
