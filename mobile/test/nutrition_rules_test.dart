import 'package:flutter_test/flutter_test.dart';
import 'package:nutria/models/meal_feedback.dart';
import 'package:nutria/pages/meal_matching.dart';
import 'package:nutria/pages/real_meal_matching.dart';
import 'package:nutria/services/feedback_service.dart';

void main() {
  group('catálogo nutricional', () {
    test('todo alimento sugerido tem macros e pesos', () {
      for (final food in availableFoodNames) {
        final item = analyzeFoodItem(food, 1, 'unidade');
        expect(item.unitWeights, isNotEmpty, reason: food);
        expect(item.calories, greaterThan(0), reason: food);
      }
    });

    test('alimentos antes zerados agora têm estimativa', () {
      for (final food in [
        'atum',
        'omelete',
        'refrigerante',
        'biscoito',
        'salsicha',
        'nugget',
        'salgadinho',
        'abóbora',
      ]) {
        expect(
          analyzeFoodItem(food, 1, 'unidade').calories,
          greaterThan(0),
          reason: food,
        );
      }
    });

    test('quantidades e unidades são respeitadas', () {
      expect(
        findMealAnalysisSmart('2 ovos', null).totalCalories,
        closeTo(155, 0.01),
      );
      expect(
        findMealAnalysisSmart('100g de arroz', null).totalCalories,
        closeTo(130, 0.01),
      );
      expect(
        findMealAnalysisSmart('2 colheres de arroz', null).totalCalories,
        closeTo(65, 0.01),
      );
    });
  });

  group('feedbacks', () {
    tearDown(() => FeedbackService().debugClearFeedbackForTesting());

    test('chave canônica ignora ordem e acentos', () {
      expect(
        canonicalMealFeedbackKey('salada, ovo e arroz'),
        canonicalMealFeedbackKey('Arroz, Ovo e Salada'),
      );
      expect(
        canonicalMealFeedbackKey('feijão e arroz'),
        canonicalMealFeedbackKey('arroz e feijao'),
      );
    });

    test('catálogo local antes morto é usado independentemente da ordem', () {
      final report = findMealAnalysisSmart('salada, ovo e arroz', null);
      expect(report.overallTitle, 'Boa combinação');
    });

    test('feedback remoto tem prioridade sobre o catálogo local', () {
      FeedbackService().debugSetFeedbackForTesting(
        'arroz, ovo e salada',
        const MealFeedback(
          'Feedback remoto',
          'positive',
          'Texto vindo da tabela meal_feedbacks.',
          'Continue variando.',
        ),
      );

      final report = findMealAnalysisSmart('salada, ovo e arroz', null);
      expect(report.overallTitle, 'Feedback remoto');
    });
  });

  group('pratos reais', () {
    test('combo completo é reconhecido em qualquer ordem', () {
      final report = findRealMealAnalysis(
        'Coca-Cola, batata frita e X-bacon',
        null,
      );
      expect(report, isNotNull);
      expect(report!.overallTitle, 'Lanche completo e bem denso');
      expect(report.itemDetails, hasLength(3));
    });

    test('item principal sozinho não inventa acompanhamentos', () {
      final xBacon = findRealMealAnalysis('comi um x-bacon', null);
      expect(xBacon, isNotNull);
      expect(xBacon!.itemDetails.map((item) => item.foodName), ['X-bacon']);

      final cheeseburger = findRealMealAnalysis('cheeseburger', null);
      expect(cheeseburger, isNotNull);
      expect(
        cheeseburger!.itemDetails.map((item) => item.foodName),
        ['Cheeseburger'],
      );
    });

    test('x-tudo funciona sozinho e com acompanhamentos citados', () {
      final alone = findRealMealAnalysis('x-tudo', null);
      expect(alone, isNotNull);
      expect(alone!.itemDetails.map((item) => item.foodName), ['X-tudo']);

      final combo = findRealMealAnalysis(
        'refrigerante, x-tudo e batata frita',
        null,
      );
      expect(combo, isNotNull);
      expect(combo!.itemDetails, hasLength(3));
      expect(combo.overallTitle, 'Combo de lanchonete bem denso');
    });
  });
}
