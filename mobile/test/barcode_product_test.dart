import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutria/models/catalog_product.dart';
import 'package:nutria/pages/barcode_product_page.dart';
import 'package:nutria/theme.dart';

void main() {
  group('validação GTIN/EAN', () {
    test('aceita GTIN-8, GTIN-12, GTIN-13 e GTIN-14 válidos', () {
      expect(isValidGtin('96385074'), isTrue);
      expect(isValidGtin('012345678905'), isTrue);
      expect(isValidGtin('5901234123457'), isTrue);
      expect(isValidGtin('10012345678902'), isTrue);
    });

    test('normaliza espaços e hífens', () {
      expect(normalizeBarcode('5901 234-123457'), '5901234123457');
      expect(isValidGtin('5901 234-123457'), isTrue);
    });

    test('rejeita dígito verificador, tamanho e caracteres inválidos', () {
      expect(isValidGtin('5901234123458'), isFalse);
      expect(isValidGtin('1234567'), isFalse);
      expect(isValidGtin('590123412345A'), isFalse);
      expect(normalizeBarcode('  '), isNull);
    });
  });

  group('produto do catálogo', () {
    test('faz parsing tolerante de números, strings e nulos', () {
      final product = CatalogProduct.fromMap({
        'barcode': '5901234123457',
        'product_name': 'Iogurte natural',
        'brand': 'Marca Exemplo',
        'serving_size': '170',
        'serving_unit': 'g',
        'calories': 102,
        'carbohydrates': '12,5',
        'protein': '5.1',
        'total_fat': null,
        'fiber': '',
        'validation_status': 'validated',
      });

      expect(product.name, 'Iogurte natural');
      expect(product.servingSize, 170);
      expect(product.calories, 102);
      expect(product.carbohydrates, 12.5);
      expect(product.protein, 5.1);
      expect(product.totalFat, isNull);
      expect(product.fiber, isNull);
    });

    test('escala macros pela quantidade consumida', () {
      const product = CatalogProduct(
        barcode: '5901234123457',
        name: 'Produto',
        servingSize: 50,
        servingUnit: 'g',
        calories: 100,
        carbohydrates: 20,
        protein: 4,
        totalFat: 2,
        fiber: 1,
        sodium: 80,
      );

      final nutrition = product.scaledNutrition(75);

      expect(nutrition.factor, 1.5);
      expect(nutrition.calories, 150);
      expect(nutrition.carbohydrates, 30);
      expect(nutrition.protein, 6);
      expect(nutrition.totalFat, 3);
      expect(nutrition.fiber, 1.5);
      expect(nutrition.sodium, 120);
    });

    test('sem porção de referência usa número de porções', () {
      const product = CatalogProduct(
        barcode: '5901234123457',
        name: 'Produto',
        calories: 90,
        protein: 3,
      );

      expect(product.quantityUnit, 'porção');
      expect(product.defaultQuantity, 1);
      expect(product.scaledNutrition(2).calories, 180);
      expect(product.scaledNutrition(2).protein, 6);
    });
  });

  testWidgets('resultado recalcula valores ao alterar a quantidade',
      (tester) async {
    const product = CatalogProduct(
      barcode: '5901234123457',
      name: 'Iogurte natural',
      brand: 'Marca Exemplo',
      servingSize: 100,
      servingUnit: 'g',
      calories: 60,
      carbohydrates: 5,
      protein: 3,
      totalFat: 2,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: NutriTheme.light(),
        home: const BarcodeProductPage(product: product),
      ),
    );

    expect(find.text('Iogurte natural'), findsOneWidget);
    expect(find.text('60 kcal'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '200');
    await tester.pump();

    expect(find.text('120 kcal'), findsOneWidget);
    expect(find.text('10 g'), findsOneWidget);
    expect(find.text('6 g'), findsOneWidget);
  });
}
