import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meri_nashra/ai/unavailable_reply_provider.dart';
import 'package:meri_nashra/application/chat_controller.dart';
import 'package:meri_nashra/main.dart';

import 'support/in_memory_repositories.dart';

void main() {
  testWidgets('chat shows the user message and no invented reply',
      (WidgetTester tester) async {
    final controller = ChatController(
      messages: InMemoryMessageRepository(),
      conversations: InMemoryConversationRepository(),
      provider: const UnavailableReplyProvider(),
    );

    await tester.pumpWidget(NashraApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Meri Nashra'), findsOneWidget);
    expect(find.text('Your personal companion'), findsOneWidget);
    // No hardcoded greeting: a new chat starts empty.
    expect(controller.history, isEmpty);

    await tester.enterText(find.byType(TextField), 'Hello Nashra');
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Hello Nashra'), findsOneWidget);
    expect(controller.history.length, 1);
    expect(find.textContaining('cannot reply'), findsOneWidget);
  });

  testWidgets('chat can be cleared from the menu after a confirmation',
      (WidgetTester tester) async {
    final controller = ChatController(
      messages: InMemoryMessageRepository(),
      conversations: InMemoryConversationRepository(),
      provider: const UnavailableReplyProvider(),
    );

    await tester.pumpWidget(NashraApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Hello Nashra');
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Hello Nashra'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chat saaf karo'));
    await tester.pumpAndSettle();
    expect(find.text('Chat saaf karein?'), findsOneWidget);

    await tester.tap(find.text('Nahi'));
    await tester.pumpAndSettle();
    expect(find.text('Hello Nashra'), findsOneWidget); // cancelled

    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chat saaf karo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Haan, saaf karo'));
    await tester.pumpAndSettle();

    expect(find.text('Hello Nashra'), findsNothing);
    expect(controller.history, isEmpty);
  });
}
