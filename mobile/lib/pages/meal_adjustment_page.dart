import 'package:flutter/material.dart';
import '../models/meal_feedback.dart';
import '../theme.dart';
import 'meal_analysis_page.dart';
import 'meal_matching.dart';

class MealAdjustmentPage extends StatefulWidget {
  final String mealName;
  final String mealType;
  final List<MealItemAnalysis> items;
  final String? editingMealId;

  const MealAdjustmentPage({
    super.key,
    required this.mealName,
    required this.mealType,
    required this.items,
    this.editingMealId,
  });

  @override
  State<MealAdjustmentPage> createState() => _MealAdjustmentPageState();
}

class _MealAdjustmentPageState extends State<MealAdjustmentPage> {
  late List<Map<String, dynamic>> _items;
  late List<TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    _items = widget.items.map((item) {
      return {
        'analysis': item,
        'baseAnalysis': item,
        'quantity': item.quantity,
        'unit': item.unit,
      };
    }).toList();
    _controllers = _items
        .map(
          (item) => TextEditingController(
            text: _formatQuantity(item['quantity'] as double),
          ),
        )
        .toList();
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  String _formatQuantity(double quantity) {
    return quantity % 1 == 0
        ? quantity.toStringAsFixed(0)
        : quantity.toStringAsFixed(1).replaceAll('.', ',');
  }

  void _setQuantity(int index, double value) {
    final item = _items[index];
    final unit = item['unit'] as String;
    final maxQuantity = (unit == 'grama' || unit == 'ml') ? 9999.0 : 99.0;
    final quantity = value.clamp(0.5, maxQuantity).toDouble();
    final analysis = item['analysis'] as MealItemAnalysis;
    setState(() {
      item['quantity'] = quantity;
      item['analysis'] = analysis.unitWeights.isEmpty
          ? (item['baseAnalysis'] as MealItemAnalysis).scaledTo(quantity)
          : analyzeFoodItem(analysis.foodName, quantity, unit);
      _controllers[index].text = _formatQuantity(quantity);
      _controllers[index].selection =
          TextSelection.collapsed(offset: _controllers[index].text.length);
    });
  }

  void _changeQuantity(int index, double delta) {
    _setQuantity(index, (_items[index]['quantity'] as double) + delta);
  }

  void _changeUnit(int index, String unit) {
    final item = _items[index];
    final analysis = item['analysis'] as MealItemAnalysis;
    if (!analysis.unitWeights.containsKey(unit)) return;
    setState(() {
      item['unit'] = unit;
      item['analysis'] =
          analyzeFoodItem(analysis.foodName, item['quantity'] as double, unit);
      item['baseAnalysis'] = item['analysis'];
    });
  }

  void _remove(int index) {
    final controller = _controllers.removeAt(index);
    controller.dispose();
    setState(() => _items.removeAt(index));
  }

  Future<void> _editFood(int index) async {
    final current = (_items[index]['analysis'] as MealItemAnalysis).foodName;
    final controller = TextEditingController(text: current);
    final selected = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        String query = current;
        return StatefulBuilder(builder: (context, setDialogState) {
          final matches = availableFoodNames.where((food) => normalizeMealText(food).contains(normalizeMealText(query))).take(8).toList();
          return AlertDialog(
            title: const Text('Editar alimento'),
            content: SizedBox(
              width: 420,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(controller: controller, autofocus: true, onChanged: (value) => setDialogState(() => query = value), decoration: const InputDecoration(labelText: 'Nome do alimento', prefixIcon: Icon(Icons.search), border: OutlineInputBorder())),
                const SizedBox(height: 10),
                if (matches.isEmpty) const Align(alignment: Alignment.centerLeft, child: Text('Nenhum alimento do catálogo encontrado.')),
                if (matches.isNotEmpty) Flexible(child: ListView.builder(shrinkWrap: true, itemCount: matches.length, itemBuilder: (_, i) => ListTile(leading: const Icon(Icons.restaurant_outlined), title: Text(matches[i]), onTap: () => Navigator.pop(dialogContext, matches[i])))),
              ]),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
              FilledButton(onPressed: controller.text.trim().isEmpty ? null : () => Navigator.pop(dialogContext, controller.text.trim()), child: const Text('Usar nome')),
            ],
          );
        });
      },
    );
    controller.dispose();
    if (selected == null || !mounted) return;
    final currentUnit = _items[index]['unit'] as String;
    final quantity = _items[index]['quantity'] as double;
    final replacement = analyzeFoodItem(selected, quantity, currentUnit);
    setState(() {
      _items[index]['analysis'] = replacement;
      _items[index]['baseAnalysis'] = replacement;
      _items[index]['unit'] = replacement.unit;
    });
  }

  double get _totalCalories => _items.fold(0.0, (sum, item) => sum + (item['analysis'] as MealItemAnalysis).calories);
  double get _protein => _items.fold(0.0, (sum, item) => sum + (item['analysis'] as MealItemAnalysis).protein);
  double get _carbs => _items.fold(0.0, (sum, item) => sum + (item['analysis'] as MealItemAnalysis).carbs);
  double get _fat => _items.fold(0.0, (sum, item) => sum + (item['analysis'] as MealItemAnalysis).fat);
  double get _fiber => _items.fold(0.0, (sum, item) => sum + (item['analysis'] as MealItemAnalysis).fiber);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ajustar Porções')),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: _items.length,
              itemBuilder: (context, index) {
                final item = _items[index];
                final analysis = item['analysis'] as MealItemAnalysis;
                final unit = item['unit'] as String;
                final step = portionStep(unit);
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(analysis.foodName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)), const SizedBox(height: 2), Text('${analysis.calories.toStringAsFixed(0)} kcal • ${analysis.protein.toStringAsFixed(1)} g proteína', style: Theme.of(context).textTheme.bodySmall)])),
                        IconButton(tooltip: 'Editar alimento', icon: const Icon(Icons.edit_outlined), onPressed: () => _editFood(index)),
                        IconButton(tooltip: 'Remover alimento', icon: const Icon(Icons.remove_circle_outline, color: Colors.red), onPressed: () => _remove(index)),
                      ]),
                      const SizedBox(height: 12),
                      Row(children: [
                        SizedBox(width: 76, child: TextField(controller: _controllers[index], keyboardType: const TextInputType.numberWithOptions(decimal: true), textAlign: TextAlign.center, decoration: const InputDecoration(labelText: 'Qtd.', border: OutlineInputBorder(), isDense: true), onChanged: (value) {
                          final quantity = double.tryParse(value.replaceAll(',', '.'));
                          if (quantity != null && quantity > 0) {
                            final current = _items[index]['analysis'] as MealItemAnalysis;
                            _items[index]['quantity'] = quantity;
                            _items[index]['analysis'] = current.unitWeights.isEmpty
                                ? (_items[index]['baseAnalysis'] as MealItemAnalysis).scaledTo(quantity)
                                : analyzeFoodItem(current.foodName, quantity, unit);
                            setState(() {});
                          }
                        })),
                        const SizedBox(width: 4),
                        Container(height: 48, width: 36, decoration: BoxDecoration(border: Border.all(color: Theme.of(context).dividerColor), borderRadius: BorderRadius.circular(8)), child: Column(children: [Expanded(child: IconButton(padding: EdgeInsets.zero, tooltip: 'Aumentar', icon: const Icon(Icons.keyboard_arrow_up, size: 20), onPressed: () => _changeQuantity(index, step))), Expanded(child: IconButton(padding: EdgeInsets.zero, tooltip: 'Diminuir', icon: const Icon(Icons.keyboard_arrow_down, size: 20), onPressed: () => _changeQuantity(index, -step)))])),
                        const SizedBox(width: 8),
                        Expanded(child: analysis.unitWeights.isEmpty ? Container(height: 48, alignment: Alignment.centerLeft, padding: const EdgeInsets.symmetric(horizontal: 12), decoration: BoxDecoration(border: Border.all(color: Theme.of(context).dividerColor), borderRadius: BorderRadius.circular(8)), child: Text(unit)) : DropdownButtonFormField<String>(initialValue: unit, isExpanded: true, decoration: const InputDecoration(labelText: 'Unidade', border: OutlineInputBorder(), isDense: true), items: analysis.unitWeights.keys.map((u) => DropdownMenuItem(value: u, child: Text(u, overflow: TextOverflow.ellipsis))).toList(), onChanged: (value) { if (value != null) _changeUnit(index, value); })),
                      ]),
                      const SizedBox(height: 10),
                      Wrap(spacing: 10, runSpacing: 4, children: [Text('${analysis.carbs.toStringAsFixed(1)} g carboidratos', style: Theme.of(context).textTheme.bodySmall), Text('${analysis.fat.toStringAsFixed(1)} g gorduras', style: Theme.of(context).textTheme.bodySmall), Text('${analysis.fiber.toStringAsFixed(1)} g fibras', style: Theme.of(context).textTheme.bodySmall)]),
                    ]),
                  ),
                );
              },
            ),
          ),
          Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: .3), borderRadius: const BorderRadius.vertical(top: Radius.circular(24))), child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('Total Estimado:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)), Text('${_totalCalories.toStringAsFixed(0)} kcal', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900, color: NutriTheme.green))]),
            const SizedBox(height: 10),
            Wrap(alignment: WrapAlignment.center, spacing: 14, children: [Text('P ${_protein.toStringAsFixed(1)}g'), Text('C ${_carbs.toStringAsFixed(1)}g'), Text('G ${_fat.toStringAsFixed(1)}g'), Text('F ${_fiber.toStringAsFixed(1)}g')]),
            const SizedBox(height: 16),
            SizedBox(width: double.infinity, child: FilledButton(onPressed: _items.isEmpty ? null : () async { final finalItems = _items.map((item) => item['analysis'] as MealItemAnalysis).toList(); final saved = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => MealAnalysisPage(mealName: widget.mealName, mealType: widget.mealType, items: finalItems, calories: _totalCalories, editingMealId: widget.editingMealId))); if (saved == true && context.mounted) Navigator.pop(context, true); }, child: const Text('Ver Análise Final'))),
          ])),
        ]),
      ),
    );
  }
}
