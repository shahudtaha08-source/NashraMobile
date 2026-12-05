import 'package:flutter/foundation.dart';

import 'profile_store.dart';
import 'user_profile.dart';

class ProfileController extends ChangeNotifier {
  ProfileController(this._store);

  final ProfileStore _store;
  UserProfile _profile = UserProfile.empty;

  UserProfile get profile => _profile;

  /// Facts for the system prompt, always the latest saved profile.
  List<String> get facts => _profile.toFacts();

  Future<void> load() async {
    _profile = await _store.load();
    notifyListeners();
  }

  Future<void> update(UserProfile profile) async {
    _profile = profile;
    notifyListeners();
    await _store.save(profile);
  }
}
