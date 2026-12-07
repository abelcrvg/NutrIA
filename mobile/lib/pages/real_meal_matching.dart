import '../models/meal_feedback.dart';
import '../services/feedback_service.dart';
import 'meal_matching.dart';

class RealMealDefinition {
  final String id;
  final List<String> components;
  final MealFeedback feedback;

  const RealMealDefinition({
    required this.id,
    required this.components,
    required this.feedback,
  });
}

const _realMeals = <RealMealDefinition>[
  RealMealDefinition(
    id: 'x_bacon_batata_coca',
    components: ['x_bacon', 'batata_frita', 'coca_cola'],
    feedback: MealFeedback(
      'Lanche completo e bem denso',
      'important',
      'O X-bacon com batata frita e Coca-Cola reúne proteína e carboidratos, mas também concentra gordura, sódio e açúcar em uma única refeição. A combinação é bastante densa em energia, principalmente pela fritura, bacon, queijo e bebida açucarada.',
      'Se esse tipo de lanche for frequente, escolha água ou refrigerante sem açúcar e reduza a porção de fritas. Inclua vegetais ou fruta em outras refeições do dia.',
    ),
  ),
  RealMealDefinition(
    id: 'cheeseburger_batata_coca_zero',
    components: ['cheeseburger', 'batata_frita', 'coca_cola_zero'],
    feedback: MealFeedback(
      'Combo de lanchonete identificado',
      'attention',
      'O cheeseburger com batata frita forma um combo com boa quantidade de carboidratos, gordura e proteína. A Coca-Cola Zero reduz o açúcar da refeição, mas não muda a densidade energética do hambúrguer e das fritas.',
      'Para equilibrar melhor o dia, priorize vegetais e fruta ou leguminosa em outras refeições. Para reduzir calorias, a maior diferença costuma vir das fritas e dos molhos.',
    ),
  ),
  RealMealDefinition(
    id: 'hotdog_completo_refri',
    components: ['hot_dog_completo', 'refrigerante'],
    feedback: MealFeedback(
      'Cachorro-quente completo',
      'attention',
      'O cachorro-quente completo combina pão, salsicha e vários acompanhamentos, normalmente com bastante sódio. Com refrigerante, a refeição ganha açúcar sem acrescentar fibras ou micronutrientes relevantes.',
      'Inclua verduras, legumes ou fruta no restante do dia e prefira água ou uma bebida sem açúcar quando possível.',
    ),
  ),
  RealMealDefinition(
    id: 'pizza_calabresa_catupiry_refri',
    components: ['pizza_calabresa_catupiry', 'refrigerante'],
    feedback: MealFeedback(
      'Pizza com alta densidade energética',
      'important',
      'Calabresa, queijo e catupiry tornam essa pizza uma combinação rica em gordura e sódio. O refrigerante acrescenta açúcar quando é a versão tradicional, enquanto a refeição oferece pouca fibra se não houver vegetais ou outros acompanhamentos.',
      'Controle a quantidade de fatias e, se possível, combine com salada. Trocar o refrigerante comum por água ou uma versão sem açúcar reduz a carga de açúcar da refeição.',
    ),
  ),
  RealMealDefinition(
    id: 'yakisoba_frango_refri',
    components: ['yakisoba_frango', 'refrigerante'],
    feedback: MealFeedback(
      'Yakisoba com boa variedade, mas atenção ao sódio',
      'attention',
      'O yakisoba de frango combina macarrão, proteína e vegetais, o que dá mais variedade ao prato. O principal ponto de atenção costuma ser o molho, que pode elevar bastante o sódio; o refrigerante comum ainda adiciona açúcar.',
      'Priorize uma boa quantidade de vegetais no prato e, quando possível, escolha água ou bebida sem açúcar.',
    ),
  ),
];

/// Frases reconhecidas como um único componente. A ordem é da frase mais
/// longa para a mais curta para "coca cola zero" não virar "coca cola".
const _entityPhrases = <String, String>{
  'pizza de calabresa com catupiry': 'pizza_calabresa_catupiry',
  'pizza calabresa catupiry': 'pizza_calabresa_catupiry',
  'calabresa catupiry': 'pizza_calabresa_catupiry',
  'cachorro quente completo': 'hot_dog_completo',
  'hot dog completo': 'hot_dog_completo',
  'hotdog completo': 'hot_dog_completo',
  'yakisoba de frango': 'yakisoba_frango',
  'yakisoba com frango': 'yakisoba_frango',
  'yakisoba frango': 'yakisoba_frango',
  'coca cola zero': 'coca_cola_zero',
  'coca zero': 'coca_cola_zero',
  'x tudo completo': 'x_tudo',
  'batata frita': 'batata_frita',
  'cheese burger': 'cheeseburger',
  'coca cola': 'coca_cola',
  'x bacon': 'x_bacon',
  'x tudo': 'x_tudo',
  'cheeseburger': 'cheeseburger',
  'refrigerante': 'refrigerante',
  'fritas': 'batata_frita',
  'coca': 'coca_cola',
};

const _ignoredWords = {
  'comi',
  'comei',
  'comer',
  'comendo',
  'tomei',
  'bebi',
  'hoje',
  'ontem',
  'agora',
  'almoco',
  'jantar',
  'lanche',
  'cafe',
  'manha',
  'tarde',
  'noite',
  'um',
  'uma',
  'uns',
  'umas',
  'no',
  'na',
  'nos',
  'nas',
  'ao',
  'aos',
};

({List<String> entities, List<String> leftover}) _parseRealMeal(String input) {
  var value = normalizeMealText(input)
      .replaceAll('_', ' ')
      .replaceAll('-', ' ');
  // normalizeMealText remove "de/com"; as frases acima são comparadas na
  // mesma forma normalizada.
  final phrases = _entityPhrases.entries.toList()
    ..sort((a, b) => b.key.length.compareTo(a.key.length));

  for (final entry in phrases) {
    final normalizedPhrase = normalizeMealText(entry.key)
        .replaceAll('_', ' ')
        .replaceAll('-', ' ');
    value = value.replaceAll(
      RegExp('\\b${RegExp.escape(normalizedPhrase)}\\b'),
      ' ${entry.value} ',
    );
  }

  final entities = <String>[];
  final leftover = <String>[];
  for (final token in value.split(RegExp(r'\s+'))) {
    if (token.isEmpty || _ignoredWords.contains(token)) continue;
    if (_entityPhrases.values.contains(token)) {
      if (!entities.contains(token)) entities.add(token);
    } else {
      leftover.add(token);
    }
  }
  return (entities: entities, leftover: leftover);
}

MealItemAnalysis _realComponent(String component) {
  switch (component) {
    case 'batata_frita':
      return analyzeFoodItem('batata frita', 1, 'porcao');
    case 'refrigerante':
      return analyzeFoodItem('refrigerante', 1, 'lata');
    case 'coca_cola':
      return analyzeFoodItem('coca-cola', 1, 'copo');
    case 'coca_cola_zero':
      return analyzeFoodItem('coca-cola zero', 1, 'copo');
    case 'x_bacon':
      return analyzeFoodItem('x-bacon', 1, 'unidade');
    case 'cheeseburger':
      return analyzeFoodItem('cheeseburger', 1, 'unidade');
    case 'hot_dog_completo':
      return analyzeFoodItem('hot dog completo', 1, 'unidade');
    case 'pizza_calabresa_catupiry':
      return analyzeFoodItem('pizza de calabresa com catupiry', 1, 'porcao');
    case 'yakisoba_frango':
      return analyzeFoodItem('yakisoba de frango', 1, 'porcao');
    case 'x_tudo':
      return analyzeFoodItem('x-tudo', 1, 'unidade');
    default:
      return analyzeFoodItem(component, 1, 'unidade');
  }
}

MealAnalysisReport? findRealMealAnalysis(String input, num? calories) {
  final parsed = _parseRealMeal(input);
  if (parsed.entities.isEmpty) return null;

  // Quantidades e outros alimentos são tratados pelo parser geral, que agora
  // também conhece os pratos reais no catálogo. Isso evita descartar itens
  // como salada ou ignorar "2 x-tudo".
  final hasQuantity = parsed.leftover.any(
    (token) => double.tryParse(token) != null,
  );
  if (parsed.leftover.isNotEmpty || hasQuantity) return null;

  final entities = parsed.entities.toSet();
  final items = parsed.entities.map(_realComponent).toList();
  final total = items.fold<double>(0, (sum, item) => sum + item.calories);
  final protein = items.fold<double>(0, (sum, item) => sum + item.protein);
  final carbs = items.fold<double>(0, (sum, item) => sum + item.carbs);
  final fat = items.fold<double>(0, (sum, item) => sum + item.fat);
  final fiber = items.fold<double>(0, (sum, item) => sum + item.fiber);

  MealFeedback? feedback = FeedbackService().getFeedbackForMeal(
    items.map((item) => item.foodName).join(' '),
  );
  if (feedback == null) {
    for (final meal in _realMeals) {
      if (meal.components.length == entities.length &&
          meal.components.every(entities.contains)) {
        feedback = meal.feedback;
        break;
      }
    }
  }

  if (feedback != null) {
    return MealAnalysisReport(
      overallTitle: feedback.title,
      overallStatus: feedback.status,
      overallBody: feedback.body,
      improvement: feedback.improvement,
      itemDetails: items,
      totalCalories: calories ?? total,
      protein: protein,
      carbs: carbs,
      fat: fat,
      fiber: fiber,
    );
  }

  // Item principal sozinho ou combo parcial: usa somente o que foi citado,
  // sem inventar batata frita, refrigerante ou outro acompanhamento.
  return reportFromItems(input, items, calories);
}
