import '../domain/entities/chat_enums.dart';
import '../domain/entities/message.dart';

/// The text an AI backend produced, plus where it came from.
class ReplyResult {
  const ReplyResult({
    required this.text,
    required this.modelIdentifier,
    this.source = ModelSource.local,
  });

  final String text;
  final String modelIdentifier;
  final ModelSource source;
}

/// Thrown when no backend can produce a reply right now.
///
/// The chat shows this as a status notice, never as an assistant message.
class ReplyUnavailableException implements Exception {
  const ReplyUnavailableException(this.reason);

  final String reason;

  @override
  String toString() => 'ReplyUnavailableException: $reason';
}

/// Contract every reply source implements (fine-tuned on-device model, etc.).
///
/// All assistant text must come from an implementation of this interface;
/// nothing in the UI or controller may invent replies.
abstract interface class ReplyProvider {
  /// [history] is the full conversation, oldest first, ending with the
  /// user's newest message.
  Future<ReplyResult> reply(List<Message> history);
}
