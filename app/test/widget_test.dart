import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meri_nashra/ai/unavailable_reply_provider.dart';
import 'package:meri_nashra/ai/reply_provider.dart';
import 'package:meri_nashra/application/feedback_controller.dart';
import 'package:meri_nashra/application/feedback_store.dart';
import 'package:meri_nashra/application/reply_links.dart';
import 'package:meri_nashra/domain/entities/chat_enums.dart';
import 'package:meri_nashra/domain/entities/message.dart';
import 'package:meri_nashra/application/chat_controller.dart';
import 'package:meri_nashra/main.dart';

import 'support/in_memory_repositories.dart';

class _MemoryFeedbackStore implements FeedbackStore {
  Map<String, ReplyRating> saved = {};

  @override
  Future<Map<String, ReplyRating>> load() async => Map.of(saved);

  @override
  Future<void> save(Map<String, ReplyRating> ratings) async =>
      saved = Map.of(ratings);
}

class _MemoryLinkStore implements ReplyLinkStore {
  Map<String, String> saved = {};

  @override
  Future<Map<String, String>> load() async => Map.of(saved);

  @override
  Future<void> save(Map<String, String> links) async => saved = Map.of(links);
}

class _CannedProvider implements ReplyProvider {
  @override
  Future<ReplyResult> reply(List<Message> history) async => const ReplyResult(
        text: 'Theek hoon, tum sunao.',
        modelIdentifier: 'test-model',
        source: ModelSource.local,
      );
}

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

  testWidgets('a Nashra reply can be rated with thumbs up and down',
      (WidgetTester tester) async {
    final controller = ChatController(
      messages: InMemoryMessageRepository(),
      conversations: InMemoryConversationRepository(),
      provider: _CannedProvider(),
    );
    final store = _MemoryFeedbackStore();
    final feedback = FeedbackController(store);

    await tester.pumpWidget(
      NashraApp(controller: controller, feedback: feedback),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Hello');
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Theek hoon, tum sunao.'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.thumb_up_alt_outlined));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.thumb_up_alt_rounded), findsOneWidget);
    expect(feedback.ratedCount, 1);
    expect(store.saved.values.single, ReplyRating.up);

    await tester.tap(find.byIcon(Icons.thumb_down_alt_outlined));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.thumb_down_alt_rounded), findsOneWidget);
    expect(find.byIcon(Icons.thumb_up_alt_rounded), findsNothing);
  });

  testWidgets('every message shows its date and time', (
    WidgetTester tester,
  ) async {
    final controller = ChatController(
      messages: InMemoryMessageRepository(),
      conversations: InMemoryConversationRepository(),
      provider: _CannedProvider(),
    );

    await tester.pumpWidget(NashraApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Hello');
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pumpAndSettle();

    // Her reply and his message: two stamps like "12 Dec, 10:42 PM".
    expect(
      find.textContaining(RegExp(r'\d{1,2} [A-Z][a-z]{2}.*, \d{1,2}:\d{2} (AM|PM)')),
      findsNWidgets(2),
    );
  });

  testWidgets('long-press a message to reply to it with a quote', (
    WidgetTester tester,
  ) async {
    final links = ReplyLinks(_MemoryLinkStore());
    final controller = ChatController(
      messages: InMemoryMessageRepository(),
      conversations: InMemoryConversationRepository(),
      provider: _CannedProvider(),
      links: links,
    );

    await tester.pumpWidget(NashraApp(controller: controller, links: links));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Hello');
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Theek hoon, tum sunao.'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reply_preview')), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'haan theek');
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('reply_preview')), findsNothing);
    expect(find.text('Nashra: Theek hoon, tum sunao.'), findsOneWidget);
  });

  testWidgets('the reply preview can be cancelled', (
    WidgetTester tester,
  ) async {
    final controller = ChatController(
      messages: InMemoryMessageRepository(),
      conversations: InMemoryConversationRepository(),
      provider: _CannedProvider(),
    );

    await tester.pumpWidget(NashraApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Hello');
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Hello'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reply_preview')), findsOneWidget);

    await tester.tap(find.byKey(const Key('reply_cancel')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reply_preview')), findsNothing);
  });
}
