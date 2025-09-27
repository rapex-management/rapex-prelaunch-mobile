class OTP {
  final String id;
  final String userId;
  final String email;
  final String code;
  final DateTime createdAt;
  final DateTime expiresAt;
  final bool isVerified;
  final bool isUsed;

  OTP({
    required this.id,
    required this.userId,
    required this.email,
    required this.code,
    required this.createdAt,
    required this.expiresAt,
    this.isVerified = false,
    this.isUsed = false,
  });

  // Convert OTP to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'email': email,
      'code': code,
      'createdAt': createdAt.toIso8601String(),
      'expiresAt': expiresAt.toIso8601String(),
      'isVerified': isVerified,
      'isUsed': isUsed,
    };
  }

  // Create OTP from Firestore Map
  static OTP fromMap(Map<String, dynamic> map) {
    return OTP(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      email: map['email'] ?? '',
      code: map['code'] ?? '',
      createdAt: DateTime.parse(map['createdAt']),
      expiresAt: DateTime.parse(map['expiresAt']),
      isVerified: map['isVerified'] ?? false,
      isUsed: map['isUsed'] ?? false,
    );
  }

  // Copy with method for updates
  OTP copyWith({
    String? id,
    String? userId,
    String? email,
    String? code,
    DateTime? createdAt,
    DateTime? expiresAt,
    bool? isVerified,
    bool? isUsed,
  }) {
    return OTP(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      email: email ?? this.email,
      code: code ?? this.code,
      createdAt: createdAt ?? this.createdAt,
      expiresAt: expiresAt ?? this.expiresAt,
      isVerified: isVerified ?? this.isVerified,
      isUsed: isUsed ?? this.isUsed,
    );
  }

  // Check if OTP is expired
  bool get isExpired {
    return DateTime.now().isAfter(expiresAt);
  }

  // Check if OTP is valid (not expired, not used, not verified yet)
  bool get isValid {
    return !isExpired && !isUsed && !isVerified;
  }

  @override
  String toString() {
    return 'OTP(id: $id, userId: $userId, email: $email, code: $code, expiresAt: $expiresAt, isVerified: $isVerified, isUsed: $isUsed)';
  }
}