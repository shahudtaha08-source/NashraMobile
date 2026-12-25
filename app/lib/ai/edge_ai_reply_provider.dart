import 'dart:async';

import 'package:flutter_edge_ai/flutter_edge_ai.dart' as edge;

import '../application/user_profile.dart';
import '../domain/entities/chat_enums.dart';
import '../domain/entities/message.dart';
import 'history_prep.dart';
import 'nashra_prompt.dart';
import 'reply_cleanup.dart';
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
    this.samplingProvider,
    this.genderProvider,
    this.maxContextMessages = 12,
    this.maxOutputTokens = 160,
    this.useSampling = false,
    this.temperature = 0.8,
    this.topK = 40,
    this.topP = 0.95,
    this.responseTimeout = const Duration(seconds: 120),
  });

  /// Context window. The persona prompt alone takes about a thousand tokens,
  /// so 2048 left almost no room for the conversation.
  static const int defaultMaxTokens = 4096;
  static const String modelIdentifier = 'gemma-4-e2b-it';

  /// Fixed facts about the user, injected into the system prompt.
  final List<String> facts;

  /// If set, called on every reply so edits to the profile apply at once.
  final List<String> Function()? factsProvider;
  final int maxContextMessages;
  final int maxOutputTokens;

  /// Sampling overrides. Off by default: the first on-device build answered
  /// with the engine's own defaults. Turn on only after checking on the phone.
  final bool useSampling;

  /// If set, decides per reply whether sampling is on (profile switch).
  final bool Function()? samplingProvider;

  /// The user's gender, used to fix verbs that address them.
  final UserGender Function()? genderProvider;
  final double temperature;
  final int topK;
  final double topP;

  /// Longest silence tolerated while the model streams its answer.
  final Duration responseTimeout;

  @override
  Future<ReplyResult> reply(List<Message> history) async {
    final turn = prepareTurn(history, maxContextMessages: maxContextMessages);
    if (turn.newest.isEmpty) {
      throw const ReplyUnavailableException('Jawab dene ke liye koi naya message nahi mila.');
    }

    try {
      final model =
          await edge.FlutterEdgeAi.getActiveModel(maxTokens: defaultMaxTokens);
      final systemPrompt =
          NashraPrompt.build(
        facts: factsProvider?.call() ?? facts,
        now: DateTime.now(),
      );
      final sampling = samplingProvider?.call() ?? useSampling;
      final chat = sampling
          ? await model.openChat(
              systemInstruction: systemPrompt,
              maxOutputTokens: maxOutputTokens,
              temperature: temperature,
              topK: topK,
              topP: topP,
            )
          : await model.openChat(
              systemInstruction: systemPrompt,
              maxOutputTokens: maxOutputTokens,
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
        try {
          await for (final response
              in chat.generateChatResponseAsync().timeout(responseTimeout)) {
            if (response is edge.TextResponse) buffer.write(response.token);
          }
        } on TimeoutException {
          if (buffer.isEmpty) {
            throw ReplyUnavailableException(
              'Model ne ${responseTimeout.inSeconds} second tak kuch nahi '
              'bheja. App band karke dobara kholo.',
            );
          }
          // Text arrived but the stream never closed: use what we have.
        }

        final text = buffer.toString().trim();
        if (text.isEmpty) {
          throw const ReplyUnavailableException('Model ne khali jawab diya, dobara try karo.');
        }
        final cleaned = cleanReply(
          userMessage: turn.newest,
          reply: text,
          gender: genderProvider?.call() ?? UserGender.unspecified,
          previousReplies: [
            for (final t in turn.context)
              if (!t.isUser) t.text,
          ],
        );
        return ReplyResult(
          text: cleaned.isEmpty ? text : cleaned,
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
