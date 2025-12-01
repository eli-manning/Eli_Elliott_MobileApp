// -----------------------------------------------------------------------
// Filename: db_user_profile.dart
// Author: Eli Manning
// Creation Date: 5/22/2024

// Description: This file contains the database helper functions for user
//              profiles.

////////////////////////////////////////////////////////////////////////////////////////////
// Imports
////////////////////////////////////////////////////////////////////////////////////////////
// Dart imports
import 'dart:async';

// Flutter external package imports
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

// App relative file imports
import '../providers/provider_user_profile.dart';
import '../util/logging/app_logger.dart';
import '../../models/user_profile.dart';
import 'firestore_keys.dart';

////////////////////////////////////////////////////////////////////////////////////////////
// Class definition for DB Helper
////////////////////////////////////////////////////////////////////////////////////////////
class DBUserProfile {
  // Static variables
  static StreamSubscription? _profileUpdateStream;

  ////////////////////////////////////////////////////////////////////////////////////////////
  // This method cancels the subscription to the DB that was initiated to update value in
  // realtime. This MUST be called before the user logs off.
  ////////////////////////////////////////////////////////////////////////////////////////////
  static Future<void> cancelProfileUpdateStream() async {
    if (_profileUpdateStream != null) {
      await _profileUpdateStream!.cancel();
    }
    _profileUpdateStream = null;
  }

  ////////////////////////////////////////////////////////////////////////////////////////////
  // Pulls the Firebase user's user profile from Firestore and uses the passed in provider
  // to update displays througout the app.
  //
  // Returns true if data was fetched and set in provider; false otherwise
  ////////////////////////////////////////////////////////////////////////////////////////////
  static Future<bool> fetchUserProfileAndSyncProvider(ProviderUserProfile providerUserProfile) async {
    // Initialize a completer so callers can await the first snapshot result
    final completer = Completer<bool>();

    // Get Firebase instance
    var db = FirebaseFirestore.instance;
    if (FirebaseAuth.instance.currentUser != null) {
      // Get the authenticated firebase user
      final FirebaseAuth auth = FirebaseAuth.instance;
      final User? user = auth.currentUser;

      // If no user logged in, return; otherwise continue
      if (user == null) {
        return false;
      }
      String uid = user.uid;

      // Try to get the user's data from firestore and setup for future updates
      try {
        _profileUpdateStream = db.collection(FS_COL_IC_USER_PROFILES).doc(uid).snapshots().listen(
          (docRef) async {
            if (docRef.exists) {
              Map<String, dynamic>? data = docRef.data()!;

              data["email"] = user.email;
              UserProfile userProfile = UserProfile.defFromJsonDbObject(data, user.uid);
              userProfile.uid = uid;
              final avatarSeedMissing = (data[FS_KEY_AVATAR_SEED] as String?)?.isEmpty ?? true;
              if (avatarSeedMissing) {
                userProfile.avatarSeed = UserProfile.generateAvatarSeed();
                await writeUserProfile(userProfile, merge: true);
              }

              // Use the provider to update the profile with new data
              await providerUserProfile.updateUserProfile(userProfile);
              if (!completer.isCompleted) {
                completer.complete(true);
              }
            } else if (!completer.isCompleted) {
              AppLogger.warning("User profile document missing for uid: $uid");
              completer.complete(false);
            }
          },
          onError: (error, stackTrace) async {
            AppLogger.error("Encountered problem loading user profile from firestore: $error");
            await providerUserProfile.wipeAndCancelDbStream();
            if (!completer.isCompleted) {
              completer.complete(false);
            }
          },
        );
      } catch (e) {
        AppLogger.error("Encountered problem loading user profile from firestore: $e");
        providerUserProfile.wipeAndCancelDbStream();
        if (!completer.isCompleted) {
          completer.complete(false);
        }
      }
    } else {
      if (!completer.isCompleted) {
        completer.complete(false);
      }
    }

    // Return status
    return completer.future;
  }

  ////////////////////////////////////////////////////////////////////////////////////////////
  // Writes the provided user profile to the database
  ////////////////////////////////////////////////////////////////////////////////////////////
  static Future<bool> writeUserProfile(UserProfile userProfile, {merge = true}) async {
    // Initialize success variable
    bool success = false;

    // Get Firebase instance
    var db = FirebaseFirestore.instance;
    if (FirebaseAuth.instance.currentUser != null) {
      // Get the authenticated firebase user
      final FirebaseAuth auth = FirebaseAuth.instance;
      final User? user = auth.currentUser;

      // If no user logged in, return; otherwise continue
      if (user == null) {
        return false;
      }
      String uid = user.uid;

      // Try to get the user's data from firestore
      try {
        // Attempt to write data
        await db.collection(FS_COL_IC_USER_PROFILES).doc(uid).set(userProfile.toJsonForDb(), SetOptions(merge: merge));
        success = true;
      } catch (e) {
        AppLogger.error("Encountered problem writing user profile to firestore.$e");

        success = false;
      }
    }

    // Return status
    return success;
  }

  ////////////////////////////////////////////////////////////////////////////////////////////
  // Attempts to pull a profile avatar for a UID using the DiceBear API seed stored in
  // Firestore. Only attempts fetch if the attemptFetch parameter is true; otherwise,
  // returns null.
  ////////////////////////////////////////////////////////////////////////////////////////////
  static Future<ImageProvider?> fetchUserProfileImageFromUid(String uid, bool attemptFetch) async {
    if (!attemptFetch) {
      return null;
    }

    try {
      final doc = await FirebaseFirestore.instance.collection(FS_COL_IC_USER_PROFILES).doc(uid).get();
      final seed = (doc.data()?[FS_KEY_AVATAR_SEED] as String?) ?? "";
      if (seed.isEmpty) {
        return null;
      }
      return NetworkImage(_buildAvatarUrl(seed));
    } catch (e) {
      AppLogger.error("Failed to fetch user profile image from uid: $e");
      return null;
    }
  }

  static String _buildAvatarUrl(String seed) {
    return "https://api.dicebear.com/7.x/adventurer/png?seed=$seed";
  }

////////////////////////////////////////////////////////////////////////////////
// Deletes the account data associated with the current user.
//
// Returns: A Future that completes when the account data is successfully deleted.
////////////////////////////////////////////////////////////////////////////////
  static Future<void> deleteAccountData() async {
    try {
      User? currentUser = FirebaseAuth.instance.currentUser; // Retrieve the currently authenticated user
      if (currentUser == null) {
        return; // Exit the method if the user is null
      }
      String userID = currentUser.uid; // User ID
      await FirebaseFirestore.instance
          .collection(FS_COL_IC_USER_PROFILES)
          .doc(userID)
          .delete(); // Delete the document associated with the user ID from the "FS_COL_MIC_USER_PROFILES" collection

      AppLogger.print('Document deleted successfully!');
    } catch (e) {
      AppLogger.error('Error deleting document: $e');
    }
  }
}
