import 'package:flutter_test/flutter_test.dart';
import 'package:meri_nashra/application/profile_controller.dart';
import 'package:meri_nashra/application/profile_store.dart';
import 'package:meri_nashra/application/user_profile.dart';

class _MemoryStore implements ProfileStore {
  _MemoryStore([this.saved = UserProfile.empty]);
  UserProfile saved;

  @override
  Future<UserProfile> load() async => saved;

  @override
  Future<void> save(UserProfile profile) async => saved = profile;
}

void main() {
  test('load reads the stored profile', () async {
    final c = ProfileController(
      _MemoryStore(const UserProfile(name: 'Taha', gender: UserGender.male)),
    );
    await c.load();
    expect(c.profile.name, 'Taha');
    expect(c.facts, contains('Name: Taha'));
  });

  test('update saves and facts reflect the latest profile', () async {
    final store = _MemoryStore();
    final c = ProfileController(store);
    var notified = 0;
    c.addListener(() => notified++);

    expect(c.facts, isEmpty);
    await c.update(const UserProfile(name: 'Sara'));

    expect(store.saved.name, 'Sara');
    expect(c.facts, ['Name: Sara']);
    expect(notified, greaterThan(0));
  });
}
