// This file shows you how to add global notifications from your admin panel or script

import '../services/firebase_service.dart';

class NotificationHelper {
  
  // Create a global notification that ALL users will see
  static Future<void> createGlobalNotification({
    required String fromName,
    required String title,
    required String subtitle,
  }) async {
    await FirebaseService.createNotification(
      fromName: fromName,
      title: title,
      subtitle: subtitle,
      isGlobal: true, // This makes it visible to ALL users
      // No userId needed for global notifications
    );
  }
  
  // Create a user-specific notification
  static Future<void> createUserNotification({
    required String fromName,
    required String title,
    required String subtitle,
    required String userId,
  }) async {
    await FirebaseService.createNotification(
      fromName: fromName,
      title: title,
      subtitle: subtitle,
      userId: userId, // Specific user only
    );
  }
}

// Example usage:
void exampleUsage() async {
  // This notification will be seen by ALL users
  await NotificationHelper.createGlobalNotification(
    fromName: "Rapex Team",
    title: "System Update Available",
    subtitle: "New features and improvements are now available!",
  );
  
  // This notification will be seen by one specific user only
  await NotificationHelper.createUserNotification(
    fromName: "System",
    title: "Welcome Bonus!",
    subtitle: "You've earned 10 RPX points for completing your profile",
    userId: "user123456789",
  );
}