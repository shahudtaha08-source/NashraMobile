import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meri_nashra/app/widgets/typing_indicator.dart';

void main() {
  testWidgets('typing indicator counts seconds and explains slow first reply',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: TypingIndicator())),
    );
    expect(find.text('Nashra likh rahi hai...'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Nashra likh rahi hai... 3s'), findsOneWidget);

    await tester.pump(const Duration(seconds: 20));
    expect(find.textContaining('model load'), findsOneWidget);

    await tester.pumpWidget(const SizedBox()); // disposes the timer
  });
}
