import 'package:flutter_edge_ai/flutter_edge_ai.dart' as edge;
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';

import 'edge_ai_reply_provider.dart';
import 'model_installer.dart';

/// Installs Gemma 4 E2B (`.litertlm`, about 2.5 GB) through flutter_edge_ai.
///
/// The download happens once; after that the app answers fully offline.
class EdgeAiModelInstaller implements ModelInstaller {
  @override
  Future<bool> isReady() async {
    try {
      await edge.FlutterEdgeAi.getActiveModel(
        maxTokens: EdgeAiReplyProvider.defaultMaxTokens,
      );
      return true;
    } on edge.NoActiveModelError {
      return false;
    }
  }

  @override
  Future<void> install(void Function(int percent) onProgress) async {
    await edge.FlutterEdgeAi.installModelFromCatalog(
      LiteRtLmModels.gemma4E2bIt.generic,
    ).withProgress((progress) => onProgress(progress.round())).install();
  }
}
