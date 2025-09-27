class Wallet {
  final String userId;
  final double rpxBalance;
  final DateTime lastUpdated;

  Wallet({
    required this.userId,
    required this.rpxBalance,
    required this.lastUpdated,
  });

  // Convert Wallet to Map for Firebase
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'rpxBalance': rpxBalance,
      'lastUpdated': lastUpdated.toIso8601String(),
    };
  }

  // Create Wallet from Firebase Map
  factory Wallet.fromMap(Map<String, dynamic> map) {
    return Wallet(
      userId: map['userId'] ?? '',
      rpxBalance: (map['rpxBalance'] ?? 0.0).toDouble(),
      lastUpdated: DateTime.parse(map['lastUpdated'] ?? DateTime.now().toIso8601String()),
    );
  }

  // Create a copy with updated balance
  Wallet copyWith({double? rpxBalance}) {
    return Wallet(
      userId: userId,
      rpxBalance: rpxBalance ?? this.rpxBalance,
      lastUpdated: DateTime.now(),
    );
  }
}
