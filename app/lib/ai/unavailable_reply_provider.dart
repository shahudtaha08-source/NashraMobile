import '../domain/entities/message.dart';
import 'reply_provider.dart';

/// Used until a real on-device model is wired in. It never fabricates text.
class UnavailableReplyProvider implements ReplyProvider {
  const UnavailableReplyProvider();

  @override
  Future<ReplyResult> reply(List<Message> history) {
    throw const ReplyUnavailableException(
      'No on-device model is installed yet, so Nashra cannot reply.',
    );
  }
}
