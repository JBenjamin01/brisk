import 'package:meta/meta.dart';

/// What this device remembers between launches.
@immutable
final class Session {
  const new({this.householdId, this.displayName});

  static const empty = Session();

  final String? householdId;
  final String? displayName;

  bool get isInHousehold => householdId != null && displayName != null;

  @override
  bool operator ==(Object other) =>
      other is Session &&
      other.householdId == householdId &&
      other.displayName == displayName;

  @override
  int get hashCode => Object.hash(householdId, displayName);
}

/// Device-local persistence of the [Session].
abstract interface class SessionStore {
  Future<Session> load();

  Future<void> save(Session session);

  Future<void> clear();
}
