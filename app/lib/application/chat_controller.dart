import 'package:flutter/foundation.dart';

import '../ai/reply_provider.dart';
import '../domain/entities/chat_enums.dart';
import '../domain/entities/conversation.dart';
import '../domain/entities/message.dart';
import '../domain/repositories/conversation_repository.dart';
import '../domain/repositories/message_repository.dart';
import 'ids.dart';

/// Owns the active conversation: persists every message to SQLite and asks a
/// [ReplyProvider] for assistant replies. No reply text is ever hardcoded.
class ChatController extends ChangeNotifier {
  ChatController({
    required this.messages,
    required this.conversations,
    required this.provider,
    this.userId = 'local-user',
    this.deviceId = 'local-device',
    this.replyTimeout = const Duration(minutes: 4),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final MessageRepository messages;
  final ConversationRepository conversations;
  final ReplyProvider provider;
  final String userId;
  final String deviceId;

  /// Backstop: if the provider never answers, show an error instead of waiting.
  final Duration replyTimeout;
  final DateTime Function() _clock;

  final List<Message> _messages = [];
  Conversation? _conversation;
  bool _isReplying = false;
  String? _errorText;

  List<Message> get history => List.unmodifiable(_messages);
  bool get isReplying => _isReplying;
  String? get errorText => _errorText;
  bool get isReady => _conversation != null;

  DateTime _now() => _clock().toUtc();

  /// Opens the latest conversation (creating one on first launch) and loads
  /// its saved messages.
  Future<void> load() async {
    final existing = await conversations.listForUser(userId);
    if (existing.isEmpty) {
      final now = _now();
      final created = Conversation(
        id: Ids.newConversationId(),
        userId: userId,
        title: 'Chat',
        createdAtUtc: now,
        updatedAtUtc: now,
      );
      await conversations.insert(created);
      _conversation = created;
    } else {
      final sorted = [...existing]
        ..sort((a, b) => b.updatedAtUtc.compareTo(a.updatedAtUtc));
      _conversation = sorted.first;
    }

    final saved = await messages.listForConversation(_conversation!.id);
    _messages
      ..clear()
      ..addAll([...saved]..sort((a, b) => a.createdAtUtc.compareTo(b.createdAtUtc)));
    notifyListeners();
  }

  /// Removes every message of the open chat (they are marked deleted in the
  /// database and disappear from the screen).
  Future<void> clear() async {
    if (_conversation == null || _isReplying) return;
    final deletedAt = _now();
    for (final message in List<Message>.of(_messages)) {
      await messages.markDeleted(message.id, deletedAtUtc: deletedAt);
    }
    _messages.clear();
    _errorText = null;
    notifyListeners();
  }

  Future<void> send(String raw) async {
    final text = raw.trim();
    final conversation = _conversation;
    if (text.isEmpty || conversation == null || _isReplying) return;

    _errorText = null;
    final now = _now();
    final userMessage = Message(
      id: Ids.newMessageId(),
      userId: userId,
      conversationId: conversation.id,
      deviceId: deviceId,
      role: MessageRole.user,
      content: text,
      createdAtUtc: now,
      updatedAtUtc: now,
      modelSource: ModelSource.unknown,
      modelIdentifier: null,
      syncStatus: SyncStatus.localOnly,
    );
    await messages.insert(userMessage);
    _messages.add(userMessage);
    _isReplying = true;
    notifyListeners();

    try {
      final result = await provider
          .reply(List.unmodifiable(_messages))
          .timeout(
            replyTimeout,
            onTimeout: () => throw ReplyUnavailableException(
              'Jawab ${replyTimeout.inSeconds} second mein bhi nahi aaya. '
              'App band karke dobara kholo.',
            ),
          );
      final replyTime = _now();
      final assistantMessage = Message(
        id: Ids.newMessageId(),
        userId: userId,
        conversationId: conversation.id,
        deviceId: deviceId,
        role: MessageRole.assistant,
        content: result.text,
        createdAtUtc: replyTime,
        updatedAtUtc: replyTime,
        modelSource: result.source,
        modelIdentifier: result.modelIdentifier,
        syncStatus: SyncStatus.localOnly,
      );
      await messages.insert(assistantMessage);
      _messages.add(assistantMessage);
    } on ReplyUnavailableException catch (e) {
      _errorText = e.reason;
    } catch (e) {
      _errorText = 'Reply failed (${e.runtimeType}): $e';
    } finally {
      _isReplying = false;
      notifyListeners();
    }
  }
}
