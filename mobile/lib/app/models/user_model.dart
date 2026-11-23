import 'package:cloud_firestore/cloud_firestore.dart';

/// Model Profil Pengguna di Firestore (users/{uid}).
class UserModel {
  final String uid;
  final String name;
  final String email;
  final String undertone;
  final DateTime createdAt;
  final DateTime? updatedAt;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.undertone,
    required this.createdAt,
    this.updatedAt,
  });

  factory UserModel.fromMap(Map<String, dynamic> map, String uid) {
    DateTime parseDate(dynamic v) {
      if (v is Timestamp) return v.toDate();
      if (v is String) return DateTime.tryParse(v) ?? DateTime.now();
      return DateTime.now();
    }

    return UserModel(
      uid: uid,
      name: map['name']?.toString() ?? 'Pengguna',
      email: map['email']?.toString() ?? '',
      undertone: map['undertone']?.toString() ?? 'warm',
      createdAt: parseDate(map['createdAt']),
      updatedAt: map['updatedAt'] != null ? parseDate(map['updatedAt']) : null,
    );
  }

  Map<String, dynamic> toMap({bool isUpdate = false}) {
    return {
      'name': name,
      'email': email,
      'undertone': undertone,
      if (!isUpdate) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  UserModel copyWith({
    String? name,
    String? email,
    String? undertone,
    DateTime? updatedAt,
  }) {
    return UserModel(
      uid: uid,
      name: name ?? this.name,
      email: email ?? this.email,
      undertone: undertone ?? this.undertone,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
