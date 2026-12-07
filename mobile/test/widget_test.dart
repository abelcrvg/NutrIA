import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutria/theme.dart';

void main() {
  testWidgets('componentes básicos do NutrIA renderizam', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: NutriTheme.light(),
        home: const Scaffold(
          body: NutrIACard(
            child: NutrIABadge(text: 'Hoje', icon: Icons.today_outlined),
          ),
        ),
      ),
    );

    expect(find.text('Hoje'), findsOneWidget);
    expect(find.byType(NutrIACard), findsOneWidget);
  });
}
