import 'package:flutter/foundation.dart';

import '../ai/model_installer.dart';

enum ModelSetupState { checking, missing, downloading, ready, failed }

/// Tracks whether the on-device model is installed, and drives its download.
class ModelSetupController extends ChangeNotifier {
  ModelSetupController(this._installer);

  final ModelInstaller _installer;

  ModelSetupState _state = ModelSetupState.checking;
  int _progress = 0;
  String? _error;

  ModelSetupState get state => _state;
  int get progress => _progress;
  String? get error => _error;

  void _set(ModelSetupState state, {String? error}) {
    _state = state;
    _error = error;
    notifyListeners();
  }

  Future<void> check() async {
    _set(ModelSetupState.checking);
    try {
      _set((await _installer.isReady())
          ? ModelSetupState.ready
          : ModelSetupState.missing);
    } catch (e) {
      _set(ModelSetupState.failed, error: '$e');
    }
  }

  Future<void> download() async {
    if (_state == ModelSetupState.downloading) return;
    _progress = 0;
    _set(ModelSetupState.downloading);
    try {
      await _installer.install((percent) {
        _progress = percent.clamp(0, 100);
        notifyListeners();
      });
      await check();
    } catch (e) {
      _set(ModelSetupState.failed, error: '$e');
    }
  }
}
