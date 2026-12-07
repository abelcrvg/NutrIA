import 'package:flutter/material.dart';
import '../supabase_config.dart';
import '../theme.dart';
import '../models/meal_feedback.dart';
import 'meal_matching.dart';

class MealAnalysisPage extends StatefulWidget {
  final String mealName;
  final String mealType;
  final List<MealItemAnalysis> items;
  final num? calories;
  final String? editingMealId;

  const MealAnalysisPage({
    super.key,
    required this.mealName,
    required this.mealType,
    required this.items,
    this.calories,
    this.editingMealId,
  });

  @override
  State<MealAnalysisPage> createState() => _MealAnalysisPageState();
}

class _MealAnalysisPageState extends State<MealAnalysisPage> {
  bool _saving = false;

  Future<void> _save(MealAnalysisReport report) async {
    if (_saving) return;
    final user = supabase.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Entre na sua conta para salvar a refeição.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final values = <String, dynamic>{
        'meal_type': widget.mealType,
        'meal_name': widget.mealName,
        'calories': report.totalCalories.round(),
        'carbs_g': report.carbs,
        'protein_g': report.protein,
        'fat_g': report.fat,
        'source': 'manual',
        'ingredients': report.itemDetails.map((item) => {
          'name': item.foodName, 'type': item.type, 'is_warning': item.isWarning,
          'detail': item.detail, 'calories': item.calories, 'protein': item.protein,
          'carbs': item.carbs, 'fat': item.fat, 'fiber': item.fiber,
        }).toList(),
      };
      if (widget.editingMealId == null) {
        await supabase.from('meals').insert({'user_id': user.id, ...values});
      } else {
        await supabase
            .from('meals')
            .update(values)
            .eq('id', widget.editingMealId!)
            .eq('user_id', user.id);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível salvar a refeição. Tente novamente.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _macro(BuildContext context, String label, String value, IconData icon) {
    return Expanded(child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: NutriTheme.mint, borderRadius: BorderRadius.circular(14)),
      child: Column(children: [Icon(icon, size: 20, color: NutriTheme.green), const SizedBox(height: 5), Text(value, style: const TextStyle(fontWeight: FontWeight.w800)), const SizedBox(height: 2), Text(label, style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center)]),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final report = reportFromItems(widget.mealName, widget.items, widget.calories);
    final detailCards = report.itemDetails.map((item) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: NutrIACard(padding: const EdgeInsets.all(13), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(item.isWarning ? Icons.warning_amber_outlined : Icons.check_circle_outline, color: item.isWarning ? Colors.orange : NutriTheme.green),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(item.foodName, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 3),
          Text(item.detail, style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.35)),
          const SizedBox(height: 4),
          Text('${item.calories.toStringAsFixed(0)} kcal • P ${item.protein.toStringAsFixed(1)}g • C ${item.carbs.toStringAsFixed(1)}g • G ${item.fat.toStringAsFixed(1)}g • F ${item.fiber.toStringAsFixed(1)}g', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
        ])),
      ])),
    )).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Análise NutrIA')),
      body: SafeArea(child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 32), children: [
        Text(widget.mealName, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(widget.mealType),
        const SizedBox(height: 18),
        NutrIACard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Icon(feedbackIcon(report.overallStatus), color: NutriTheme.green, size: 30), const SizedBox(width: 12), Expanded(child: Text(report.overallTitle, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)))]),
          const SizedBox(height: 14),
          Text(report.overallBody, style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.5)),
          if (report.improvement.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('Como melhorar', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(report.improvement, style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.45)),
          ],
        ])),
        const SizedBox(height: 20),
        Text('Resumo nutricional', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        Row(children: [_macro(context, 'Proteína', '${report.protein.toStringAsFixed(1)} g', Icons.fitness_center), const SizedBox(width: 8), _macro(context, 'Carboidratos', '${report.carbs.toStringAsFixed(1)} g', Icons.grain)]),
        const SizedBox(height: 8),
        Row(children: [_macro(context, 'Gorduras', '${report.fat.toStringAsFixed(1)} g', Icons.water_drop_outlined), const SizedBox(width: 8), _macro(context, 'Fibras', '${report.fiber.toStringAsFixed(1)} g', Icons.eco_outlined)]),
        const SizedBox(height: 20),
        Text('Composição da refeição', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        ...detailCards,
        NutrIACard(child: Row(children: [const Icon(Icons.local_fire_department_outlined, color: Colors.orange), const SizedBox(width: 10), Expanded(child: Text(report.totalCalories > 0 ? '${report.totalCalories.toStringAsFixed(0)} kcal estimadas' : 'Calorias não informadas', style: const TextStyle(fontWeight: FontWeight.w800)))])),
        const SizedBox(height: 18),
        FilledButton.icon(onPressed: _saving ? null : () => _save(report), icon: _saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.check), label: Text(_saving ? 'Salvando...' : widget.editingMealId == null ? 'Adicionar ao meu dia' : 'Salvar alterações')),
        const SizedBox(height: 10),
        OutlinedButton.icon(onPressed: _saving ? null : () => Navigator.pop(context), icon: const Icon(Icons.edit_outlined), label: const Text('Voltar e editar')),
      ])),
    );
  }
}
