import '../models/meal_feedback.dart';
import '../services/feedback_service.dart';
import 'meal_feedback_batch_06.dart';
import 'meal_feedback_batch_07.dart';
import 'meal_feedback_batch_08.dart';
import 'meal_feedback_catalog.dart';
import 'meal_feedback_extra.dart';

export '../models/meal_feedback.dart'
    show normalizeMealText, canonicalMealFeedbackKey;

final Map<String, MealFeedback> _feedbackByCanonical = {
  for (final entry in {
    ...mealFeedbackCatalog,
    ...mealFeedbackExtras,
    ...mealFeedbackBatch06,
    ...mealFeedbackBatch07,
    ...mealFeedbackBatch08,
  }.entries)
    canonicalMealFeedbackKey(entry.key): entry.value,
};

/// Valores nutricionais estimados por 100 g/ml. São aproximações para o
/// diário alimentar, não medições clínicas nem dados de um produto específico.
const Map<String, Map<String, dynamic>> foodDatabase = {
  'arroz': {'cal_100g':130,'protein':2.5,'carbs':28.2,'fat':0.3,'fiber':1.6,'weights':{'colher':25.0,'xicara':150.0,'grama':1.0}},
  'arroz_integral': {'cal_100g':123,'protein':2.6,'carbs':25.6,'fat':1.0,'fiber':2.7,'weights':{'colher':25.0,'xicara':150.0,'grama':1.0}},
  'feijao': {'cal_100g':91,'protein':4.8,'carbs':14.0,'fat':0.5,'fiber':8.5,'weights':{'colher':30.0,'concha':120.0,'grama':1.0}},
  'frango': {'cal_100g':165,'protein':31.0,'carbs':0.0,'fat':3.6,'fiber':0.0,'weights':{'pedaco':100.0,'unidade':100.0,'grama':1.0}},
  'carne': {'cal_100g':250,'protein':26.0,'carbs':0.0,'fat':17.0,'fiber':0.0,'weights':{'bife':120.0,'pedaco':100.0,'grama':1.0}},
  'peixe': {'cal_100g':130,'protein':26.0,'carbs':0.0,'fat':2.5,'fiber':0.0,'weights':{'file':120.0,'pedaco':100.0,'grama':1.0}},
  'ovo': {'cal_100g':155,'protein':13.0,'carbs':1.1,'fat':10.6,'fiber':0.0,'weights':{'unidade':50.0,'ovo':50.0,'grama':1.0}},
  'batata': {'cal_100g':87,'protein':1.9,'carbs':20.1,'fat':0.1,'fiber':1.8,'weights':{'unidade':150.0,'porcao':100.0,'grama':1.0}},
  'batata_frita': {'cal_100g':312,'protein':3.4,'carbs':41.0,'fat':14.7,'fiber':3.8,'weights':{'porcao':100.0,'grama':1.0}},
  'batata_doce': {'cal_100g':86,'protein':1.6,'carbs':20.1,'fat':0.1,'fiber':3.0,'weights':{'unidade':130.0,'porcao':100.0,'grama':1.0}},
  'mandioca': {'cal_100g':125,'protein':1.0,'carbs':30.1,'fat':0.3,'fiber':1.8,'weights':{'pedaco':80.0,'porcao':100.0,'grama':1.0}},
  'miojo': {'cal_100g':450,'protein':9.0,'carbs':60.0,'fat':19.0,'fiber':2.0,'weights':{'pacote':85.0,'grama':1.0}},
  'salada': {'cal_100g':20,'protein':1.0,'carbs':3.5,'fat':0.2,'fiber':1.8,'weights':{'porcao':100.0,'grama':1.0}},
  'legumes': {'cal_100g':35,'protein':1.8,'carbs':6.5,'fat':0.3,'fiber':2.5,'weights':{'porcao':100.0,'grama':1.0}},
  'brocolis': {'cal_100g':35,'protein':2.4,'carbs':7.2,'fat':0.4,'fiber':3.3,'weights':{'porcao':100.0,'grama':1.0}},
  'cenoura': {'cal_100g':41,'protein':0.9,'carbs':9.6,'fat':0.2,'fiber':2.8,'weights':{'unidade':60.0,'grama':1.0}},
  'tomate': {'cal_100g':18,'protein':0.9,'carbs':3.9,'fat':0.2,'fiber':1.2,'weights':{'unidade':100.0,'grama':1.0}},
  'macarrao': {'cal_100g':131,'protein':5.0,'carbs':25.0,'fat':1.1,'fiber':1.8,'weights':{'colher':20.0,'xicara':140.0,'grama':1.0}},
  'pao': {'cal_100g':265,'protein':9.0,'carbs':49.0,'fat':3.2,'fiber':2.7,'weights':{'fatia':30.0,'unidade':50.0,'grama':1.0}},
  'pao_frances': {'cal_100g':300,'protein':8.0,'carbs':58.0,'fat':3.0,'fiber':2.3,'weights':{'unidade':50.0,'grama':1.0}},
  'pao_integral': {'cal_100g':247,'protein':13.0,'carbs':41.0,'fat':3.4,'fiber':7.0,'weights':{'fatia':30.0,'unidade':50.0,'grama':1.0}},
  'pao_de_queijo': {'cal_100g':363,'protein':5.0,'carbs':47.0,'fat':17.0,'fiber':1.0,'weights':{'unidade':30.0,'porcao':60.0,'grama':1.0}},
  'queijo': {'cal_100g':350,'protein':23.0,'carbs':2.0,'fat':28.0,'fiber':0.0,'weights':{'fatia':20.0,'pedaco':30.0,'grama':1.0}},
  'presunto': {'cal_100g':145,'protein':16.0,'carbs':2.0,'fat':8.0,'fiber':0.0,'weights':{'fatia':20.0,'grama':1.0}},
  'cuscuz': {'cal_100g':112,'protein':2.3,'carbs':25.0,'fat':0.5,'fiber':1.7,'weights':{'porcao':150.0,'xicara':150.0,'grama':1.0}},
  'tapioca': {'cal_100g':230,'protein':0.2,'carbs':57.0,'fat':0.0,'fiber':0.0,'weights':{'unidade':70.0,'porcao':70.0,'grama':1.0}},
  'banana': {'cal_100g':89,'protein':1.1,'carbs':22.8,'fat':0.3,'fiber':2.6,'weights':{'unidade':90.0,'grama':1.0}},
  'aveia': {'cal_100g':394,'protein':13.9,'carbs':66.6,'fat':8.5,'fiber':9.1,'weights':{'colher':15.0,'grama':1.0}},
  'iogurte': {'cal_100g':61,'protein':3.5,'carbs':4.7,'fat':3.3,'fiber':0.0,'weights':{'pote':170.0,'grama':1.0}},
  'iogurte_natural': {'cal_100g':61,'protein':3.5,'carbs':4.7,'fat':3.3,'fiber':0.0,'weights':{'pote':170.0,'grama':1.0}},
  'abacate': {'cal_100g':96,'protein':1.2,'carbs':6.0,'fat':8.4,'fiber':6.3,'weights':{'porcao':100.0,'grama':1.0}},
  'farofa': {'cal_100g':365,'protein':2.5,'carbs':70.0,'fat':8.0,'fiber':3.0,'weights':{'colher':20.0,'porcao':50.0,'grama':1.0}},
  'lentilha': {'cal_100g':116,'protein':9.0,'carbs':20.0,'fat':0.4,'fiber':7.9,'weights':{'concha':120.0,'colher':30.0,'grama':1.0}},
  'atum': {'cal_100g':116,'protein':26.0,'carbs':0.0,'fat':1.0,'fiber':0.0,'weights':{'lata':120.0,'porcao':100.0,'grama':1.0}},
  'omelete': {'cal_100g':154,'protein':11.0,'carbs':1.0,'fat':12.0,'fiber':0.0,'weights':{'unidade':120.0,'porcao':100.0,'grama':1.0}},
  'refrigerante': {'cal_100g':42,'protein':0.0,'carbs':10.6,'fat':0.0,'fiber':0.0,'weights':{'lata':350.0,'copo':200.0,'ml':1.0}},
  'biscoito': {'cal_100g':450,'protein':5.0,'carbs':65.0,'fat':18.0,'fiber':2.0,'weights':{'unidade':15.0,'pacote':100.0,'grama':1.0}},
  'salsicha': {'cal_100g':300,'protein':12.0,'carbs':3.0,'fat':26.0,'fiber':0.0,'weights':{'unidade':50.0,'grama':1.0}},
  'nugget': {'cal_100g':280,'protein':15.0,'carbs':16.0,'fat':17.0,'fiber':1.0,'weights':{'unidade':20.0,'porcao':100.0,'grama':1.0}},
  'salgadinho': {'cal_100g':540,'protein':6.0,'carbs':53.0,'fat':34.0,'fiber':3.0,'weights':{'pacote':50.0,'porcao':100.0,'grama':1.0}},
  'abobora': {'cal_100g':26,'protein':1.0,'carbs':6.5,'fat':0.1,'fiber':0.5,'weights':{'porcao':100.0,'unidade':150.0,'grama':1.0}},
  'acai': {'cal_100g':110,'protein':1.5,'carbs':20.0,'fat':3.0,'fiber':3.0,'weights':{'porcao':200.0,'copo':300.0,'grama':1.0}},
  'cafe': {'cal_100g':2,'protein':0.3,'carbs':0.0,'fat':0.0,'fiber':0.0,'weights':{'xicara':240.0,'copo':200.0,'ml':1.0}},
  'acucar': {'cal_100g':387,'protein':0.0,'carbs':100.0,'fat':0.0,'fiber':0.0,'weights':{'colher':12.0,'grama':1.0}},
  'leite': {'cal_100g':61,'protein':3.2,'carbs':4.8,'fat':3.3,'fiber':0.0,'weights':{'copo':200.0,'xicara':240.0,'ml':1.0}},
  'fruta': {'cal_100g':52,'protein':0.5,'carbs':13.0,'fat':0.2,'fiber':2.0,'weights':{'unidade':100.0,'porcao':100.0,'grama':1.0}},
  'couve': {'cal_100g':49,'protein':4.3,'carbs':8.8,'fat':0.9,'fiber':3.6,'weights':{'porcao':80.0,'grama':1.0}},
  'hamburguer': {'cal_100g':250,'protein':13.0,'carbs':30.0,'fat':10.0,'fiber':2.0,'weights':{'unidade':150.0,'grama':1.0}},
  'pizza': {'cal_100g':266,'protein':11.0,'carbs':33.0,'fat':10.0,'fiber':2.0,'weights':{'fatia':100.0,'unidade':100.0,'grama':1.0}},
  'x_bacon': {'cal_100g':325,'protein':16.0,'carbs':21.0,'fat':20.0,'fiber':1.0,'weights':{'unidade':200.0,'grama':1.0}},
  'cheeseburger': {'cal_100g':260,'protein':13.5,'carbs':19.0,'fat':14.5,'fiber':1.0,'weights':{'unidade':200.0,'grama':1.0}},
  'hot_dog_completo': {'cal_100g':280,'protein':10.0,'carbs':29.0,'fat':13.5,'fiber':1.5,'weights':{'unidade':200.0,'grama':1.0}},
  'pizza_calabresa_catupiry': {'cal_100g':310,'protein':12.5,'carbs':29.0,'fat':16.5,'fiber':1.5,'weights':{'porcao':200.0,'fatia':100.0,'grama':1.0}},
  'yakisoba_frango': {'cal_100g':260,'protein':15.0,'carbs':31.0,'fat':8.0,'fiber':2.5,'weights':{'porcao':200.0,'grama':1.0}},
  'x_tudo': {'cal_100g':375,'protein':18.0,'carbs':24.0,'fat':22.5,'fiber':1.5,'weights':{'unidade':200.0,'grama':1.0}},
  'coca_cola': {'cal_100g':42,'protein':0.0,'carbs':10.5,'fat':0.0,'fiber':0.0,'weights':{'copo':200.0,'lata':350.0,'ml':1.0}},
  'coca_cola_zero': {'cal_100g':0.5,'protein':0.0,'carbs':0.0,'fat':0.0,'fiber':0.0,'weights':{'copo':200.0,'lata':350.0,'ml':1.0}},
};

const List<String> availableFoodNames = [
  'arroz',
  'arroz integral',
  'feijão',
  'frango',
  'carne',
  'peixe',
  'ovo',
  'batata',
  'batata frita',
  'batata-doce',
  'mandioca',
  'miojo',
  'salada',
  'legumes',
  'brócolis',
  'cenoura',
  'tomate',
  'macarrão',
  'pão',
  'pão francês',
  'pão integral',
  'pão de queijo',
  'queijo',
  'presunto',
  'cuscuz',
  'tapioca',
  'banana',
  'aveia',
  'iogurte',
  'iogurte natural',
  'abacate',
  'farofa',
  'lentilha',
  'atum',
  'omelete',
  'refrigerante',
  'biscoito',
  'salsicha',
  'nugget',
  'salgadinho',
  'abóbora',
  'açaí',
  'café',
  'açúcar',
  'leite',
  'fruta',
  'couve',
  'hambúrguer',
  'pizza',
  'x-bacon',
  'cheeseburger',
  'hot dog completo',
  'pizza de calabresa com catupiry',
  'yakisoba de frango',
  'x-tudo',
  'coca-cola',
  'coca-cola zero',
];

String _foodKey(String food) =>
    normalizeMealText(food).replaceAll(' ', '_').replaceAll('-', '_');

MealItemAnalysis analyzeFoodItem(String food, double qty, String unit) {
  final key = _foodKey(food);
  const humanNames = {
    'batata_frita': 'Batata Frita',
    'arroz_integral': 'Arroz Integral',
    'arroz': 'Arroz',
    'feijao': 'Feijão',
    'frango': 'Frango',
    'ovo': 'Ovo',
    'miojo': 'Miojo',
    'salada': 'Salada',
    'macarrao': 'Macarrão',
    'pao': 'Pão',
    'pao_frances': 'Pão francês',
    'pao_integral': 'Pão integral',
    'pao_de_queijo': 'Pão de queijo',
    'brocolis': 'Brócolis',
    'batata_doce': 'Batata-doce',
    'abobora': 'Abóbora',
    'acai': 'Açaí',
    'cafe': 'Café',
    'acucar': 'Açúcar',
    'hamburguer': 'Hambúrguer',
    'iogurte_natural': 'Iogurte natural',
    'x_bacon': 'X-bacon',
    'cheeseburger': 'Cheeseburger',
    'hot_dog_completo': 'Hot dog completo',
    'pizza_calabresa_catupiry': 'Pizza de calabresa com catupiry',
    'yakisoba_frango': 'Yakisoba de frango',
    'x_tudo': 'X-tudo',
    'coca_cola': 'Coca-Cola',
    'coca_cola_zero': 'Coca-Cola Zero',
  };
  const carbos = {
    'arroz',
    'arroz_integral',
    'macarrao',
    'batata',
    'pao',
    'pao_frances',
    'pao_integral',
    'pao_de_queijo',
    'tapioca',
    'cuscuz',
    'farofa',
    'mandioca',
    'aveia',
    'batata_frita',
    'batata_doce',
    'acai',
    'yakisoba_frango',
  };
  const proteins = {
    'carne',
    'frango',
    'peixe',
    'ovo',
    'omelete',
    'feijao',
    'lentilha',
    'queijo',
    'atum',
    'iogurte',
    'iogurte_natural',
    'leite',
  };
  const fibers = {
    'salada',
    'legumes',
    'brocolis',
    'cenoura',
    'tomate',
    'banana',
    'abobora',
    'abacate',
    'fruta',
    'couve',
  };
  const processed = {
    'miojo': 'Ultraprocessado: rico em sódio e com baixa variedade de alimentos.',
    'salsicha': 'Alimento processado que pode ter alto teor de sódio.',
    'nugget': 'Ultraprocessado que costuma combinar farinha, gordura e sódio.',
    'refrigerante': 'Bebida açucarada com pouco valor nutricional.',
    'coca_cola': 'Refrigerante açucarado que aumenta a carga de açúcar da refeição.',
    'coca_cola_zero': 'Refrigerante sem açúcar; reduz a carga de açúcar, mas não substitui alimentos nutritivos.',
    'biscoito': 'Pode concentrar farinha refinada, gordura e/ou açúcar.',
    'salgadinho': 'Geralmente rico em sódio e gordura.',
    'batata_frita': 'Preparação geralmente mais densa em energia, gordura e sódio.',
    'hamburguer': 'Preparação que pode concentrar energia, gordura e sódio conforme os acompanhamentos.',
    'pizza': 'Combinação de massa, queijo e cobertura que pode concentrar energia, gordura e sódio.',
    'x_bacon': 'Hambúrguer com bacon e queijo; preparação densa em energia, gordura e sódio.',
    'cheeseburger': 'Hambúrguer com queijo e pão, com densidade energética relevante.',
    'hot_dog_completo': 'Pão, salsicha e acompanhamentos; costuma concentrar sódio e gordura.',
    'pizza_calabresa_catupiry': 'Estimativa para duas fatias; combinação rica em carboidratos, gordura e sódio.',
    'x_tudo': 'Lanche com vários recheios; geralmente concentra calorias, gordura e sódio.',
    'presunto': 'Embutido que pode contribuir bastante para o teor de sódio.',
  };

  final db = foodDatabase[key];
  final weights = db == null
      ? <String, double>{}
      : (db['weights'] as Map).map(
          (k, v) => MapEntry(k.toString(), (v as num).toDouble()),
        );
  final effectiveUnit = weights.containsKey(unit)
      ? unit
      : (weights.isEmpty ? unit : weights.keys.first);
  final factor = qty * (weights[effectiveUnit] ?? 1.0) / 100.0;
  num value(String field) => db == null ? 0 : (db[field] as num? ?? 0);
  final type = processed.containsKey(key)
      ? 'processed'
      : proteins.contains(key)
          ? 'protein'
          : carbos.contains(key)
              ? 'carb'
              : fibers.contains(key)
                  ? 'fiber'
                  : 'unknown';
  final detail = processed[key] ??
      (type == 'protein'
          ? 'Fonte de proteína que contribui para manutenção muscular e saciedade.'
          : type == 'carb'
              ? 'Fonte de energia para o organismo.'
              : type == 'fiber'
                  ? 'Contribui para a saúde intestinal e maior saciedade.'
                  : 'Alimento identificado.');
  final name = humanNames[key] ??
      (food.isEmpty ? 'Alimento' : food[0].toUpperCase() + food.substring(1));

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
    foodName: name,
    type: type,
    isWarning: processed.containsKey(key),
    detail: detail,
    caloriesPer100g: db == null ? 0 : db['cal_100g'] as num,
    unitWeights: weights,
    quantity: qty,
    unit: effectiveUnit,
    actualCalories: value('cal_100g').toDouble() * factor,
    actualProtein: value('protein').toDouble() * factor,
    actualCarbs: value('carbs').toDouble() * factor,
    actualFat: value('fat').toDouble() * factor,
    actualFiber: value('fiber').toDouble() * factor,
  );
}

double portionStep(String unit) {
  if (unit == 'grama' || unit == 'g') return 10;
  if (unit == 'ml') return 50;
  return 1;
}

MealAnalysisReport reportFromItems(
  String input,
  List<MealItemAnalysis> items,
  num? calories,
) {
  final protein = items.fold<double>(0, (s, i) => s + i.protein);
  final carbs = items.fold<double>(0, (s, i) => s + i.carbs);
  final fat = items.fold<double>(0, (s, i) => s + i.fat);
  final fiber = items.fold<double>(0, (s, i) => s + i.fiber);
  final total = items.fold<double>(0, (s, i) => s + i.calories);

  final itemsKey = items.map((item) => item.foodName).join(' ');
  final remoteFeedback = FeedbackService().getFeedbackForMeal(itemsKey) ??
      FeedbackService().getFeedbackForMeal(input);
  final catalog = remoteFeedback ??
      _feedbackByCanonical[canonicalMealFeedbackKey(itemsKey)] ??
      _feedbackByCanonical[canonicalMealFeedbackKey(input)];
  if (catalog != null) {
    return MealAnalysisReport(
      overallTitle: catalog.title,
      overallStatus: catalog.status,
      overallBody: catalog.body,
      improvement: catalog.improvement,
      itemDetails: items,
      totalCalories: calories ?? total,
      protein: protein,
      carbs: carbs,
      fat: fat,
      fiber: fiber,
    );
  }

  final hasProcessed = items.any((item) => item.isWarning);
  final hasProtein = items.any((item) => item.type == 'protein');
  final hasCarb = items.any((item) => item.type == 'carb');
  final hasFiber = items.any((item) => item.type == 'fiber');
  String title;
  String status;
  String body;
  String improvement;
  if (hasProcessed) {
    title = 'Alerta de Processados';
    status = 'important';
    body =
        'Sua refeição contém um alimento processado ou ultraprocessado. Observe especialmente sódio, açúcares e gorduras conforme o produto.';
    improvement =
        'Quando possível, combine com alimentos in natura e varie as fontes de proteína e vegetais.';
  } else if (hasProtein && hasCarb && hasFiber) {
    title = 'Prato Equilibrado!';
    status = 'positive';
    body =
        'A refeição combina fonte de energia, proteína e alimentos vegetais ricos em fibras.';
    improvement =
        'Varie os legumes e verduras e ajuste as porções ao seu contexto alimentar.';
  } else if (!hasProtein) {
    title = 'Falta Proteína';
    status = 'attention';
    body =
        'A refeição fornece energia, mas não foi identificada uma fonte clara de proteína.';
    improvement = 'Considere ovos, frango, peixe, tofu ou leguminosas.';
  } else if (!hasFiber) {
    title = 'Faltam Fibras';
    status = 'attention';
    body =
        'Há uma fonte de proteína, mas faltam alimentos vegetais ricos em fibras na combinação identificada.';
    improvement = 'Adicione salada, legumes, verduras ou uma fruta.';
  } else if (!hasCarb) {
    title = 'Baixo Carboidrato';
    status = 'information';
    body =
        'A combinação identificada tem proteína e/ou fibras, mas pouca fonte de carboidrato.';
    improvement =
        'Se fizer sentido para sua alimentação, inclua uma porção de arroz, batata, mandioca ou outro carboidrato.';
  } else {
    title = 'Análise Geral';
    status = 'information';
    body = 'Analisamos os alimentos identificados na refeição.';
    improvement =
        'Varie grupos alimentares e ajuste as porções ao longo do dia.';
  }

  return MealAnalysisReport(
    overallTitle: title,
    overallStatus: status,
    overallBody: body,
    improvement: improvement,
    itemDetails: items,
    totalCalories: calories ?? total,
    protein: protein,
    carbs: carbs,
    fat: fat,
    fiber: fiber,
  );
}

const _units = {
  'colher',
  'concha',
  'pacote',
  'unidade',
  'fatia',
  'porcao',
  'grama',
  'g',
  'ml',
  'xicara',
  'pedaco',
  'bife',
  'file',
  'pote',
  'lata',
  'copo',
};

const _numberWords = {
  'um': 1.0,
  'uma': 1.0,
  'dois': 2.0,
  'duas': 2.0,
  'tres': 3.0,
  'quatro': 4.0,
  'cinco': 5.0,
  'seis': 6.0,
  'sete': 7.0,
  'oito': 8.0,
  'nove': 9.0,
  'dez': 10.0,
  'meia': 0.5,
  'meio': 0.5,
};

final List<({List<String> tokens, String food})> _knownFoodPhrases = () {
  final phrases = <String, String>{};
  for (final food in availableFoodNames) {
    phrases[normalizeMealText(food)] = food;
  }
  for (final key in foodDatabase.keys) {
    phrases.putIfAbsent(normalizeMealText(key.replaceAll('_', ' ')), () => key);
  }
  final result = phrases.entries
      .map(
        (entry) => (
          tokens: entry.key.split(' ').where((word) => word.isNotEmpty).toList(),
          food: entry.value,
        ),
      )
      .toList()
    ..sort((a, b) {
      final byTokens = b.tokens.length.compareTo(a.tokens.length);
      return byTokens != 0
          ? byTokens
          : b.tokens.join(' ').length.compareTo(a.tokens.join(' ').length);
    });
  return result;
}();

MealAnalysisReport findMealAnalysisSmart(String input, num? calories) {
  final segments = input
      .split(RegExp(r'[,;\n]|\s+(?:e|com)\s+', caseSensitive: false))
      .map((segment) => segment.trim())
      .where((segment) => segment.isNotEmpty);
  final items = <MealItemAnalysis>[];
  const fillers = {
    'comi',
    'comei',
    'comer',
    'comendo',
    'tomei',
    'bebi',
    'hoje',
    'ontem',
    'agora',
  };

  for (final segment in segments) {
    final words = normalizeMealText(segment)
        .split(' ')
        .where((word) => word.isNotEmpty && !fillers.contains(word))
        .toList();
    var index = 0;
    while (index < words.length) {
      var quantity = 1.0;
      var unit = 'unidade';
      var hasQuantity = false;

      final attached = RegExp(r'^(\d+(?:\.\d+)?)(g|ml)$').firstMatch(words[index]);
      final numeric = double.tryParse(words[index].replaceAll(',', '.'));
      if (attached != null) {
        quantity = double.parse(attached.group(1)!);
        unit = attached.group(2) == 'g' ? 'grama' : 'ml';
        hasQuantity = true;
        index++;
      } else if (numeric != null || _numberWords.containsKey(words[index])) {
        quantity = numeric ?? _numberWords[words[index]]!;
        hasQuantity = true;
        index++;
        if (index < words.length && _units.contains(words[index])) {
          unit = words[index] == 'g' ? 'grama' : words[index];
          index++;
        }
      }

      if (index >= words.length) break;

      ({List<String> tokens, String food})? match;
      for (final phrase in _knownFoodPhrases) {
        if (index + phrase.tokens.length > words.length) continue;
        var matches = true;
        for (var offset = 0; offset < phrase.tokens.length; offset++) {
          if (words[index + offset] != phrase.tokens[offset]) {
            matches = false;
            break;
          }
        }
        if (matches) {
          match = phrase;
          break;
        }
      }

      if (match == null) {
        items.add(analyzeFoodItem(words[index], quantity, unit));
        index++;
        continue;
      }

      index += match.tokens.length;
      if (!hasQuantity && index < words.length) {
        final trailingAttached =
            RegExp(r'^(\d+(?:\.\d+)?)(g|ml)$').firstMatch(words[index]);
        final trailingNumeric =
            double.tryParse(words[index].replaceAll(',', '.'));
        if (trailingAttached != null) {
          quantity = double.parse(trailingAttached.group(1)!);
          unit = trailingAttached.group(2) == 'g' ? 'grama' : 'ml';
          index++;
        } else if (trailingNumeric != null ||
            _numberWords.containsKey(words[index])) {
          quantity = trailingNumeric ?? _numberWords[words[index]]!;
          index++;
          if (index < words.length && _units.contains(words[index])) {
            unit = words[index] == 'g' ? 'grama' : words[index];
            index++;
          }
        }
      }
      items.add(analyzeFoodItem(match.food, quantity, unit));
    }
  }

  return reportFromItems(input, items, calories);
}
