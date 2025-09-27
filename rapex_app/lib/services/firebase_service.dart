import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import '../models/user.dart';
import '../models/wallet.dart';
import '../models/notification.dart';

class FirebaseService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // Collections
  static const String _usersCollection = 'users';
  static const String _walletsCollection = 'wallets';
  static const String _notificationsCollection = 'notifications';
  static const String _notificationReadsCollection = 'notification_reads';
  
  // Session management
  static String? _currentUserId;
  static bool _isLoggedIn = false;

  // Initialize Firebase
  static Future<void> initializeFirebase() async {
    try {
      await Firebase.initializeApp();
      print('Firebase initialized successfully');
    } catch (e) {
      print('Firebase initialization error: $e');
      throw e;
    }
  }

  // Generate unique ID
  static String generateId() {
    return DateTime.now().millisecondsSinceEpoch.toString() + 
           Random().nextInt(9999).toString().padLeft(4, '0');
  }

  // Register new user
  static Future<Map<String, dynamic>> registerUser({
    required String firstName,
    required String middleName,
    required String lastName,
    required String email,
    required String username,
    required String password,
    required String phoneNumber,
    required String address,
  }) async {
    try {
      print('Starting user registration for: $username');

      // Check if username already exists
      final usernameQuery = await _firestore
          .collection(_usersCollection)
          .where('username', isEqualTo: username)
          .limit(1)
          .get();

      if (usernameQuery.docs.isNotEmpty) {
        return {'success': false, 'message': 'Username already exists'};
      }

      // Check if email already exists
      final emailQuery = await _firestore
          .collection(_usersCollection)
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      if (emailQuery.docs.isNotEmpty) {
        return {'success': false, 'message': 'Email already exists'};
      }

      // Create new user
      final userId = generateId();
      final user = User(
        id: userId,
        firstName: firstName,
        middleName: middleName,
        lastName: lastName,
        email: email,
        username: username,
        phoneNumber: phoneNumber,
        address: address,
        createdAt: DateTime.now(),
      );

      // Create user document with password (in production, hash the password)
      final userMap = user.toMap();
      userMap['password'] = password; // TODO: Hash password in production
      userMap['referralUsed'] = false; // Initialize referral usage status
      
      // Save user to Firestore
      await _firestore
          .collection(_usersCollection)
          .doc(userId)
          .set(userMap);

      // Create initial wallet with 0 RPX
      final wallet = Wallet(
        userId: userId,
        rpxBalance: 0.0, // Starting balance
        lastUpdated: DateTime.now(),
      );

      // Save wallet to Firestore
      await _firestore
          .collection(_walletsCollection)
          .doc(userId)
          .set(wallet.toMap());

      print('User registered successfully: $userId');
      return {
        'success': true, 
        'message': 'Registration successful!', 
        'userId': userId,
        'email': email,
        'firstName': firstName,
      };
      
    } catch (e) {
      print('Registration error: $e');
      return {'success': false, 'message': 'Registration failed: ${e.toString()}'};
    }
  }

  // Login user
  static Future<Map<String, dynamic>> loginUser({
    required String username,
    required String password,
  }) async {
    try {
      print('Attempting login for: $username');

      // Find user by username
      final querySnapshot = await _firestore
          .collection(_usersCollection)
          .where('username', isEqualTo: username)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        return {'success': false, 'message': 'Username not found'};
      }

      final userDoc = querySnapshot.docs.first;
      final userData = userDoc.data();

      // Check password (in production, compare with hashed password)
      if (userData['password'] != password) {
        return {'success': false, 'message': 'Invalid password'};
      }

      // Check if email is verified
      final emailVerified = userData['emailVerified'] ?? false;
      if (!emailVerified) {
        return {
          'success': false, 
          'message': 'Please verify your email address before logging in.',
          'requiresVerification': true,
          'userId': userDoc.id,
          'email': userData['email'],
          'firstName': userData['firstName'],
        };
      }

      // Login successful
      _currentUserId = userDoc.id;
      _isLoggedIn = true;

      print('Login successful for user: $_currentUserId');
      return {'success': true, 'message': 'Login successful'};
      
    } catch (e) {
      print('Login error: $e');
      return {'success': false, 'message': 'Login failed: ${e.toString()}'};
    }
  }

  // Get current user data
  static Future<User?> getCurrentUser() async {
    try {
      if (_currentUserId == null) return null;

      final doc = await _firestore
          .collection(_usersCollection)
          .doc(_currentUserId)
          .get();

      if (doc.exists) {
        return User.fromMap(doc.data()!);
      }
      return null;
    } catch (e) {
      print('Get current user error: $e');
      return null;
    }
  }

  // Get current user wallet
  static Future<Wallet?> getCurrentUserWallet() async {
    try {
      if (_currentUserId == null) return null;

      final doc = await _firestore
          .collection(_walletsCollection)
          .doc(_currentUserId)
          .get();

      if (doc.exists) {
        return Wallet.fromMap(doc.data()!);
      }
      return null;
    } catch (e) {
      print('Get current user wallet error: $e');
      return null;
    }
  }

  // Update RPX balance
  static Future<bool> updateRpxBalance(double newBalance) async {
    try {
      if (_currentUserId == null) return false;

      await _firestore
          .collection(_walletsCollection)
          .doc(_currentUserId)
          .update({
            'rpxBalance': newBalance,
            'lastUpdated': DateTime.now().millisecondsSinceEpoch,
          });

      print('RPX balance updated to: $newBalance');
      return true;
    } catch (e) {
      print('Update RPX balance error: $e');
      return false;
    }
  }

  // Check if user is logged in
  static bool isLoggedIn() {
    return _isLoggedIn && _currentUserId != null;
  }

  // Get current user ID
  static String? getCurrentUserId() {
    return _currentUserId;
  }

  // Logout user
  static void logout() {
    _currentUserId = null;
    _isLoggedIn = false;
    print('User logged out successfully');
  }

  // Set user as authenticated (for auto-login after registration)
  static void setUserAuthenticated(String userId) {
    _currentUserId = userId;
    _isLoggedIn = true;
    print('User authenticated: $userId');
  }

  // Delete user account (optional - for complete CRUD)
  static Future<bool> deleteUserAccount() async {
    try {
      if (_currentUserId == null) return false;

      // Delete user document
      await _firestore
          .collection(_usersCollection)
          .doc(_currentUserId)
          .delete();

      // Delete wallet document
      await _firestore
          .collection(_walletsCollection)
          .doc(_currentUserId)
          .delete();

      // Clear session
      logout();

      print('User account deleted successfully');
      return true;
    } catch (e) {
      print('Delete user account error: $e');
      return false;
    }
  }

  // Get all users (for admin purposes - optional)
  static Future<List<User>> getAllUsers() async {
    try {
      final querySnapshot = await _firestore
          .collection(_usersCollection)
          .get();

      return querySnapshot.docs
          .map((doc) => User.fromMap(doc.data()))
          .toList();
    } catch (e) {
      print('Get all users error: $e');
      return [];
    }
  }

  // Get user by ID
  static Future<User?> getUserById(String userId) async {
    try {
      final docSnapshot = await _firestore
          .collection(_usersCollection)
          .doc(userId)
          .get();

      if (docSnapshot.exists && docSnapshot.data() != null) {
        return User.fromMap(docSnapshot.data()!);
      }
      return null;
    } catch (e) {
      print('Get user by ID error: $e');
      return null;
    }
  }

  // Get wallet by user ID
  static Future<Wallet?> getWalletByUserId(String userId) async {
    try {
      final docSnapshot = await _firestore
          .collection(_walletsCollection)
          .doc(userId)
          .get();

      if (docSnapshot.exists && docSnapshot.data() != null) {
        return Wallet.fromMap(docSnapshot.data()!);
      }
      return null;
    } catch (e) {
      print('Get wallet by user ID error: $e');
      return null;
    }
  }

  // Logout user
  static Future<void> logoutUser() async {
    logout();
  }

  // Update email verification status
  static Future<bool> updateEmailVerificationStatus(String userId, bool isVerified) async {
    try {
      await _firestore
          .collection(_usersCollection)
          .doc(userId)
          .update({'emailVerified': isVerified});
      
      print('Email verification status updated for user: $userId to $isVerified');
      return true;
    } catch (e) {
      print('Update email verification status error: $e');
      return false;
    }
  }

  // NOTIFICATION METHODS

  // Create a new notification (can be user-specific or global)
  static Future<bool> createNotification({
    required String fromName,
    required String title,
    required String subtitle,
    String? userId, // Optional - if null, creates global notification
    bool isGlobal = false, // Explicitly mark as global
  }) async {
    try {
      final notificationId = generateId();
      final notification = NotificationModel(
        id: notificationId,
        fromName: fromName,
        title: title,
        subtitle: subtitle,
        timestamp: DateTime.now(),
        isRead: false,
        userId: userId,
        isGlobal: isGlobal || userId == null, // Global if no userId or explicitly marked
      );

      await _firestore
          .collection(_notificationsCollection)
          .doc(notificationId)
          .set(notification.toMap());

      print('Notification created successfully: $notificationId (Global: ${notification.isGlobal})');
      return true;
    } catch (e) {
      print('Create notification error: $e');
      return false;
    }
  }

  // Get all notifications for a user (including global notifications)
  static Future<List<NotificationModel>> getNotifications(String userId) async {
    try {
      final List<NotificationModel> allNotifications = [];

      // Get user-specific notifications (without orderBy to avoid index requirement)
      try {
        final userNotificationsSnapshot = await _firestore
            .collection(_notificationsCollection)
            .where('userId', isEqualTo: userId)
            .get();

        allNotifications.addAll(
          userNotificationsSnapshot.docs
              .map((doc) => NotificationModel.fromMap(doc.data()))
              .toList()
        );
        print('Found ${userNotificationsSnapshot.docs.length} user-specific notifications');
      } catch (e) {
        print('Error getting user notifications: $e');
      }

      // Get global notifications and check read status for this user
      try {
        final globalNotificationsSnapshot = await _firestore
            .collection(_notificationsCollection)
            .where('isGlobal', isEqualTo: true)
            .get();

        // Get this user's read notifications
        final readNotificationsSnapshot = await _firestore
            .collection(_notificationReadsCollection)
            .where('userId', isEqualTo: userId)
            .get();

        final readNotificationIds = readNotificationsSnapshot.docs
            .map((doc) => doc.data()['notificationId'] as String)
            .toSet();

        // Add global notifications with user-specific read status
        for (final doc in globalNotificationsSnapshot.docs) {
          final notificationData = doc.data();
          final notificationId = notificationData['id'];
          
          // Override isRead based on user-specific read status
          notificationData['isRead'] = readNotificationIds.contains(notificationId);
          
          allNotifications.add(NotificationModel.fromMap(notificationData));
        }

        print('Found ${globalNotificationsSnapshot.docs.length} global notifications');
      } catch (e) {
        print('Error getting global notifications: $e');
      }

      // Sort by timestamp in Dart instead of Firestore (most recent first)
      allNotifications.sort((a, b) => b.timestamp.compareTo(a.timestamp));

      print('Total notifications found: ${allNotifications.length}');
      return allNotifications;
    } catch (e) {
      print('Get notifications error: $e');
      return [];
    }
  }

  // Get unread notification count for a user (including global notifications)
  static Future<int> getUnreadNotificationCount(String userId) async {
    try {
      int totalUnread = 0;

      // Get unread user-specific notifications
      try {
        final userNotificationsSnapshot = await _firestore
            .collection(_notificationsCollection)
            .where('userId', isEqualTo: userId)
            .where('isRead', isEqualTo: false)
            .get();

        totalUnread += userNotificationsSnapshot.docs.length;
        print('Found ${userNotificationsSnapshot.docs.length} unread user notifications');
      } catch (e) {
        print('Error getting unread user notifications: $e');
      }

      // Get unread global notifications for this user
      try {
        final globalNotificationsSnapshot = await _firestore
            .collection(_notificationsCollection)
            .where('isGlobal', isEqualTo: true)
            .get();

        // Get this user's read notifications
        final readNotificationsSnapshot = await _firestore
            .collection(_notificationReadsCollection)
            .where('userId', isEqualTo: userId)
            .get();

        final readNotificationIds = readNotificationsSnapshot.docs
            .map((doc) => doc.data()['notificationId'] as String)
            .toSet();

        // Count global notifications that are NOT in the user's read list
        final unreadGlobalCount = globalNotificationsSnapshot.docs
            .where((doc) => !readNotificationIds.contains(doc.data()['id']))
            .length;

        totalUnread += unreadGlobalCount;
        print('Found $unreadGlobalCount unread global notifications');
      } catch (e) {
        print('Error getting unread global notifications: $e');
      }

      print('Total unread notifications: $totalUnread');
      return totalUnread;
    } catch (e) {
      print('Get unread notification count error: $e');
      return 0;
    }
  }

  // Mark notification as read (handles both user-specific and global notifications)
  static Future<bool> markNotificationAsRead(String notificationId, String userId) async {
    try {
      // First check if this is a global notification
      final notificationDoc = await _firestore
          .collection(_notificationsCollection)
          .doc(notificationId)
          .get();

      if (!notificationDoc.exists) {
        print('Notification not found: $notificationId');
        return false;
      }

      final notificationData = notificationDoc.data()!;
      final isGlobal = notificationData['isGlobal'] ?? false;

      if (isGlobal) {
        // For global notifications, create/update a read record for this user
        final readRecordId = '${userId}_$notificationId';
        await _firestore
            .collection(_notificationReadsCollection)
            .doc(readRecordId)
            .set({
          'userId': userId,
          'notificationId': notificationId,
          'readAt': DateTime.now(),
        });
        print('Global notification marked as read for user $userId: $notificationId');
      } else {
        // For user-specific notifications, update the notification directly
        await _firestore
            .collection(_notificationsCollection)
            .doc(notificationId)
            .update({'isRead': true});
        print('User-specific notification marked as read: $notificationId');
      }

      return true;
    } catch (e) {
      print('Mark notification as read error: $e');
      return false;
    }
  }

  // Mark all notifications as read for a user
  static Future<bool> markAllNotificationsAsRead(String userId) async {
    try {
      final batch = _firestore.batch();
      int operationCount = 0;

      // Mark all user-specific unread notifications as read
      final userNotificationsSnapshot = await _firestore
          .collection(_notificationsCollection)
          .where('userId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .get();

      for (final doc in userNotificationsSnapshot.docs) {
        batch.update(doc.reference, {'isRead': true});
        operationCount++;
      }

      // For global notifications, create read records for all that user hasn't read yet
      final globalNotificationsSnapshot = await _firestore
          .collection(_notificationsCollection)
          .where('isGlobal', isEqualTo: true)
          .get();

      // Get existing read records for this user
      final existingReadsSnapshot = await _firestore
          .collection(_notificationReadsCollection)
          .where('userId', isEqualTo: userId)
          .get();

      final existingReadIds = existingReadsSnapshot.docs
          .map((doc) => doc.data()['notificationId'] as String)
          .toSet();

      // Create read records for global notifications not yet read by this user
      for (final doc in globalNotificationsSnapshot.docs) {
        final notificationId = doc.data()['id'] as String;
        if (!existingReadIds.contains(notificationId)) {
          final readRecordId = '${userId}_$notificationId';
          final readRecordRef = _firestore
              .collection(_notificationReadsCollection)
              .doc(readRecordId);

          batch.set(readRecordRef, {
            'userId': userId,
            'notificationId': notificationId,
            'readAt': DateTime.now(),
          });
          operationCount++;
        }
      }

      if (operationCount > 0) {
        await batch.commit();
        print('Marked $operationCount notifications as read for user: $userId');
      } else {
        print('No unread notifications found for user: $userId');
      }

      return true;
    } catch (e) {
      print('Mark all notifications as read error: $e');
      return false;
    }
  }
}