import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:flutter/material.dart';
import 'dart:ui' as ui;
import '../models/referral.dart';
import '../models/user.dart';
import 'firebase_service.dart';

class ReferralService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Generate QR code as image bytes
  Future<Uint8List> generateQRCode(String referralCode) async {
    try {
      final painter = QrPainter(
        data: referralCode,
        version: QrVersions.auto,
        errorCorrectionLevel: QrErrorCorrectLevel.M,
        color: Colors.black,
        emptyColor: Colors.white,
      );

      final picture = await painter.toPicture(300);
      final image = await picture.toImage(300, 300);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      
      return byteData!.buffer.asUint8List();
    } catch (e) {
      print('Error generating QR code: $e');
      rethrow;
    }
  }

  // Validate referral code format
  bool isValidReferralCodeFormat(String code) {
    // Should be 8 characters, alphanumeric, uppercase
    final regex = RegExp(r'^[A-Z0-9]{8}$');
    return regex.hasMatch(code);
  }

  // Check if referral code exists and belongs to a valid user
  Future<User?> validateReferralCode(String referralCode) async {
    try {
      if (!isValidReferralCodeFormat(referralCode)) {
        return null;
      }

      final userQuery = await _firestore
          .collection('users')
          .where('referralCode', isEqualTo: referralCode)
          .limit(1)
          .get();

      if (userQuery.docs.isEmpty) {
        return null;
      }

      return User.fromMap(userQuery.docs.first.data());
    } catch (e) {
      print('Error validating referral code: $e');
      return null;
    }
  }

  // Check if user has already used a referral
  Future<bool> hasUsedReferral(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (!userDoc.exists) {
        return false;
      }
      
      final userData = userDoc.data()!;
      
      // If referralUsed field doesn't exist, set it to false (for existing users)
      if (!userData.containsKey('referralUsed')) {
        await _firestore.collection('users').doc(userId).update({
          'referralUsed': false
        });
        return false;
      }
      
      final referralUsed = userData['referralUsed'] ?? false;
      return referralUsed;
    } catch (e) {
      print('Error checking referral usage: $e');
      return false;
    }
  }

  // Check if user has already been referred by someone
  Future<bool> hasExistingReferral(String userId) async {
    try {
      final referralQuery = await _firestore
          .collection('referrals')
          .where('referredUserId', isEqualTo: userId)
          .limit(1)
          .get();
      
      return referralQuery.docs.isNotEmpty;
    } catch (e) {
      print('Error checking existing referral: $e');
      return false;
    }
  }

  // Create a referral relationship
  Future<bool> createReferral({
    required String referrerCode,
    required String referredUserId,
  }) async {
    try {
      // Validate referrer exists
      final referrer = await validateReferralCode(referrerCode);
      if (referrer == null) {
        throw Exception('Invalid referral code');
      }

      // Prevent self-referral
      if (referrer.id == referredUserId) {
        throw Exception('Cannot refer yourself');
      }

      // Check if user has already used a referral
      final alreadyUsedReferral = await hasUsedReferral(referredUserId);
      if (alreadyUsedReferral) {
        throw Exception('User has already used a referral');
      }

      // Check if user already has an existing referral
      final hasExistingRef = await hasExistingReferral(referredUserId);
      if (hasExistingRef) {
        throw Exception('User already has an existing referral');
      }

      // Create referral document
      final referralId = _firestore.collection('referrals').doc().id;
      final referral = Referral(
        id: referralId,
        referrerId: referrer.id,
        referredUserId: referredUserId,
        referralCode: referrerCode,
        createdAt: DateTime.now(),
        rewardAmount: 5.0,
        status: 'pending',
      );

      await _firestore.collection('referrals').doc(referralId).set(referral.toMap());

      // Update referred user to mark referral as used
      await _firestore.collection('users').doc(referredUserId).update({
        'referralUsed': true,
        'referredBy': referrer.id,
      });

      return true;
    } catch (e) {
      print('Error creating referral: $e');
      return false;
    }
  }

  // Process referral reward after OTP verification
  Future<bool> processReferralReward(String referredUserId) async {
    try {
      // Find pending referral for this user
      final referralQuery = await _firestore
          .collection('referrals')
          .where('referredUserId', isEqualTo: referredUserId)
          .where('status', isEqualTo: 'pending')
          .limit(1)
          .get();

      if (referralQuery.docs.isEmpty) {
        print('No pending referral found for user: $referredUserId');
        return false;
      }

      final referralData = referralQuery.docs.first.data();
      final referral = Referral.fromMap(referralData);

      if (!referral.canBeCredited) {
        print('Referral cannot be credited: ${referral.status}');
        return false;
      }

      // CRITICAL CHECK: Verify that the REFERRED USER has completed OTP verification
      final referredUserDoc = await _firestore
          .collection('users')
          .doc(referral.referredUserId)
          .get();

      if (!referredUserDoc.exists) {
        print('Referred user document not found: ${referral.referredUserId}');
        return false;
      }

      final referredUserData = referredUserDoc.data()!;
      final referredUserEmailVerified = referredUserData['emailVerified'] ?? false;

      if (!referredUserEmailVerified) {
        print('Referral reward blocked: Referred user ${referral.referredUserId} has not verified their email');
        return false;
      }

      print('✅ Referred user email verification confirmed for ${referral.referredUserId}');

      // Update referrer's balance
      final referrerWallet = await FirebaseService.getWalletByUserId(referral.referrerId);
      if (referrerWallet == null) {
        print('Referrer wallet not found');
        return false;
      }

      final updatedBalance = referrerWallet.rpxBalance + referral.rewardAmount;
      await _firestore.collection('wallets').doc(referral.referrerId).update({
        'rpxBalance': updatedBalance,
        'lastUpdated': DateTime.now().toIso8601String(),
      });

      // Update referral status to credited
      await _firestore.collection('referrals').doc(referral.id).update({
        'status': 'credited',
      });

      print('Referral reward processed: +${referral.rewardAmount} RPX to ${referral.referrerId}');
      return true;
    } catch (e) {
      print('Error processing referral reward: $e');
      return false;
    }
  }

  // Get user's referral statistics
  Future<Map<String, dynamic>> getReferralStats(String userId) async {
    try {
      // Get user's referrals (people they referred)
      final referralsQuery = await _firestore
          .collection('referrals')
          .where('referrerId', isEqualTo: userId)
          .get();

      final totalReferrals = referralsQuery.docs.length;
      final creditedReferrals = referralsQuery.docs
          .where((doc) => doc.data()['status'] == 'credited')
          .length;
      
      final totalEarned = referralsQuery.docs
          .where((doc) => doc.data()['status'] == 'credited')
          .fold<double>(0.0, (sum, doc) => sum + (doc.data()['rewardAmount'] ?? 0.0));

      return {
        'totalReferrals': totalReferrals,
        'creditedReferrals': creditedReferrals,
        'pendingReferrals': totalReferrals - creditedReferrals,
        'totalEarned': totalEarned,
      };
    } catch (e) {
      print('Error getting referral stats: $e');
      return {
        'totalReferrals': 0,
        'creditedReferrals': 0,
        'pendingReferrals': 0,
        'totalEarned': 0.0,
      };
    }
  }

  // Get user's referral history
  Future<List<Map<String, dynamic>>> getReferralHistory(String userId) async {
    try {
      final referralsQuery = await _firestore
          .collection('referrals')
          .where('referrerId', isEqualTo: userId)
          .get();

      List<Map<String, dynamic>> referralHistory = [];

      for (var doc in referralsQuery.docs) {
        final referralData = doc.data();
        final referral = Referral.fromMap(referralData);

        // Get the referred user's information
        String referredUserName = 'Unknown User';
        try {
          final referredUserDoc = await _firestore
              .collection('users')
              .doc(referral.referredUserId)
              .get();
          
          if (referredUserDoc.exists) {
            final userData = referredUserDoc.data()!;
            final firstName = userData['firstName'] ?? '';
            final middleName = userData['middleName'] ?? '';
            final lastName = userData['lastName'] ?? '';
            
            // Build complete name
            referredUserName = '$firstName ${middleName.isNotEmpty ? '$middleName ' : ''}$lastName'.trim();
            if (referredUserName.isEmpty) {
              referredUserName = userData['username'] ?? 'Unknown User';
            }
          }
        } catch (e) {
          print('Error getting referred user info: $e');
        }

        referralHistory.add({
          'referral': referral,
          'referredUserName': referredUserName,
        });
      }

      // Sort by creation date descending (newest first)
      referralHistory.sort((a, b) {
        final aReferral = a['referral'] as Referral;
        final bReferral = b['referral'] as Referral;
        return bReferral.createdAt.compareTo(aReferral.createdAt);
      });

      return referralHistory;
    } catch (e) {
      print('Error getting referral history: $e');
      return [];
    }
  }

  // Clean up expired referrals (utility method)
  Future<void> cleanupExpiredReferrals() async {
    try {
      final thirtyDaysAgo = DateTime.now().subtract(Duration(days: 30));
      
      final expiredQuery = await _firestore
          .collection('referrals')
          .where('status', isEqualTo: 'pending')
          .where('createdAt', isLessThan: thirtyDaysAgo.toIso8601String())
          .get();

      final batch = _firestore.batch();
      for (final doc in expiredQuery.docs) {
        batch.update(doc.reference, {'status': 'expired'});
      }

      await batch.commit();
      print('Cleaned up ${expiredQuery.docs.length} expired referrals');
    } catch (e) {
      print('Error cleaning up expired referrals: $e');
    }
  }
}