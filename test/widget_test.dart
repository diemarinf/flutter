import 'package:flutter_test/flutter_test.dart';

import 'package:mph_app/main.dart';

void main() {
  testWidgets('La app principal se monta', (WidgetTester tester) async {
    await tester.pumpWidget(const MphApp());

    expect(find.text('Mi Padre Hurtado'), findsWidgets);
  });
}
