import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meri_nashra/ai/model_installer.dart';
import 'package:meri_nashra/app/widgets/model_setup_banner.dart';
import 'package:meri_nashra/application/model_setup_controller.dart';

class _Installer implements ModelInstaller {
  _Installer(this.ready);
  bool ready;

  @override
  Future<bool> isReady() async => ready;

  @override
  Future<void> install(void Function(int percent) onProgress) async {
    onProgress(100);
    ready = true;
  }
}

Widget _host(ModelSetupController c) =>
    MaterialApp(home: Scaffold(body: ModelSetupBanner(controller: c)));

void main() {
  testWidgets('banner offers a download when the model is missing',
      (tester) async {
    final c = ModelSetupController(_Installer(false));
    await c.check();
    await tester.pumpWidget(_host(c));

    expect(find.text('Download'), findsOneWidget);

    await tester.tap(find.text('Download'));
    await tester.pumpAndSettle();

    expect(c.state, ModelSetupState.ready);
    expect(find.text('Download'), findsNothing);
  });

  testWidgets('banner is hidden when the model is ready', (tester) async {
    final c = ModelSetupController(_Installer(true));
    await c.check();
    await tester.pumpWidget(_host(c));

    expect(find.byType(FilledButton), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });
}
