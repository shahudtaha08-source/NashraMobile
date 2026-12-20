import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meri_nashra/app/widgets/profile_sheet.dart';
import 'package:meri_nashra/application/profile_controller.dart';
import 'package:meri_nashra/application/profile_store.dart';
import 'package:meri_nashra/application/user_profile.dart';

class _MemoryStore implements ProfileStore {
  UserProfile saved = UserProfile.empty;

  @override
  Future<UserProfile> load() async => saved;

  @override
  Future<void> save(UserProfile profile) async => saved = profile;
}

void main() {
  testWidgets('profile sheet saves name, gender and notes', (tester) async {
    final store = _MemoryStore();
    final controller = ProfileController(store);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showProfileSheet(context, controller),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('profile_name')), 'Taha');
    await tester.enterText(find.byKey(const Key('profile_notes')), 'Student');
    await tester.tap(find.text('Male'));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('profile_sampling')));
    await tester.tap(find.byKey(const Key('profile_sampling')));
    await tester.pump();
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(controller.profile.name, 'Taha');
    expect(controller.profile.gender, UserGender.male);
    expect(controller.profile.notes, 'Student');
    expect(controller.profile.useSampling, isTrue);
    expect(store.saved.name, 'Taha');
    expect(find.text('Save'), findsNothing); // sheet closed
  });

  testWidgets('reminder times can be removed and are saved', (tester) async {
    final store = _MemoryStore();
    final controller = ProfileController(store);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showProfileSheet(context, controller),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    // Times are hidden until reminders are switched on.
    expect(find.byKey(const Key('reminder_time_540')), findsNothing);
    await tester.ensureVisible(find.byKey(const Key('profile_reminders')));
    await tester.tap(find.byKey(const Key('profile_reminders')));
    await tester.pumpAndSettle();
    expect(find.text('09:00'), findsOneWidget);
    expect(find.text('21:00'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('reminder_delete_720')));
    await tester.tap(find.byKey(const Key('reminder_delete_720')));
    await tester.pumpAndSettle();
    expect(find.text('12:00'), findsNothing);

    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(controller.profile.remindersEnabled, isTrue);
    expect(controller.profile.reminderMinutes, [540, 900, 1080, 1260]);
    expect(store.saved.reminderMinutes, [540, 900, 1080, 1260]);
  });
}
