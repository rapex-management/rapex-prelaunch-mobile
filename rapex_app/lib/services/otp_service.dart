import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/otp.dart';
import 'email_service.dart';
import 'firebase_service.dart';

class OTPService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _otpsCollection = 'otps';
  static const int _otpExpirationMinutes = 30;

  // Generate random 6-digit OTP
  static String _generateOTPCode() {
    final random = Random();
    return (100000 + random.nextInt(900000)).toString();
  }

  // Generate unique OTP ID
  static String _generateOTPId() {
    return DateTime.now().millisecondsSinceEpoch.toString() + 
           Random().nextInt(9999).toString().padLeft(4, '0');
  }

  // Generate and send OTP to user email
  static Future<Map<String, dynamic>> generateAndSendOTP({
    required String userId,
    required String email,
    required String userName,
  }) async {
    try {
      print('Generating OTP for user: $userId, email: $email');

      // Invalidate any existing OTPs for this user
      await _invalidateExistingOTPs(userId);

      // Generate new OTP
      final otpCode = _generateOTPCode();
      final otpId = _generateOTPId();
      final now = DateTime.now();
      final expiresAt = now.add(Duration(minutes: _otpExpirationMinutes));

      // Create OTP object
      final otp = OTP(
        id: otpId,
        userId: userId,
        email: email,
        code: otpCode,
        createdAt: now,
        expiresAt: expiresAt,
        isVerified: false,
        isUsed: false,
      );

      // Save OTP to Firestore
      await _firestore
          .collection(_otpsCollection)
          .doc(otpId)
          .set(otp.toMap());

      // Send OTP email
      final emailSent = await EmailService.sendOTPEmail(
        toEmail: email,
        otpCode: otpCode,
        userName: userName,
      );

      if (emailSent) {
        print('OTP generated and sent successfully: $otpId');
        return {
          'success': true,
          'message': 'OTP sent to your email address. Please check your inbox.',
          'otpId': otpId,
          'expiresAt': expiresAt.toIso8601String(),
        };
      } else {
        // If email failed, remove the OTP from database
        await _firestore.collection(_otpsCollection).doc(otpId).delete();
        return {
          'success': false,
          'message': 'Failed to send OTP email. Please try again.',
        };
      }

    } catch (e) {
      print('Generate and send OTP error: $e');
      return {
        'success': false,
        'message': 'Failed to generate OTP: ${e.toString()}',
      };
    }
  }

  // Verify OTP code
  static Future<Map<String, dynamic>> verifyOTP({
    required String userId,
    required String otpCode,
  }) async {
    try {
      print('Verifying OTP for user: $userId, code: $otpCode');

      // Find the OTP for this user
      final otpQuery = await _firestore
          .collection(_otpsCollection)
          .where('userId', isEqualTo: userId)
          .where('code', isEqualTo: otpCode)
          .where('isUsed', isEqualTo: false)
          .where('isVerified', isEqualTo: false)
          .limit(1)
          .get();

      if (otpQuery.docs.isEmpty) {
        return {
          'success': false,
          'message': 'Invalid OTP code. Please check and try again.',
        };
      }

      final otpDoc = otpQuery.docs.first;
      final otp = OTP.fromMap(otpDoc.data());

      // Check if OTP is expired
      if (otp.isExpired) {
        return {
          'success': false,
          'message': 'OTP code has expired. Please request a new one.',
        };
      }

      // Mark OTP as used and verified
      await _firestore.collection(_otpsCollection).doc(otp.id).update({
        'isUsed': true,
        'isVerified': true,
      });

      // Update user's email verification status
      await FirebaseService.updateEmailVerificationStatus(userId, true);

      // Get user details for welcome email
      final user = await FirebaseService.getUserById(userId);
      if (user != null) {
        // Send welcome email
        await EmailService.sendWelcomeEmail(
          toEmail: user.email,
          userName: user.firstName,
        );
      }

      print('OTP verified successfully for user: $userId');
      return {
        'success': true,
        'message': 'Email verified successfully! Welcome to Rapex.',
      };

    } catch (e) {
      print('Verify OTP error: $e');
      return {
        'success': false,
        'message': 'Failed to verify OTP: ${e.toString()}',
      };
    }
  }

  // Resend OTP (generates new one)
  static Future<Map<String, dynamic>> resendOTP({
    required String userId,
  }) async {
    try {
      print('Resending OTP for user: $userId');

      // Get user details
      final user = await FirebaseService.getUserById(userId);
      if (user == null) {
        return {
          'success': false,
          'message': 'User not found.',
        };
      }

      // Check if user is already verified
      if (user.emailVerified) {
        return {
          'success': false,
          'message': 'Email is already verified.',
        };
      }

      // Generate and send new OTP
      return await generateAndSendOTP(
        userId: userId,
        email: user.email,
        userName: user.firstName,
      );

    } catch (e) {
      print('Resend OTP error: $e');
      return {
        'success': false,
        'message': 'Failed to resend OTP: ${e.toString()}',
      };
    }
  }

  // Check if user has pending OTP
  static Future<bool> hasPendingOTP(String userId) async {
    try {
      final otpQuery = await _firestore
          .collection(_otpsCollection)
          .where('userId', isEqualTo: userId)
          .where('isUsed', isEqualTo: false)
          .where('isVerified', isEqualTo: false)
          .limit(1)
          .get();

      if (otpQuery.docs.isEmpty) return false;

      final otp = OTP.fromMap(otpQuery.docs.first.data());
      return !otp.isExpired;

    } catch (e) {
      print('Check pending OTP error: $e');
      return false;
    }
  }

  // Get remaining time for OTP expiration
  static Future<Duration?> getOTPRemainingTime(String userId) async {
    try {
      final otpQuery = await _firestore
          .collection(_otpsCollection)
          .where('userId', isEqualTo: userId)
          .where('isUsed', isEqualTo: false)
          .where('isVerified', isEqualTo: false)
          .limit(1)
          .get();

      if (otpQuery.docs.isEmpty) return null;

      final otp = OTP.fromMap(otpQuery.docs.first.data());
      if (otp.isExpired) return null;

      return otp.expiresAt.difference(DateTime.now());

    } catch (e) {
      print('Get OTP remaining time error: $e');
      return null;
    }
  }

  // Invalidate all existing OTPs for a user
  static Future<void> _invalidateExistingOTPs(String userId) async {
    try {
      final otpQuery = await _firestore
          .collection(_otpsCollection)
          .where('userId', isEqualTo: userId)
          .where('isUsed', isEqualTo: false)
          .get();

      final batch = _firestore.batch();
      for (final doc in otpQuery.docs) {
        batch.update(doc.reference, {'isUsed': true});
      }

      if (otpQuery.docs.isNotEmpty) {
        await batch.commit();
        print('Invalidated ${otpQuery.docs.length} existing OTPs for user: $userId');
      }

    } catch (e) {
      print('Invalidate existing OTPs error: $e');
    }
  }

  // Clean up expired OTPs (should be run periodically)
  static Future<void> cleanupExpiredOTPs() async {
    try {
      final now = DateTime.now();
      final expiredOTPs = await _firestore
          .collection(_otpsCollection)
          .where('expiresAt', isLessThan: now.toIso8601String())
          .get();

      final batch = _firestore.batch();
      for (final doc in expiredOTPs.docs) {
        batch.delete(doc.reference);
      }

      if (expiredOTPs.docs.isNotEmpty) {
        await batch.commit();
        print('Cleaned up ${expiredOTPs.docs.length} expired OTPs');
      }

    } catch (e) {
      print('Cleanup expired OTPs error: $e');
    }
  }
}