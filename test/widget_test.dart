import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rsu_project/main.dart';

void main() {
  testWidgets('RsuApp renders MaterialApp', (WidgetTester tester) async {
    await tester.pumpWidget(const RsuApp());
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
