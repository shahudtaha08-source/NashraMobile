import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:meri_nashra/ai/model_installer.dart';
import 'package:meri_nashra/application/model_setup_controller.dart';

class _FakeInstaller implements ModelInstaller {
  _FakeInstaller({this.ready = false, this.failInstall = false});

  bool ready;
  bool failInstall;
  Completer<void>? gate;

  @override
  Future<bool> isReady() async => ready;

  @override
  Future<void> install(void Function(int percent) onProgress) async {
    onProgress(10);
    if (gate != null) await gate!.future;
    if (failInstall) throw StateError('network down');
    onProgress(100);
    ready = true;
  }
}

void main() {
  test('missing model is detected', () async {
    final c = ModelSetupController(_FakeInstaller());
    await c.check();
    expect(c.state, ModelSetupState.missing);
  });

  test('installed model is ready', () async {
    final c = ModelSetupController(_FakeInstaller(ready: true));
    await c.check();
    expect(c.state, ModelSetupState.ready);
  });

  test('download reports progress and ends ready', () async {
    final fake = _FakeInstaller()..gate = Completer<void>();
    final c = ModelSetupController(fake);
    await c.check();

    final done = c.download();
    await Future<void>.delayed(Duration.zero);
    expect(c.state, ModelSetupState.downloading);
    expect(c.progress, 10);

    fake.gate!.complete();
    await done;
    expect(c.state, ModelSetupState.ready);
  });

  test('failed download is reported and can be retried', () async {
    final fake = _FakeInstaller(failInstall: true);
    final c = ModelSetupController(fake);
    await c.check();
    await c.download();
    expect(c.state, ModelSetupState.failed);
    expect(c.error, contains('network down'));

    fake.failInstall = false;
    await c.download();
    expect(c.state, ModelSetupState.ready);
  });
}
