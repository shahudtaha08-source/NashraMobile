import 'package:flutter_test/flutter_test.dart';
import 'package:meri_nashra/application/checkin_schedule.dart';
import 'package:meri_nashra/application/profile_controller.dart';
import 'package:meri_nashra/application/profile_store.dart';
import 'package:meri_nashra/application/reminder_scheduler.dart';
import 'package:meri_nashra/application/user_profile.dart';

class _FakeScheduler implements ReminderScheduler {
  _FakeScheduler({this.grant = true});

  bool grant;
  int enableCalls = 0;
  int disableCalls = 0;
  List<int>? lastMinutes;

  @override
  Future<bool> enable(List<int> minutes) async {
    enableCalls++;
    lastMinutes = minutes;
    return grant;
  }

  @override
  Future<void> disable() async => disableCalls++;
}

class _MemoryStore implements ProfileStore {
  _MemoryStore([this.saved = UserProfile.empty]);
  UserProfile saved;

  @override
  Future<UserProfile> load() async => saved;

  @override
  Future<void> save(UserProfile profile) async => saved = profile;
}

Future<void> settle() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

void main() {
  test('reminders off: nothing is scheduled', () async {
    final profile = ProfileController(_MemoryStore());
    final scheduler = _FakeScheduler();
    await ReminderSync(profile: profile, scheduler: scheduler).start();

    expect(scheduler.enableCalls, 0);
    expect(scheduler.disableCalls, 1);
  });

  test('turning reminders on schedules the default times once', () async {
    final profile = ProfileController(_MemoryStore());
    final scheduler = _FakeScheduler();
    await ReminderSync(profile: profile, scheduler: scheduler).start();

    await profile.update(const UserProfile(remindersEnabled: true));
    await settle();
    expect(scheduler.enableCalls, 1);
    expect(scheduler.lastMinutes, defaultCheckInMinutes);

    // An unrelated edit does not reschedule.
    await profile.update(
      const UserProfile(remindersEnabled: true, name: 'Someone'),
    );
    await settle();
    expect(scheduler.enableCalls, 1);
  });

  test('changing the times reschedules with the new times', () async {
    final profile = ProfileController(_MemoryStore());
    final scheduler = _FakeScheduler();
    await ReminderSync(profile: profile, scheduler: scheduler).start();

    await profile.update(const UserProfile(remindersEnabled: true));
    await settle();
    await profile.update(
      const UserProfile(remindersEnabled: true, reminderMinutes: [480, 1380]),
    );
    await settle();

    expect(scheduler.enableCalls, 2);
    expect(scheduler.lastMinutes, [480, 1380]);
  });

  test('turning reminders off cancels them', () async {
    final profile = ProfileController(
      _MemoryStore(const UserProfile(remindersEnabled: true)),
    );
    await profile.load();
    final scheduler = _FakeScheduler();
    await ReminderSync(profile: profile, scheduler: scheduler).start();
    expect(scheduler.enableCalls, 1); // saved setting is applied at start

    await profile.update(const UserProfile());
    await settle();
    expect(scheduler.disableCalls, 1);
  });

  test('a refused permission switches the setting back off', () async {
    final store = _MemoryStore();
    final profile = ProfileController(store);
    final scheduler = _FakeScheduler(grant: false);
    await ReminderSync(profile: profile, scheduler: scheduler).start();

    await profile.update(const UserProfile(remindersEnabled: true));
    await settle();

    expect(scheduler.enableCalls, 1);
    expect(profile.profile.remindersEnabled, isFalse);
    expect(store.saved.remindersEnabled, isFalse);
  });
}
