import 'package:material_ui/material_ui.dart';

import '../../application/feedback_controller.dart';
import '../../application/feedback_store.dart';
import '../theme/nashra_tokens.dart';

/// Small thumbs up / down under a Nashra reply.
class RatingRow extends StatelessWidget {
  const RatingRow({
    super.key,
    required this.controller,
    required this.messageId,
  });

  final FeedbackController controller;
  final String messageId;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final rating = controller.ratingFor(messageId);
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _button(
              key: Key('rate_up_$messageId'),
              icon: rating == ReplyRating.up
                  ? Icons.thumb_up_alt_rounded
                  : Icons.thumb_up_alt_outlined,
              active: rating == ReplyRating.up,
              onTap: () => controller.rate(messageId, ReplyRating.up),
            ),
            _button(
              key: Key('rate_down_$messageId'),
              icon: rating == ReplyRating.down
                  ? Icons.thumb_down_alt_rounded
                  : Icons.thumb_down_alt_outlined,
              active: rating == ReplyRating.down,
              onTap: () => controller.rate(messageId, ReplyRating.down),
            ),
          ],
        );
      },
    );
  }

  Widget _button({
    required Key key,
    required IconData icon,
    required bool active,
    required VoidCallback onTap,
  }) {
    return IconButton(
      key: key,
      onPressed: onTap,
      iconSize: 18,
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.all(6),
      constraints: const BoxConstraints(),
      icon: Icon(
        icon,
        color: active ? NashraColors.olive : NashraColors.hint,
      ),
    );
  }
}
