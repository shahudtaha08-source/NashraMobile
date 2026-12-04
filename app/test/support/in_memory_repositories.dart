import 'package:meri_nashra/domain/entities/chat_enums.dart';
import 'package:meri_nashra/domain/entities/conversation.dart';
import 'package:meri_nashra/domain/entities/message.dart';
import 'package:meri_nashra/domain/entities/outbox_operation.dart';
import 'package:meri_nashra/domain/repositories/conversation_repository.dart';
import 'package:meri_nashra/domain/repositories/message_repository.dart';

class InMemoryMessageRepository implements MessageRepository {
  final Map<String, Message> _byId = {};

  @override
  Future<bool> insert(Message message) async {
    if (_byId.containsKey(message.id)) return false;
    _byId[message.id] = message;
    return true;
  }

  @override
  Future<bool> saveLocally(Message message, OutboxOperation operation) =>
      insert(message);

  @override
  Future<Message?> findById(String id) async => _byId[id];

  @override
  Future<List<Message>> listForConversation(
    String conversationId, {
    bool includeDeleted = false,
  }) async {
    return _byId.values
        .where((m) =>
            m.conversationId == conversationId &&
            (includeDeleted || !m.isDeleted))
        .toList();
  }

  @override
  Future<int> updateSyncStatus(
    String messageId,
    SyncStatus status, {
    DateTime? updatedAtUtc,
  }) async {
    final current = _byId[messageId];
    if (current == null) return 0;
    _byId[messageId] = current.copyWith(syncStatus: status);
    return 1;
  }

  @override
  Future<int> markDeleted(String messageId, {DateTime? deletedAtUtc}) async {
    final current = _byId[messageId];
    if (current == null) return 0;
    _byId[messageId] =
        current.copyWith(deletedAtUtc: deletedAtUtc ?? DateTime.now().toUtc());
    return 1;
  }
}

class InMemoryConversationRepository implements ConversationRepository {
  final Map<String, Conversation> _byId = {};

  @override
  Future<bool> insert(Conversation conversation) async {
    if (_byId.containsKey(conversation.id)) return false;
    _byId[conversation.id] = conversation;
    return true;
  }

  @override
  Future<bool> saveLocally(
    Conversation conversation,
    OutboxOperation operation,
  ) =>
      insert(conversation);

  @override
  Future<Conversation?> findById(String id) async => _byId[id];

  @override
  Future<List<Conversation>> listForUser(
    String userId, {
    bool includeDeleted = false,
  }) async {
    return _byId.values
        .where((c) => c.userId == userId && (includeDeleted || !c.isDeleted))
        .toList();
  }

  @override
  Future<int> rename(
    String conversationId,
    String title, {
    DateTime? updatedAtUtc,
  }) async {
    final current = _byId[conversationId];
    if (current == null) return 0;
    _byId[conversationId] = current.copyWith(title: title);
    return 1;
  }

  @override
  Future<int> markDeleted(
    String conversationId, {
    DateTime? deletedAtUtc,
  }) async {
    final current = _byId[conversationId];
    if (current == null) return 0;
    _byId[conversationId] = current.copyWith(
      isDeleted: true,
      deletedAtUtc: deletedAtUtc ?? DateTime.now().toUtc(),
    );
    return 1;
  }
}
