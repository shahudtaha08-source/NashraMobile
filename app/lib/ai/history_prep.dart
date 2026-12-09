import '../domain/entities/chat_enums.dart';
import '../domain/entities/message.dart';

/// One chat turn in a plugin-independent shape.
class TurnMessage {
  const TurnMessage({required this.isUser, required this.text});

  final bool isUser;
  final String text;

  @override
  bool operator ==(Object other) =>
      other is TurnMessage && other.isUser == isUser && other.text == text;

  @override
  int get hashCode => Object.hash(isUser, text);
}

/// The conversation split into what the model replays and what it must answer.
class PreparedTurn {
  const PreparedTurn({required this.context, required this.newest});

  /// Earlier turns, alternating user/assistant, starting with a user message.
  final List<TurnMessage> context;

  /// The user message(s) to answer now (several unanswered ones are joined).
  final String newest;
}

final RegExp _userGreeted = RegExp(r'sa+l+a+m|slm', caseSensitive: false);
final RegExp _leadingSalam = RegExp(
  r'^\s*(?:wa\s*)?(?:a?laikum|a?laykum|a?laikom|a?leikum)?\s*[au]?s+a+l+a+m[\s.,!]*',
  caseSensitive: false,
);

/// Small models copy their own earlier openings. If Nashra answered a salam in
/// an earlier turn, drop that opening from replayed answers to messages that
/// were not greetings, so it does not become a habit.
List<TurnMessage> _withoutRepeatedSalam(List<TurnMessage> turns) {
  final result = <TurnMessage>[];
  for (var i = 0; i < turns.length; i++) {
    final turn = turns[i];
    final userGreeted = i > 0 && turns[i - 1].isUser
        ? _userGreeted.hasMatch(turns[i - 1].text)
        : false;
    if (!turn.isUser && !userGreeted) {
      final stripped = turn.text.replaceFirst(_leadingSalam, '').trim();
      if (stripped.isNotEmpty) {
        result.add(TurnMessage(isUser: false, text: stripped));
        continue;
      }
    }
    result.add(turn);
  }
  return result;
}

/// Turns saved history into a [PreparedTurn].
///
/// * unanswered user messages at the end (for example sent while no model was
///   installed) are joined into one;
/// * consecutive same-role messages in the context are merged;
/// * the context is cut to the last [maxContextMessages] and starts with a
///   user message.
PreparedTurn prepareTurn(
  List<Message> history, {
  int maxContextMessages = 8,
}) {
  final lastAssistant =
      history.lastIndexWhere((m) => m.role == MessageRole.assistant);

  final trailing = history
      .sublist(lastAssistant + 1)
      .where((m) => m.role == MessageRole.user)
      .map((m) => m.content.trim())
      .where((t) => t.isNotEmpty)
      .toList();
  final newest = trailing.join('\n');

  final merged = <TurnMessage>[];
  for (final m in history.sublist(0, lastAssistant + 1)) {
    if (m.role != MessageRole.user && m.role != MessageRole.assistant) continue;
    final text = m.content.trim();
    if (text.isEmpty) continue;
    final isUser = m.role == MessageRole.user;
    if (merged.isNotEmpty && merged.last.isUser == isUser) {
      merged[merged.length - 1] =
          TurnMessage(isUser: isUser, text: '${merged.last.text}\n$text');
    } else {
      merged.add(TurnMessage(isUser: isUser, text: text));
    }
  }

  var context = merged.length > maxContextMessages
      ? merged.sublist(merged.length - maxContextMessages)
      : merged;
  while (context.isNotEmpty && !context.first.isUser) {
    context = context.sublist(1);
  }
  return PreparedTurn(
    context: _withoutRepeatedSalam(context),
    newest: newest,
  );
}
