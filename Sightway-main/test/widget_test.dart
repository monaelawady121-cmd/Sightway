import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:blind_stick_app/app.dart';

void main() {
  testWidgets('Blind Stick App loads successfully',
      (WidgetTester tester) async {
    await tester.pumpWidget(const BlindStickApp());

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}