import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/nashra_tokens.dart';

/// Shown while Nashra is answering, with a seconds counter so a stuck reply is
/// easy to tell from a slow one.
class TypingIndicator extends StatefulWidget {
  const TypingIndicator({super.key});

  @override
  State<TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<TypingIndicator> {
  Timer? _timer;
  int _seconds = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _seconds++);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = _seconds < 2
        ? 'Nashra likh rahi hai...'
        : 'Nashra likh rahi hai... ${_seconds}s';
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(top: 8, bottom: 4),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: NashraColors.softBlue,
          borderRadius: BorderRadius.circular(NashraSizes.bubbleRadius),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: NashraTypography.hint),
            if (_seconds > 20)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'Pehla jawab model load hone ki wajah se der se aata hai.',
                  style: NashraTypography.hint,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
