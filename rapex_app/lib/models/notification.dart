class NotificationModel {
  final String id;
  final String fromName;
  final String title;
  final String subtitle;
  final DateTime timestamp;
  final bool isRead;
  final String? userId; // Optional for global notifications
  final bool isGlobal; // New field for global notifications

  NotificationModel({
    required this.id,
    required this.fromName,
    required this.title,
    required this.subtitle,
    required this.timestamp,
    required this.isRead,
    this.userId, // Made optional
    this.isGlobal = false, // Default to false
  });

  // Convert to Map for Firestore
  Map<String, dynamic> toMap() {
    final map = {
      'id': id,
      'fromName': fromName,
      'title': title,
      'subtitle': subtitle,
      'timestamp': timestamp,
      'isRead': isRead,
      'isGlobal': isGlobal,
    };
    
    // Only add userId if it's not null
    if (userId != null) {
      map['userId'] = userId!;
    }
    
    return map;
  }

  // Create from Firestore Map
  factory NotificationModel.fromMap(Map<String, dynamic> map) {
    return NotificationModel(
      id: map['id'] ?? '',
      fromName: map['fromName'] ?? '',
      title: map['title'] ?? '',
      subtitle: map['subtitle'] ?? '',
      timestamp: map['timestamp']?.toDate() ?? DateTime.now(),
      isRead: map['isRead'] ?? false,
      userId: map['userId'], // Can be null for global notifications
      isGlobal: map['isGlobal'] ?? false,
    );
  }

  // Create copy with modified fields
  NotificationModel copyWith({
    String? id,
    String? fromName,
    String? title,
    String? subtitle,
    DateTime? timestamp,
    bool? isRead,
    String? userId,
    bool? isGlobal,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      fromName: fromName ?? this.fromName,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
      userId: userId ?? this.userId,
      isGlobal: isGlobal ?? this.isGlobal,
    );
  }

  // Check if this is a global notification
  bool get isGlobalNotification => isGlobal || userId == null;
}
