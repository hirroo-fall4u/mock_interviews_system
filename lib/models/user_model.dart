import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_converters.dart';

/// Firestore model for the `users` collection.
///
/// Passwords are handled securely by Firebase Authentication and never stored here.
class UserModel {
  const UserModel({
    required this.userId,
    required this.fullName,
    required this.email,
    this.phone,
    required this.createdAt,
  });

  final String userId;
  final String fullName;
  final String email;
  final String? phone;
  final DateTime createdAt;

  factory UserModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return UserModel.fromMap(data, documentId: doc.id);
  }

  factory UserModel.fromMap(
    Map<String, dynamic> map, {
    String? documentId,
  }) {
    return UserModel(
      userId: (map['user_id'] as String?) ?? documentId ?? '',
      fullName: (map['full_name'] as String?) ?? '',
      email: (map['email'] as String?) ?? '',
      phone: map['phone'] as String?,
      createdAt: parseTimestamp(
        map['created_at'],
        fallback: DateTime.fromMillisecondsSinceEpoch(0),
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'full_name': fullName,
      'email': email,
      'phone': phone,
      'created_at': Timestamp.fromDate(createdAt),
    };
  }

  UserModel copyWith({
    String? userId,
    String? fullName,
    String? email,
    String? phone,
    DateTime? createdAt,
  }) {
    return UserModel(
      userId: userId ?? this.userId,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
