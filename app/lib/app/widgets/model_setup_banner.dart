import 'package:material_ui/material_ui.dart';

import '../../application/model_setup_controller.dart';
import '../theme/nashra_tokens.dart';

/// Shown above the chat until the on-device model is installed.
class ModelSetupBanner extends StatelessWidget {
  const ModelSetupBanner({super.key, required this.controller});

  final ModelSetupController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        switch (controller.state) {
          case ModelSetupState.ready:
          case ModelSetupState.checking:
            return const SizedBox.shrink();
          case ModelSetupState.missing:
            return _box(
              message: 'Nashra ka AI model (takreeban 2.5 GB) abhi download '
                  'nahi hua. Wi-Fi pe ek baar download karo, uske baad app '
                  'offline chalegi.',
              action: FilledButton(
                onPressed: controller.download,
                child: const Text('Download'),
              ),
            );
          case ModelSetupState.downloading:
            return _box(
              message: 'Model download ho raha hai: ${controller.progress}%',
              action: LinearProgressIndicator(
                value: controller.progress / 100,
              ),
            );
          case ModelSetupState.failed:
            return _box(
              message: 'Model ka masla aaya: ${controller.error ?? ''}',
              action: FilledButton(
                onPressed: controller.download,
                child: const Text('Dobara try karo'),
              ),
            );
        }
      },
    );
  }

  Widget _box({required String message, required Widget action}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: NashraColors.softBlue,
        borderRadius: BorderRadius.circular(NashraSizes.bubbleRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message, style: NashraTypography.assistantMessage),
          const SizedBox(height: 10),
          action,
        ],
      ),
    );
  }
}
