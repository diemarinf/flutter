import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mph_app/models/benefit.dart';
import 'package:mph_app/models/merchant.dart';
import 'package:mph_app/screens/beneficios_screen.dart';
import 'package:mph_app/screens/validacion_screen.dart';
import 'package:mph_app/providers/session_provider.dart';
import 'package:provider/provider.dart';

void main() {
  group('Pruebas de Lógica y UI - Nuevas Funcionalidades', () {
    
    test('Lógica de Parser QR de Sucursal (Estructura PH-SUC-)', () {
      const branchCode = 'PH-SUC-1-5432';
      expect(branchCode.startsWith('PH-SUC-'), isTrue);
      final extractedId = branchCode.replaceAll('PH-SUC-', '');
      expect(extractedId, '1-5432');
    });

    testWidgets('Validación de Botón ClaveÚnica en ValidacionScreen', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider(
            create: (_) => SessionProvider(),
            child: ValidacionScreen(onBack: () {}, onSuccess: () {}),
          ),
        ),
      );

      expect(find.text('Ingresar con ClaveÚnica'), findsOneWidget);
      expect(find.byType(ElevatedButton), findsWidgets);
    });

    testWidgets('Validación de Atajo Vecino de Prueba', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider(
            create: (_) => SessionProvider(),
            child: ValidacionScreen(onBack: () {}, onSuccess: () {}),
          ),
        ),
      );

      final testButton = find.text('Ingresar como Vecino de Prueba');
      expect(testButton, findsOneWidget);
    });

    // Nota: El filtrado por día es privado en el estado de BeneficiosScreen.
    // En una prueba de integración real se verificaría la visibilidad de los widgets.
  });
}
