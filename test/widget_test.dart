import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mph_app/main.dart';
import 'package:mph_app/providers/session_provider.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('La app principal se monta', (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => SessionProvider(),
        child: const MphApp(),
      ),
    );

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
