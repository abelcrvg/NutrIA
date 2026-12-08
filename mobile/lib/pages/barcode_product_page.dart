import 'package:flutter/material.dart';

import '../models/catalog_product.dart';
import '../supabase_config.dart';
import '../theme.dart';

class BarcodeProductPage extends StatefulWidget {
  final CatalogProduct product;

  const BarcodeProductPage({super.key, required this.product});

  @override
  State<BarcodeProductPage> createState() => _BarcodeProductPageState();
}

class _BarcodeProductPageState extends State<BarcodeProductPage> {
  late final TextEditingController _quantityController;
  String _mealType = 'Lanche';
  bool _saving = false;

  CatalogProduct get _product => widget.product;

  double? get _quantity {
    final value = double.tryParse(
      _quantityController.text.trim().replaceAll(',', '.'),
    );
    return value != null && value.isFinite && value > 0 ? value : null;
  }

  @override
  void initState() {
    super.initState();
    _quantityController = TextEditingController(
      text: _formatNumber(_product.defaultQuantity),
    );
  }

  @override
  void dispose() {
    _quantityController.dispose();
    super.dispose();
  }

  String _formatNumber(double value) {
    if (value % 1 == 0) return value.toStringAsFixed(0);
    return value.toStringAsFixed(1).replaceAll('.', ',');
  }

  String _formatNutrient(double? value, String unit) {
    if (value == null) return 'Não informado';
    return '${_formatNumber(value)} $unit';
  }

  Future<void> _save() async {
    final quantity = _quantity;
    if (_saving || quantity == null) return;

    final user = supabase.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Entre na sua conta para registrar o produto.'),
        ),
      );
      return;
    }

    final nutrition = _product.scaledNutrition(quantity);
    final displayName = _product.brand == null
        ? _product.name
        : '${_product.name} (${_product.brand})';

    setState(() => _saving = true);
    try {
      await supabase.from('meals').insert({
        'user_id': user.id,
        'meal_type': _mealType,
        'meal_name': displayName,
        'calories': (nutrition.calories ?? 0).round(),
        'carbs_g': nutrition.carbohydrates ?? 0,
        'protein_g': nutrition.protein ?? 0,
        'fat_g': nutrition.totalFat ?? 0,
        'source': 'barcode',
        'ingredients': [
          {
            'name': displayName,
            'type': 'product',
            'is_warning': false,
            'detail':
                'Produto validado pelo código de barras ${_product.barcode}.',
            'calories': nutrition.calories ?? 0,
            'protein': nutrition.protein ?? 0,
            'carbs': nutrition.carbohydrates ?? 0,
            'fat': nutrition.totalFat ?? 0,
            'fiber': nutrition.fiber ?? 0,
            'quantity': quantity,
            'unit': _product.quantityUnit,
            'barcode': _product.barcode,
            'brand': _product.brand,
            'serving_size': _product.servingSize,
            'serving_unit': _product.servingUnit,
            'consumed_quantity': quantity,
            'consumed_unit': _product.quantityUnit,
            'sugars_total': nutrition.sugarsTotal,
            'sugars_added': nutrition.sugarsAdded,
            'saturated_fat': nutrition.saturatedFat,
            'sodium': nutrition.sodium,
            'product_ingredients': _product.ingredients,
            'catalog_source': _product.source,
          },
        ],
      });
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Não foi possível registrar o produto. Tente novamente.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _nutrientRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: 16),
          Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final quantity = _quantity;
    final nutrition = _product.scaledNutrition(quantity ?? 0);

    return Scaffold(
      appBar: AppBar(title: const Text('Produto encontrado')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            const NutrIABadge(
              text: 'Catálogo validado',
              icon: Icons.verified_outlined,
            ),
            const SizedBox(height: 18),
            Text(
              _product.name,
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            if (_product.brand != null) ...[
              const SizedBox(height: 4),
              Text(
                _product.brand!,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
            const SizedBox(height: 8),
            Text('Código de barras: ${_product.barcode}'),
            Text('Porção de referência: ${_product.servingDescription}'),
            const SizedBox(height: 22),
            DropdownButtonFormField<String>(
              initialValue: _mealType,
              decoration: const InputDecoration(
                labelText: 'Tipo de refeição',
                prefixIcon: Icon(Icons.schedule_outlined),
              ),
              items: const ['Café da manhã', 'Almoço', 'Jantar', 'Lanche', 'Outra']
                  .map(
                    (type) => DropdownMenuItem(value: type, child: Text(type)),
                  )
                  .toList(),
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _mealType = value ?? _mealType),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _quantityController,
              enabled: !_saving,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Quantidade consumida',
                suffixText: _product.quantityUnit,
                prefixIcon: const Icon(Icons.scale_outlined),
                errorText: quantity == null
                    ? 'Informe uma quantidade maior que zero.'
                    : null,
                helperText: _product.hasServingSize
                    ? 'Os valores abaixo são calculados proporcionalmente.'
                    : 'A porção de referência não tem peso cadastrado; informe o número de porções.',
              ),
            ),
            const SizedBox(height: 22),
            NutrIACard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Valores para a quantidade informada',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  _nutrientRow(
                    'Calorias',
                    _formatNutrient(nutrition.calories, 'kcal'),
                  ),
                  _nutrientRow(
                    'Carboidratos',
                    _formatNutrient(nutrition.carbohydrates, 'g'),
                  ),
                  _nutrientRow(
                    'Açúcares totais',
                    _formatNutrient(nutrition.sugarsTotal, 'g'),
                  ),
                  _nutrientRow(
                    'Açúcares adicionados',
                    _formatNutrient(nutrition.sugarsAdded, 'g'),
                  ),
                  _nutrientRow(
                    'Proteínas',
                    _formatNutrient(nutrition.protein, 'g'),
                  ),
                  _nutrientRow(
                    'Gorduras totais',
                    _formatNutrient(nutrition.totalFat, 'g'),
                  ),
                  _nutrientRow(
                    'Gorduras saturadas',
                    _formatNutrient(nutrition.saturatedFat, 'g'),
                  ),
                  _nutrientRow(
                    'Fibras',
                    _formatNutrient(nutrition.fiber, 'g'),
                  ),
                  _nutrientRow(
                    'Sódio',
                    _formatNutrient(nutrition.sodium, 'mg'),
                  ),
                ],
              ),
            ),
            if (_product.ingredients != null) ...[
              const SizedBox(height: 16),
              NutrIACard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ingredientes',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    Text(_product.ingredients!),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: _saving || quantity == null ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check),
              label: Text(_saving ? 'Salvando...' : 'Adicionar ao meu dia'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _saving ? null : () => Navigator.pop(context),
              icon: const Icon(Icons.qr_code_scanner_outlined),
              label: const Text('Escanear outro produto'),
            ),
          ],
        ),
      ),
    );
  }
}
