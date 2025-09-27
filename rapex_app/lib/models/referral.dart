class Referral {
  final String id;
  final String referrerId;
  final String referredUserId;
  final String referralCode;
  final DateTime createdAt;
  final double rewardAmount;
  final String status; // 'pending', 'credited', 'expired'

  Referral({
    required this.id,
    required this.referrerId,
    required this.referredUserId,
    required this.referralCode,
    required this.createdAt,
    required this.rewardAmount,
    required this.status,
  });

  // Check if referral is valid (not expired, pending status)
  bool get isValid {
    return status == 'pending' && 
           createdAt.add(Duration(days: 30)).isAfter(DateTime.now());
  }

  // Check if referral can be credited
  bool get canBeCredited {
    return status == 'pending' && isValid;
  }

  // Check if already credited
  bool get isRewarded {
    return status == 'credited';
  }

  // Convert Referral to Map for Firebase
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'referrerId': referrerId,
      'referredUserId': referredUserId,
      'referralCode': referralCode,
      'createdAt': createdAt.toIso8601String(),
      'rewardAmount': rewardAmount,
      'status': status,
    };
  }

  // Create Referral from Firebase Map
  factory Referral.fromMap(Map<String, dynamic> map) {
    return Referral(
      id: map['id'] ?? '',
      referrerId: map['referrerId'] ?? '',
      referredUserId: map['referredUserId'] ?? '',
      referralCode: map['referralCode'] ?? '',
      createdAt: DateTime.parse(map['createdAt'] ?? DateTime.now().toIso8601String()),
      rewardAmount: (map['rewardAmount'] ?? 5.0).toDouble(),
      status: map['status'] ?? 'pending',
    );
  }

  // Create copy with updated fields
  Referral copyWith({
    String? id,
    String? referrerId,
    String? referredUserId,
    String? referralCode,
    DateTime? createdAt,
    double? rewardAmount,
    String? status,
  }) {
    return Referral(
      id: id ?? this.id,
      referrerId: referrerId ?? this.referrerId,
      referredUserId: referredUserId ?? this.referredUserId,
      referralCode: referralCode ?? this.referralCode,
      createdAt: createdAt ?? this.createdAt,
      rewardAmount: rewardAmount ?? this.rewardAmount,
      status: status ?? this.status,
    );
  }

  @override
  String toString() {
    return 'Referral(id: $id, referrerId: $referrerId, referredUserId: $referredUserId, code: $referralCode, status: $status)';
  }
}