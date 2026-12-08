/// Normaliza um código de barras removendo espaços e hífens.
///
/// Retorna `null` quando a entrada contém outros caracteres ou está vazia.
String? normalizeBarcode(String input) {
  final normalized = input.trim().replaceAll(RegExp(r'[\s-]'), '');
  if (normalized.isEmpty || !RegExp(r'^\d+$').hasMatch(normalized)) {
    return null;
  }
  return normalized;
}

/// Valida GTIN-8, GTIN-12, GTIN-13 e GTIN-14, incluindo o dígito
/// verificador. A entrada pode conter espaços e hífens.
bool isValidGtin(String input) {
  final barcode = normalizeBarcode(input);
  if (barcode == null || ![8, 12, 13, 14].contains(barcode.length)) {
    return false;
  }

  var sum = 0;
  var weight = 3;
  for (var index = barcode.length - 2; index >= 0; index--) {
    sum += int.parse(barcode[index]) * weight;
    weight = weight == 3 ? 1 : 3;
  }
  final expectedCheckDigit = (10 - (sum % 10)) % 10;
  return int.parse(barcode[barcode.length - 1]) == expectedCheckDigit;
}

double? _nullableDouble(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) {
    return double.tryParse(value.trim().replaceAll(',', '.'));
  }
  return null;
}

String? _nullableString(Object? value) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? null : text;
}

/// Valores nutricionais já proporcionais à quantidade consumida.
class ScaledNutrition {
  final double factor;
  final double? calories;
  final double? carbohydrates;
  final double? sugarsTotal;
  final double? sugarsAdded;
  final double? protein;
  final double? totalFat;
  final double? saturatedFat;
  final double? fiber;
  final double? sodium;

  const ScaledNutrition({
    required this.factor,
    this.calories,
    this.carbohydrates,
    this.sugarsTotal,
    this.sugarsAdded,
    this.protein,
    this.totalFat,
    this.saturatedFat,
    this.fiber,
    this.sodium,
  });
}

/// Produto industrializado validado no catálogo próprio do NutrIA.
class CatalogProduct {
  final String barcode;
  final String name;
  final String? brand;
  final double? servingSize;
  final String? servingUnit;
  final double? calories;
  final double? carbohydrates;
  final double? sugarsTotal;
  final double? sugarsAdded;
  final double? protein;
  final double? totalFat;
  final double? saturatedFat;
  final double? fiber;
  final double? sodium;
  final String? ingredients;
  final String? source;
  final String? validationStatus;

  const CatalogProduct({
    required this.barcode,
    required this.name,
    this.brand,
    this.servingSize,
    this.servingUnit,
    this.calories,
    this.carbohydrates,
    this.sugarsTotal,
    this.sugarsAdded,
    this.protein,
    this.totalFat,
    this.saturatedFat,
    this.fiber,
    this.sodium,
    this.ingredients,
    this.source,
    this.validationStatus,
  });

  factory CatalogProduct.fromMap(Map<String, dynamic> map) {
    return CatalogProduct(
      barcode: _nullableString(map['barcode']) ?? '',
      name: _nullableString(map['product_name']) ?? 'Produto sem nome',
      brand: _nullableString(map['brand']),
      servingSize: _nullableDouble(map['serving_size']),
      servingUnit: _nullableString(map['serving_unit']),
      calories: _nullableDouble(map['calories']),
      carbohydrates: _nullableDouble(map['carbohydrates']),
      sugarsTotal: _nullableDouble(map['sugars_total']),
      sugarsAdded: _nullableDouble(map['sugars_added']),
      protein: _nullableDouble(map['protein']),
      totalFat: _nullableDouble(map['total_fat']),
      saturatedFat: _nullableDouble(map['saturated_fat']),
      fiber: _nullableDouble(map['fiber']),
      sodium: _nullableDouble(map['sodium']),
      ingredients: _nullableString(map['ingredients']),
      source: _nullableString(map['source']),
      validationStatus: _nullableString(map['validation_status']),
    );
  }

  bool get hasServingSize => servingSize != null && servingSize! > 0;

  String get quantityUnit {
    if (!hasServingSize) return 'porção';
    return servingUnit ?? 'porção';
  }

  double get defaultQuantity => hasServingSize ? servingSize! : 1;

  String get servingDescription {
    if (!hasServingSize) return '1 porção';
    final size = servingSize!;
    final formatted = size % 1 == 0
        ? size.toStringAsFixed(0)
        : size.toStringAsFixed(1).replaceAll('.', ',');
    return '$formatted ${servingUnit ?? 'porção'}';
  }

  /// Escala os nutrientes da porção de referência para [quantity].
  ///
  /// Quando a porção de referência é desconhecida, [quantity] representa
  /// número de porções; nenhum peso em gramas é inventado.
  ScaledNutrition scaledNutrition(double quantity) {
    final safeQuantity = quantity.isFinite && quantity > 0 ? quantity : 0.0;
    final factor = hasServingSize
        ? safeQuantity / servingSize!
        : safeQuantity;

    double? scale(double? value) => value == null ? null : value * factor;

    return ScaledNutrition(
      factor: factor,
      calories: scale(calories),
      carbohydrates: scale(carbohydrates),
      sugarsTotal: scale(sugarsTotal),
      sugarsAdded: scale(sugarsAdded),
      protein: scale(protein),
      totalFat: scale(totalFat),
      saturatedFat: scale(saturatedFat),
      fiber: scale(fiber),
      sodium: scale(sodium),
    );
  }
}
