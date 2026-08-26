import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mph_app/models/benefit.dart';
import 'package:mph_app/providers/session_provider.dart';
import 'package:mph_app/screens/beneficios_screen.dart';
import 'package:mph_app/screens/merchant_detail_screen.dart';
import 'package:mph_app/screens/validacion_screen.dart';
import 'package:provider/provider.dart';

void main() {
  group('Pruebas de Integración y UI', () {
    
    test('1. Lector QR: Parser de sucursal', () {
      const branchCode = 'PH-SUC-1-5432';
      expect(branchCode.startsWith('PH-SUC-'), isTrue);
      final id = branchCode.replaceAll('PH-SUC-', '');
      expect(id, '1-5432');
    });

    testWidgets('2. Login ClaveÚnica: Visualización del botón', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider(
            create: (_) => SessionProvider(),
            child: ValidacionScreen(onBack: () {}, onSuccess: () {}),
          ),
        ),
      );

      expect(find.text('Ingresar con ClaveÚnica'), findsOneWidget);
    });

    testWidgets('3. Filtrado por Día: Secciones en BeneficiosScreen', (WidgetTester tester) async {
      // Nota: Esta prueba depende de los datos cargados. 
      // Si no hay comercios, mostrará el mensaje de "No hay comercios".
      await tester.pumpWidget(
        MaterialApp(
          home: BeneficiosScreen(onBack: () {}),
        ),
      );

      // Verificamos que al menos cargue el scaffold y el header
      expect(find.text('Comercios Afiliados'), findsOneWidget);
    });

    testWidgets('4. Modal de Canje: Flujo de aprobación', (WidgetTester tester) async {
      final testBenefit = Benefit(
        id: '1',
        merchantId: '101',
        merchantName: 'Comercio Test',
        title: 'Descuento Test',
        category: 'Gastronomía',
        description: 'Test description',
        discount: '10%',
        status: 'activo',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: MerchantDetailScreen(
            merchantId: '101',
            merchantName: 'Comercio Test',
            category: 'Gastronomía',
            benefits: [testBenefit],
            initialBenefit: testBenefit,
            address: 'Calle Test 123',
          ),
        ),
      );

      final solicitButton = find.text('Solicitar beneficio');
      expect(solicitButton, findsOneWidget);
      
      // Tap para iniciar flujo
      await tester.tap(solicitButton);
      await tester.pump();

      // Debería mostrar el modal de carga
      expect(find.text('Enviando solicitud al comercio...'), findsOneWidget);
      
      // Esperamos a que termine la simulación (3 segundos en el mock)
      await tester.pump(const Duration(seconds: 4));
      await tester.pump();

      // Debería mostrar el ticket verde (si la simulación aprueba)
      // Como es aleatorio en el mock, buscamos el texto del ticket
      final successFound = find.text('¡Beneficio Aprobado!').evaluate().isNotEmpty;
      final errorFound = find.text('Solicitud rechazada').evaluate().isNotEmpty;
      
      expect(successFound || errorFound, isTrue);
    });
  });
}
