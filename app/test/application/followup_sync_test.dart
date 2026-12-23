import 'package:flutter_test/flutter_test.dart';
import 'package:meri_nashra/ai/reply_provider.dart';
import 'package:meri_nashra/application/chat_controller.dart';
import 'package:meri_nashra/application/followup_scheduler.dart';
import 'package:meri_nashra/application/profile_controller.dart';
import 'package:meri_nashra/application/profile_store.dart';
import 'package:meri_nashra/application/user_profile.dart';
import 'package:meri_nashra/domain/entities/message.dart';

import '../support/in_memory_repositories.dart';

class _Echo implements ReplyProvider {
  @override
  Future<ReplyResult> reply(List<Message> history) async => ReplyResult(
        text: 'echo:${history.last.content}',
        modelIdentifier: 'test',
      );
}

class _FakeFollowUps implements FollowUpScheduler {
  _FakeFollowUps({this.grant = true});

  bool grant;
  int scheduleCalls = 0;
  int cancelCalls = 0;
  List<DateTime>? lastTimes;

  @override
  Future<bool> schedule(List<DateTime> times) async {
    scheduleCalls++;
    lastTimes = times;
    return grant;
  }

  @override
  Future<void> cancel() async => cancelCalls++;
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
  for (var i = 0; i < 4; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  final now = DateTime(2026, 1, 5, 10, 0);

  ChatController newChat(DateTime Function() clock) => ChatController(
        messages: InMemoryMessageRepository(),
        conversations: InMemoryConversationRepository(),
        provider: _Echo(),
        clock: clock,
      );

  test('every message restarts the countdown', () async {
    final chat = newChat(() => now);
    await chat.load();
    final profile = ProfileController(
      _MemoryStore(const UserProfile(followUpsEnabled: true)),
    );
    await profile.load();
    final scheduler = _FakeFollowUps();
    FollowUpSync(
      chat: chat,
      profile: profile,
      scheduler: scheduler,
      clock: () => now,
    ).start();

    await chat.send('hi');
    await settle();

    expect(scheduler.lastTimes, [
      DateTime(2026, 1, 5, 13, 0),
      DateTime(2026, 1, 5, 16, 0),
    ]);
  });

  test('switched off: nothing is scheduled', () async {
    final chat = newChat(() => now);
    await chat.load();
    final profile = ProfileController(_MemoryStore());
    final scheduler = _FakeFollowUps();
    FollowUpSync(
      chat: chat,
      profile: profile,
      scheduler: scheduler,
      clock: () => now,
    ).start();

    await chat.send('hi');
    await settle();

    expect(scheduler.scheduleCalls, 0);
    expect(scheduler.cancelCalls, greaterThan(0));
  });

  test('turning the switch on schedules, turning it off cancels', () async {
    final chat = newChat(() => now);
    await chat.load();
    final profile = ProfileController(_MemoryStore());
    final scheduler = _FakeFollowUps();
    FollowUpSync(
      chat: chat,
      profile: profile,
      scheduler: scheduler,
      clock: () => now,
    ).start();
    await chat.send('hi');

    await profile.update(const UserProfile(followUpsEnabled: true));
    await settle();
    expect(scheduler.scheduleCalls, 1);

    final cancelsBefore = scheduler.cancelCalls;
    await profile.update(const UserProfile());
    await settle();
    expect(scheduler.cancelCalls, greaterThan(cancelsBefore));
  });

  test('a refused permission turns the setting back off', () async {
    final chat = newChat(() => now);
    await chat.load();
    final profile = ProfileController(
      _MemoryStore(const UserProfile(followUpsEnabled: true)),
    );
    await profile.load();
    final scheduler = _FakeFollowUps(grant: false);
    FollowUpSync(
      chat: chat,
      profile: profile,
      scheduler: scheduler,
      clock: () => now,
    ).start();

    await chat.send('hi');
    await settle();

    expect(profile.profile.followUpsEnabled, isFalse);
  });

  test('an old conversation does not trigger a pile of nudges', () async {
    final twoDaysAgo = now.subtract(const Duration(days: 2));
    final chat = newChat(() => twoDaysAgo);
    await chat.load();
    await chat.send('hi');

    final profile = ProfileController(
      _MemoryStore(const UserProfile(followUpsEnabled: true)),
    );
    await profile.load();
    final scheduler = _FakeFollowUps();
    FollowUpSync(
      chat: chat,
      profile: profile,
      scheduler: scheduler,
      clock: () => now,
    ).start();
    await settle();

    expect(scheduler.scheduleCalls, 0);
    expect(scheduler.cancelCalls, greaterThan(0));
  });
}
