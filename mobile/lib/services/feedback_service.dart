import 'dart:developer' as developer;

import '../models/meal_feedback.dart';
import '../supabase_config.dart';

class FeedbackService {
  static final FeedbackService _instance = FeedbackService._internal();
  factory FeedbackService() => _instance;
  FeedbackService._internal();

  final Map<String, MealFeedback> _cache = {};
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      final data = await supabase
          .from('meal_feedbacks')
          .select('meal_name, title, status, body, improvement');

      final rows = data as List<dynamic>;
      final loaded = <String, MealFeedback>{};
      for (final row in rows) {
        if (row is! Map) continue;
        final map = Map<String, dynamic>.from(row);
        final mealName = map['meal_name']?.toString().trim() ?? '';
        if (mealName.isEmpty) continue;
        loaded[canonicalMealFeedbackKey(mealName)] =
            MealFeedback.fromMap(map);
      }

      _cache
        ..clear()
        ..addAll(loaded);
      _initialized = true;
    } catch (e, stackTrace) {
      // O catálogo local continua funcionando se a tabela remota estiver
      // indisponível; a falha fica registrada apenas para diagnóstico.
      developer.log(
        'Error initializing FeedbackService',
        name: 'FeedbackService',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  MealFeedback? getFeedbackForMeal(String mealName) {
    return _cache[canonicalMealFeedbackKey(mealName)];
  }

  Map<String, MealFeedback> get allFeedbacks => Map.unmodifiable(_cache);

  /// Permite testar a prioridade do feedback remoto sem acessar o Supabase.
  void debugSetFeedbackForTesting(String mealName, MealFeedback feedback) {
    _cache[canonicalMealFeedbackKey(mealName)] = feedback;
  }

  void debugClearFeedbackForTesting() => _cache.clear();
}
