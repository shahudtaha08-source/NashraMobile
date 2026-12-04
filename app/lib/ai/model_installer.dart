/// What the app needs from the on-device model runtime, minus the plugin.
abstract interface class ModelInstaller {
  /// True when the model is installed and can answer.
  Future<bool> isReady();

  /// Downloads and installs the model. [onProgress] gets 0..100.
  Future<void> install(void Function(int percent) onProgress);
}
