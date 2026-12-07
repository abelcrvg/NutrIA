class MealItemAnalysis {
  final String name;
  final String foodName;
  final String type;
  final bool isWarning;
  final String detail;
  final num caloriesPer100g;
  final Map<String, double> unitWeights;
  final double quantity;
  final String unit;
  final double actualCalories;
  final double actualProtein;
  final double actualCarbs;
  final double actualFat;
  final double actualFiber;

  const MealItemAnalysis({
    required this.name,
    required this.foodName,
    required this.type,
    required this.isWarning,
    required this.detail,
    this.caloriesPer100g = 0,
    this.unitWeights = const {},
    this.quantity = 1,
    this.unit = 'unidade',
    this.actualCalories = 0,
    this.actualProtein = 0,
    this.actualCarbs = 0,
    this.actualFat = 0,
    this.actualFiber = 0,
  });

  double get calories => actualCalories;
  double get protein => actualProtein;
  double get carbs => actualCarbs;
  double get fat => actualFat;
  double get fiber => actualFiber;

  MealItemAnalysis scaledTo(double newQuantity) {
    final ratio = quantity == 0 ? 0.0 : newQuantity / quantity;
    return MealItemAnalysis(
      name: name,
      foodName: foodName,
      type: type,
      isWarning: isWarning,
      detail: detail,
      caloriesPer100g: caloriesPer100g,
      unitWeights: unitWeights,
      quantity: newQuantity,
      unit: unit,
      actualCalories: actualCalories * ratio,
      actualProtein: actualProtein * ratio,
      actualCarbs: actualCarbs * ratio,
      actualFat: actualFat * ratio,
      actualFiber: actualFiber * ratio,
    );
  }
}

class MealAnalysisReport {
  final String overallTitle;
  final String overallStatus;
  final String overallBody;
  final String improvement;
  final List<MealItemAnalysis> itemDetails;
  final num totalCalories;
  final double protein;
  final double carbs;
  final double fat;
  final double fiber;

  const MealAnalysisReport({
    required this.overallTitle,
    required this.overallStatus,
    required this.overallBody,
    required this.improvement,
    required this.itemDetails,
    required this.totalCalories,
    this.protein = 0,
    this.carbs = 0,
    this.fat = 0,
    this.fiber = 0,
  });
}

class MealFeedback {
  final String title;
  final String status;
  final String body;
  final String improvement;

  const MealFeedback(this.title, this.status, this.body, this.improvement);

  factory MealFeedback.fromMap(Map<String, dynamic> map) {
    String value(String key, String fallback) {
      final raw = map[key]?.toString().trim();
      return raw == null || raw.isEmpty ? fallback : raw;
    }

    return MealFeedback(
      value('title', 'Análise Nutricional'),
      value('status', 'information'),
      value('body', 'Sem descrição disponível.'),
      value('improvement', 'Tente variar seus alimentos.'),
    );
  }
}

/// Normalização compartilhada pelo catálogo local, pelo matching de pratos
/// reais e pelos feedbacks remotos. Manter uma única implementação evita que
/// a mesma refeição gere chaves diferentes dependendo da origem do feedback.
String normalizeMealText(String input) {
  var value = input.toLowerCase().trim();
  const replacements = {
    'á': 'a',
    'à': 'a',
    'ã': 'a',
    'â': 'a',
    'ä': 'a',
    'é': 'e',
    'ê': 'e',
    'ë': 'e',
    'í': 'i',
    'ï': 'i',
    'ó': 'o',
    'ô': 'o',
    'õ': 'o',
    'ö': 'o',
    'ú': 'u',
    'ü': 'u',
    'ç': 'c',
  };
  replacements.forEach((from, to) => value = value.replaceAll(from, to));
  value = value
      .replaceAll('batata frita', 'batata_frita')
      .replaceAll('arroz integral', 'arroz_integral')
      .replaceAll('batata doce', 'batata-doce')
      .replaceAll('iogurte natural', 'iogurte_natural')
      .replaceAll('pao frances', 'pao_frances')
      .replaceAll('pao integral', 'pao_integral')
      .replaceAll('pao de queijo', 'pao_de_queijo');
  const aliases = {
    'refri': 'refrigerante',
    'refrigerantes': 'refrigerante',
    'burguer': 'hamburguer',
    'paes': 'pao',
    'ovos': 'ovo',
    'feijoes': 'feijao',
    'nuggets': 'nugget',
    'salsichas': 'salsicha',
    'biscoitos': 'biscoito',
    'salgadinhos': 'salgadinho',
    'omeletes': 'omelete',
    'colheres': 'colher',
    'conchas': 'concha',
    'fatias': 'fatia',
    'unidades': 'unidade',
    'porcoes': 'porcao',
    'gramas': 'grama',
    'xicaras': 'xicara',
    'pedacos': 'pedaco',
    'bifes': 'bife',
    'files': 'file',
    'potes': 'pote',
    'latas': 'lata',
    'copos': 'copo',
    'pacotes': 'pacote',
  };
  const ignored = {'e', 'com', 'de', 'da', 'do', 'das', 'dos'};
  value = value.replaceAll(RegExp(r'[^a-z0-9\s_-]+'), ' ');
  return value
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty && !ignored.contains(word))
      .map((word) => aliases[word] ?? word)
      .join(' ');
}

/// Chave independente da ordem em que os alimentos foram informados.
String canonicalMealFeedbackKey(String input) {
  final words = normalizeMealText(input)
      .split(' ')
      .where((word) => word.isNotEmpty)
      .toList()
    ..sort();
  return words.join('|');
}
