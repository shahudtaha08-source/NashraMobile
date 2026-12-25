import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_edge_ai/flutter_edge_ai.dart' show FlutterEdgeAi;
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart'
    show LiteRtLmEngine;
import 'package:material_ui/material_ui.dart';

import 'ai/edge_ai_model_installer.dart';
import 'ai/edge_ai_reply_provider.dart';
import 'ai/reply_provider.dart';
import 'app/format/message_stamp.dart';
import 'app/theme/nashra_tokens.dart';
import 'app/widgets/model_setup_banner.dart';
import 'app/widgets/profile_sheet.dart';
import 'app/widgets/rating_row.dart';
import 'app/widgets/typing_indicator.dart';
import 'application/chat_controller.dart';
import 'application/feedback_controller.dart';
import 'application/feedback_store.dart';
import 'application/followup_scheduler.dart';
import 'application/local_notification_followups.dart';
import 'application/local_notification_reminders.dart';
import 'application/model_setup_controller.dart';
import 'application/profile_controller.dart';
import 'application/profile_store.dart';
import 'application/reply_links.dart';
import 'application/reminder_scheduler.dart';
import 'domain/entities/chat_enums.dart';
import 'domain/entities/message.dart';
import 'persistence/app_database.dart';
import 'persistence/local_stores.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await FlutterEdgeAi.initialize(
    inferenceEngines: const [LiteRtLmEngine()],
    // Only needed if the model repo is gated; never hard-code a token.
    huggingFaceToken: const String.fromEnvironment('HUGGINGFACE_TOKEN').isEmpty
        ? null
        : const String.fromEnvironment('HUGGINGFACE_TOKEN'),
  );

  final database = AppDatabase(await AppDatabase.defaultPath());
  final stores = LocalStores(database);
  final profile = ProfileController(SharedPreferencesProfileStore());
  await profile.load();
  final feedback = FeedbackController(SharedPreferencesFeedbackStore());
  await feedback.load();
  await ReminderSync(
    profile: profile,
    scheduler: LocalNotificationReminders(),
  ).start();
  final ReplyProvider provider = EdgeAiReplyProvider(
    factsProvider: () => profile.facts,
    samplingProvider: () => profile.profile.useSampling,
    genderProvider: () => profile.profile.gender,
  );
  final setup = ModelSetupController(EdgeAiModelInstaller())..check();

  final links = ReplyLinks(SharedPreferencesReplyLinkStore());
  await links.load();
  final chat = ChatController(
    messages: stores.messages,
    conversations: stores.conversations,
    provider: provider,
    links: links,
  );
  FollowUpSync(
    chat: chat,
    profile: profile,
    scheduler: LocalNotificationFollowUps(),
  ).start();

  runApp(
    NashraApp(
      controller: chat,
      setup: setup,
      profile: profile,
      feedback: feedback,
      links: links,
    ),
  );
}

class NashraApp extends StatelessWidget {
  const NashraApp({
    super.key,
    required this.controller,
    this.setup,
    this.profile,
    this.feedback,
    this.links,
  });

  final ChatController controller;
  final ModelSetupController? setup;
  final ProfileController? profile;
  final FeedbackController? feedback;
  final ReplyLinks? links;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: NashraStrings.appTitle,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: NashraColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: NashraColors.olive,
          brightness: Brightness.light,
        ),
        fontFamily: NashraTypography.fontFamily,
      ),
      home: ChatScreen(
        controller: controller,
        setup: setup,
        profile: profile,
        feedback: feedback,
        links: links,
      ),
    );
  }
}

enum _MenuAction { profile, copyFeedback, clearChat }

class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.controller,
    this.setup,
    this.profile,
    this.feedback,
    this.links,
  });

  final ChatController controller;
  final ModelSetupController? setup;
  final ProfileController? profile;
  final FeedbackController? feedback;
  final ReplyLinks? links;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController =
      TextEditingController();

  final ScrollController _scrollController = ScrollController();

  ChatController get _chat => widget.controller;

  @override
  void initState() {
    super.initState();
    _chat.addListener(_scrollToEnd);
    _chat.load();
  }

  Future<void> _copyFeedback() async {
    final feedback = widget.feedback;
    if (feedback == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final text = feedback.exportJsonl(_chat.history);
    if (text.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Abhi koi rated jawab nahi hai. Jawab ke neeche thumbs up ya down dabao.',
          ),
        ),
      );
      return;
    }
    try {
      await Clipboard.setData(ClipboardData(text: text));
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '${text.split('\n').length} rated jawab copy ho gaye. '
            'Kahin paste karke mujhe bhej do.',
          ),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Copy nahi ho paya: $e')));
    }
  }

  Future<void> _confirmClearChat() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Chat saaf karein?'),
        content: const Text(
          'Ye saari baatein chat se hat jayengi. Isse wapas nahi la sakte.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Nahi'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Haan, saaf karo'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _chat.clear();
      if (mounted) setState(() => _replyingTo = null);
    }
  }

  Message? _replyingTo;

  Message? _messageById(String id) {
    for (final m in _chat.history) {
      if (m.id == id) return m;
    }
    return null;
  }

  static String _quoteLabel(Message m) =>
      '${m.role == MessageRole.user ? 'Tum' : 'Nashra'}: '
      '${m.content.replaceAll(RegExp(r'\s+'), ' ').trim()}';

  void _sendMessage() {
    final text = _messageController.text.trim();

    if (text.isEmpty) return;

    final replyTo = _replyingTo;
    _messageController.clear();
    setState(() => _replyingTo = null);
    _chat.send(text, replyTo: replyTo);
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _chat.removeListener(_scrollToEnd);
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: NashraColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: NashraSpacing.appBarTitleSpacing,
        title: Row(
          children: [
            Container(
              width: NashraSizes.appBarIcon,
              height: NashraSizes.appBarIcon,
              decoration: BoxDecoration(
                color: NashraColors.olive.withValues(alpha: 0.12),
                borderRadius:
                    BorderRadius.circular(NashraSizes.appBarIconRadius),
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: NashraColors.olive,
                size: NashraSizes.appBarIconGlyph,
              ),
            ),
            SizedBox(width: NashraSpacing.appBarIconGap),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  NashraStrings.appTitle,
                  style: NashraTypography.title,
                ),
                SizedBox(height: NashraSpacing.titleSubtitleGap),
                Text(
                  NashraStrings.subtitle,
                  style: NashraTypography.subtitle,
                ),
              ],
            ),
          ],
        ),
        actions: [
          PopupMenuButton<_MenuAction>(
            icon: const Icon(
              Icons.more_vert_rounded,
              color: NashraColors.text,
            ),
            onSelected: (action) {
              switch (action) {
                case _MenuAction.profile:
                  final profile = widget.profile;
                  if (profile != null) showProfileSheet(context, profile);
                case _MenuAction.copyFeedback:
                  _copyFeedback();
                case _MenuAction.clearChat:
                  _confirmClearChat();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: _MenuAction.profile,
                enabled: widget.profile != null,
                child: const Text('Apne baare mein'),
              ),
              PopupMenuItem(
                value: _MenuAction.copyFeedback,
                enabled: widget.feedback != null,
                child: const Text('Feedback copy karo'),
              ),
              const PopupMenuItem(
                value: _MenuAction.clearChat,
                child: Text('Chat saaf karo'),
              ),
            ],
          ),
          SizedBox(width: NashraSpacing.appBarActionsTrailing),
        ],
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(NashraSizes.appBarDividerHeight),
          child: Container(
            height: NashraSizes.appBarDividerHeight,
            color: NashraColors.divider,
          ),
        ),
      ),
      body: Column(
        children: [
          if (widget.setup != null) ModelSetupBanner(controller: widget.setup!),
          Expanded(
            child: ListenableBuilder(
              listenable: _chat,
              builder: (context, _) {
                final messages = _chat.history;

                return ListView.builder(
                  controller: _scrollController,
                  padding: NashraSpacing.listPadding,
                  itemCount: messages.length + (_chat.isReplying ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == messages.length) {
                      return const TypingIndicator();
                    }
                    return _buildMessageBubble(messages[index]);
                  },
                );
              },
            ),
          ),
          ListenableBuilder(
            listenable: _chat,
            builder: (context, _) {
              final error = _chat.errorText;
              if (error == null) return const SizedBox.shrink();

              return Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(NashraSizes.bubbleRadius),
                ),
                child: SelectableText(
                  error,
                  style: NashraTypography.assistantMessage,
                ),
              );
            },
          ),
          if (_replyingTo != null)
            Container(
              key: const Key('reply_preview'),
              margin: const EdgeInsets.fromLTRB(14, 0, 14, 0),
              padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
              decoration: BoxDecoration(
                color: NashraColors.softBlue,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Reply: ${_quoteLabel(_replyingTo!)}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: NashraTypography.hint,
                    ),
                  ),
                  IconButton(
                    key: const Key('reply_cancel'),
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () => setState(() => _replyingTo = null),
                  ),
                ],
              ),
            ),
          _buildMessageInput(),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(Message message) {
    final isUser = message.role == MessageRole.user;
    final quotedId = widget.links?.quotedIdFor(message.id);
    final quote = quotedId == null ? null : _messageById(quotedId);

    return Padding(
      padding: NashraSpacing.messagePadding,
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) ...[
            Container(
              width: NashraSizes.avatar,
              height: NashraSizes.avatar,
              decoration: BoxDecoration(
                color: NashraColors.olive.withValues(alpha: 0.13),
                borderRadius: BorderRadius.circular(NashraSizes.avatarRadius),
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                size: NashraSizes.avatarGlyph,
                color: NashraColors.olive,
              ),
            ),
            SizedBox(width: NashraSpacing.avatarGap),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            GestureDetector(
              key: Key('bubble_${message.id}'),
              behavior: HitTestBehavior.opaque,
              onLongPress: () => setState(() => _replyingTo = message),
              child: Container(
              constraints:
                  const BoxConstraints(maxWidth: NashraSizes.bubbleMaxWidth),
              padding: NashraSpacing.bubblePadding,
              decoration: BoxDecoration(
                color: isUser ? NashraColors.olive : NashraColors.softBlue,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(NashraSizes.bubbleRadius),
                  topRight: Radius.circular(NashraSizes.bubbleRadius),
                  bottomLeft:
                      Radius.circular(isUser ? NashraSizes.bubbleRadius : NashraSizes.bubbleTailRadius),
                  bottomRight:
                      Radius.circular(isUser ? NashraSizes.bubbleTailRadius : NashraSizes.bubbleRadius),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (quote != null) ...[
                    _QuoteBox(text: _quoteLabel(quote), onUser: isUser),
                    const SizedBox(height: 6),
                  ],
                  Text(
                    message.content,
                    style: isUser
                        ? NashraTypography.userMessage
                        : NashraTypography.assistantMessage,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    formatMessageStamp(
                      message.createdAtUtc.toLocal(),
                      now: DateTime.now(),
                    ),
                    key: Key('stamp_${message.id}'),
                    style: TextStyle(
                      fontSize: 11,
                      color: isUser
                          ? const Color(0xB3FFFFFF)
                          : NashraColors.hint,
                    ),
                  ),
                ],
              ),
            ),
            ),
                if (!isUser && widget.feedback != null)
                  RatingRow(
                    controller: widget.feedback!,
                    messageId: message.id,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageInput() {
    return Container(
      padding: NashraSpacing.inputBarPadding,
      decoration: BoxDecoration(
        color: NashraColors.background,
        border: Border(
          top: BorderSide(color: NashraColors.divider),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius:
                      BorderRadius.circular(NashraSizes.inputRadius),
                  border: Border.all(
                    color: NashraColors.inputBorder,
                  ),
                ),
                child: TextField(
                  controller: _messageController,
                  minLines: 1,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  onSubmitted: (_) => _sendMessage(),
                  decoration: InputDecoration(
                    hintText: NashraStrings.inputHint,
                    hintStyle: NashraTypography.hint,
                    contentPadding: NashraSpacing.inputContentPadding,
                    border: InputBorder.none,
                  ),
                ),
              ),
            ),
            SizedBox(width: NashraSpacing.inputGap),
            SizedBox(
              width: NashraSizes.sendButton,
              height: NashraSizes.sendButton,
              child: IconButton.filled(
                onPressed: _sendMessage,
                style: IconButton.styleFrom(
                  backgroundColor: NashraColors.olive,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(NashraSizes.sendButtonRadius),
                  ),
                ),
                icon: const Icon(Icons.arrow_upward_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The earlier message a bubble is replying to.
class _QuoteBox extends StatelessWidget {
  const _QuoteBox({required this.text, required this.onUser});

  final String text;
  final bool onUser;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: onUser ? const Color(0x26FFFFFF) : const Color(0x14000000),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          color: onUser ? const Color(0xE6FFFFFF) : NashraColors.hint,
        ),
      ),
    );
  }
}
