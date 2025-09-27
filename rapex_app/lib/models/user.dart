import 'dart:math';

class User {
  final String id;
  final String firstName;
  final String middleName;
  final String lastName;
  final String email;
  final String username;
  final String phoneNumber;
  final String address;
  final DateTime createdAt;
  final bool emailVerified;
  final String referralCode;
  final bool referralUsed;
  final String? referredBy; // ID of the user who referred this user

  User({
    required this.id,
    required this.firstName,
    required this.middleName,
    required this.lastName,
    required this.email,
    required this.username,
    required this.phoneNumber,
    required this.address,
    required this.createdAt,
    this.emailVerified = false,
    String? referralCode,
    this.referralUsed = false,
    this.referredBy,
  }) : referralCode = referralCode ?? _generateReferralCode();

  // Generate a unique referral code
  static String _generateReferralCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    Random random = Random();
    return String.fromCharCodes(Iterable.generate(
      8, (_) => chars.codeUnitAt(random.nextInt(chars.length))
    ));
  }

  // Convert User to Map for Firebase
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'firstName': firstName,
      'middleName': middleName,
      'lastName': lastName,
      'email': email,
      'username': username,
      'phoneNumber': phoneNumber,
      'address': address,
      'createdAt': createdAt.toIso8601String(),
      'emailVerified': emailVerified,
      'referralCode': referralCode,
      'referralUsed': referralUsed,
      'referredBy': referredBy,
    };
  }

  // Create User from Firebase Map
  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'] ?? '',
      firstName: map['firstName'] ?? '',
      middleName: map['middleName'] ?? '',
      lastName: map['lastName'] ?? '',
      email: map['email'] ?? '',
      username: map['username'] ?? '',
      phoneNumber: map['phoneNumber'] ?? '',
      address: map['address'] ?? '',
      createdAt: DateTime.parse(map['createdAt'] ?? DateTime.now().toIso8601String()),
      emailVerified: map['emailVerified'] ?? false,
      referralCode: map['referralCode'],
      referralUsed: map['referralUsed'] ?? false,
      referredBy: map['referredBy'],
    );
  }

  String get fullName => '$firstName $middleName $lastName'.trim();

  // Create copy with updated fields
  User copyWith({
    String? id,
    String? firstName,
    String? middleName,
    String? lastName,
    String? email,
    String? username,
    String? phoneNumber,
    String? address,
    DateTime? createdAt,
    bool? emailVerified,
    String? referralCode,
    bool? referralUsed,
    String? referredBy,
  }) {
    return User(
      id: id ?? this.id,
      firstName: firstName ?? this.firstName,
      middleName: middleName ?? this.middleName,
      lastName: lastName ?? this.lastName,
      email: email ?? this.email,
      username: username ?? this.username,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      address: address ?? this.address,
      createdAt: createdAt ?? this.createdAt,
      emailVerified: emailVerified ?? this.emailVerified,
      referralCode: referralCode ?? this.referralCode,
      referralUsed: referralUsed ?? this.referralUsed,
      referredBy: referredBy ?? this.referredBy,
    );
  }
}
