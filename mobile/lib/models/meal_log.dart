class MealLog {
  final String id;
  final String name;
  final String type;
  final DateTime createdAt;
  final num? calories;
  final num? protein;
  final num? carbs;
  final num? fat;
  final List<dynamic>? ingredients;

  MealLog({
    required this.id,
    required this.name,
    required this.type,
    required this.createdAt,
    this.calories,
    this.protein,
    this.carbs,
    this.fat,
    this.ingredients,
  });

  factory MealLog.fromMap(Map<String, dynamic> r) {
    return MealLog(
      id: r['id'].toString(),
      name: (r['meal_name'] as String?)?.trim().isNotEmpty == true
          ? r['meal_name'] as String
          : 'Refeição',
      type: (r['meal_type'] as String?)?.trim().isNotEmpty == true
          ? r['meal_type'] as String
          : 'Outra',
      createdAt:
          DateTime.tryParse(r['created_at']?.toString() ?? '')?.toLocal() ??
              DateTime.now(),
      calories: r['calories'] as num?,
      protein: r['protein_g'] as num?,
      carbs: r['carbs_g'] as num?,
      fat: r['fat_g'] as num?,
      ingredients: r['ingredients'] as List<dynamic>?,
    );
  }
}
