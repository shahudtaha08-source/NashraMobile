import 'package:flutter_edge_ai/flutter_edge_ai.dart' as edge;

import '../domain/entities/chat_enums.dart';
import '../domain/entities/message.dart';
import 'history_prep.dart';
import 'nashra_prompt.dart';
import 'reply_provider.dart';

/// Answers with Gemma 4 E2B running on the phone (LiteRT-LM via flutter_edge_ai).
///
/// Every reply opens a fresh chat, replays the recent history, sends the newest
/// message and closes the chat. All text comes from the model; nothing is
/// hardcoded here.
class EdgeAiReplyProvider implements ReplyProvider {
  EdgeAiReplyProvider({
    this.facts = const [],
    this.factsProvider,
    this.maxContextMessages = 12,
    this.maxOutputTokens = 160,
    this.temperature = 0.7,
    this.topK = 40,
    this.topP = 0.9,
  });

  static const int defaultMaxTokens = 2048;
  static const String modelIdentifier = 'gemma-4-e2b-it';

  /// Fixed facts about the user, injected into the system prompt.
  final List<String> facts;

  /// If set, called on every reply so edits to the profile apply at once.
  final List<String> Function()? factsProvider;
  final int maxContextMessages;
  final int maxOutputTokens;

  /// Sampling, same values that were tested in Colab.
  final double temperature;
  final int topK;
  final double topP;

  @override
  Future<ReplyResult> reply(List<Message> history) async {
    final turn = prepareTurn(history, maxContextMessages: maxContextMessages);
    if (turn.newest.isEmpty) {
      throw const ReplyUnavailableException('Jawab dene ke liye koi naya message nahi mila.');
    }

    try {
      final model =
          await edge.FlutterEdgeAi.getActiveModel(maxTokens: defaultMaxTokens);
      final chat = await model.openChat(
        systemInstruction:
            NashraPrompt.build(facts: factsProvider?.call() ?? facts),
        maxOutputTokens: maxOutputTokens,
        temperature: temperature,
        topK: topK,
        topP: topP,
      );
      try {
        if (turn.context.isNotEmpty) {
          await chat.clearHistory(
            replayHistory: [
              for (final m in turn.context)
                edge.Message.text(text: m.text, isUser: m.isUser),
            ],
          );
        }
        await chat.addQueryChunk(
          edge.Message.text(text: turn.newest, isUser: true),
        );

        final buffer = StringBuffer();
        await for (final response in chat.generateChatResponseAsync()) {
          if (response is edge.TextResponse) buffer.write(response.token);
        }

        final text = buffer.toString().trim();
        if (text.isEmpty) {
          throw const ReplyUnavailableException('Model ne khali jawab diya, dobara try karo.');
        }
        return ReplyResult(
          text: text,
          modelIdentifier: modelIdentifier,
          source: ModelSource.local,
        );
      } finally {
        await chat.close();
      }
    } on edge.NoActiveModelError {
      throw const ReplyUnavailableException(
        'AI model abhi download nahi hua. Upar wale banner se download karo.',
      );
    }
  }
}
