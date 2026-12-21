import 'package:meta/meta.dart';

/// A group of people sharing the same cars.
@immutable
final class Household {
  const new({required this.id, required this.name, required this.joinCode});

  static const maxNameLength = 40;

  final String id;
  final String name;

  /// Current invitation code (normalized, without separator).
  final String joinCode;

  Household copyWith({String? name, String? joinCode}) => Household(
    id: id,
    name: name ?? this.name,
    joinCode: joinCode ?? this.joinCode,
  );

  @override
  bool operator ==(Object other) =>
      other is Household &&
      other.id == id &&
      other.name == name &&
      other.joinCode == joinCode;

  @override
  int get hashCode => Object.hash(id, name, joinCode);

  @override
  String toString() => 'Household($id, $name)';
}

/// A person (device) that belongs to a household.
@immutable
final class Member {
  const new({
    required this.uid,
    required this.displayName,
    required this.joinedAt,
  });

  static const maxNameLength = 30;

  final String uid;
  final String displayName;
  final DateTime joinedAt;

  /// Trims and collapses whitespace; returns `null` when the name is invalid.
  static String? cleanName(String raw) {
    final name = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (name.isEmpty || name.length > maxNameLength) return null;
    return name;
  }

  @override
  bool operator ==(Object other) =>
      other is Member &&
      other.uid == uid &&
      other.displayName == displayName &&
      other.joinedAt == joinedAt;

  @override
  int get hashCode => Object.hash(uid, displayName, joinedAt);

  @override
  String toString() => 'Member($uid, $displayName)';
}
