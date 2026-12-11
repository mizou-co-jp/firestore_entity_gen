// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'users.dart';

/// Values of the `plan` field.
enum UserPlan { free, pro }

/// Serialization of [User] to Firestore.
extension UserFirestoreExtension on User {
  /// Converts this object to a Firestore-compatible map.
  Map<String, dynamic> toFirestore() => <String, dynamic>{
    'id': id,
    'age': age,
    'createdAt': createdAt.toIso8601String(),
    'displayName': displayName,
    'last-login': lastLogin?.toIso8601String(),
    'plan': plan.name,
    'profile': profile,
    'score': score,
    'tags': tags,
  };
}

User _$UserFromFirestore(Map<String, dynamic> map, String? id) => User(
  id: id ?? map['id'] as String,
  age: map['age'] as int,
  createdAt: firestoreDateTime(map['createdAt']),
  displayName: map['displayName'] as String,
  lastLogin: map['last-login'] == null
      ? null
      : firestoreDateTime(map['last-login']),
  plan: UserPlan.values.byName(map['plan'] as String),
  profile: Map<String, dynamic>.from(map['profile'] as Map),
  score: (map['score'] as num).toDouble(),
  tags: List<String>.from(map['tags'] as List),
);
