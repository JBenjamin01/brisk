import 'package:brisk/src/features/household/domain/session.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// [SessionStore] backed by Android shared preferences.
final class SharedPreferencesSessionStore implements SessionStore {
  new([SharedPreferencesAsync? preferences])
    : _prefs = preferences ?? SharedPreferencesAsync();

  static const _householdKey = 'session.householdId';
  static const _nameKey = 'session.displayName';

  final SharedPreferencesAsync _prefs;

  @override
  Future<Session> load() async => Session(
    householdId: await _prefs.getString(_householdKey),
    displayName: await _prefs.getString(_nameKey),
  );

  @override
  Future<void> save(Session session) async {
    await _write(_householdKey, session.householdId);
    await _write(_nameKey, session.displayName);
  }

  @override
  Future<void> clear() => _prefs.clear(allowList: {_householdKey, _nameKey});

  Future<void> _write(String key, String? value) =>
      value == null ? _prefs.remove(key) : _prefs.setString(key, value);
}

/// [SessionStore] kept in memory. Used in tests.
final class InMemorySessionStore implements SessionStore {
  new([this._session = Session.empty]);

  Session _session;

  @override
  Future<Session> load() async => _session;

  @override
  Future<void> save(Session session) async => _session = session;

  @override
  Future<void> clear() async => _session = Session.empty;
}
