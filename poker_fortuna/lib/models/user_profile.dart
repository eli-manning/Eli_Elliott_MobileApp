// -----------------------------------------------------------------------
// Filename: user_profile.dart
// Author: Eli Manning
// Creation Date: 5/22/2024

// Description: This file contains the model for the user profile

//////////////////////////////////////////////////////////////////////////
// Imports
//////////////////////////////////////////////////////////////////////////
// Flutter external package imports
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

// App relative imports
import '../db_helpers/firestore_keys.dart';

// Enum definition for account creation status
enum AccountCreationStep {
  ACC_STEP_ONBOARDING_PROFILE_CONTACT_INFO,
  ACC_STEP_ONBOARDING_COMPLETE,
}

// Enum definition for permission level
// NOTE: Do NOT change the order of these enums. They are used for permissions
// checking (e.g., Developer has access to Beta and Production, but not vice versa by
// the fact that Developer is the highest enum value)
enum PermissionLevel { PRODUCTION, BETA, DEVELOPER }

//////////////////////////////////////////////////////////////////////////
// Model class definitition
//////////////////////////////////////////////////////////////////////////
class UserProfile {
  ////////////////////////////////////////////////////////////////////////
  // Instance variables
  ////////////////////////////////////////////////////////////////////////
  String _uid = "";
  String _firstName = "";
  String _lastName = "";
  String _email = "";
  String _avatarSeed = "";
  int _chips = 1000;
  PermissionLevel _permissionLevel = PermissionLevel.PRODUCTION;
  int _accountCreationTime = 0;
  DateTime _dateLastPasswordChange = DateTime.now().add(
    const Duration(days: -365),
  );
  AccountCreationStep _accountCreationStep =
      AccountCreationStep.ACC_STEP_ONBOARDING_PROFILE_CONTACT_INFO;

  ////////////////////////////////////////////////////////////////////////
  // CONSTRUCTORS
  ////////////////////////////////////////////////////////////////////////
  // Positional Constructor
  UserProfile(
    this._uid,
    this._firstName,
    this._lastName,
    this._email,
    this._avatarSeed,
    this._chips,
    this._permissionLevel,
    this._accountCreationTime,
    this._dateLastPasswordChange,
    this._accountCreationStep,
  );

  // Named Constructor
  UserProfile.empty() {
    _uid = "";
    _lastName = "";
    _firstName = "";
    _email = "";
    _avatarSeed = "";
    _chips = 1000;
    _permissionLevel = PermissionLevel.PRODUCTION;
    _accountCreationTime = 0;
    _accountCreationStep =
        AccountCreationStep.ACC_STEP_ONBOARDING_PROFILE_CONTACT_INFO;
  }

  ////////////////////////////////////////////////////////////////////////
  // Creates a new User profile and populates using the JSON object passed
  // in as parameter
  ////////////////////////////////////////////////////////////////////////
  UserProfile.defFromJsonDbObject(
    Map<String, dynamic> jsonObject,
    String firebaseUid,
  ) {
    firstName = jsonObject["first_name"] ?? "";
    lastName = jsonObject["last_name"] ?? "";
    email = jsonObject["email"] ?? "";
    _avatarSeed = (jsonObject[FS_KEY_AVATAR_SEED] as String?) ?? "";
    uid = firebaseUid;
    if (_avatarSeed.isEmpty) {
      _avatarSeed = generateAvatarSeed();
    }
    _chips = (jsonObject[FS_KEY_CHIPS] as num?)?.toInt() ?? 1000;
    permissionLevel = _getPermissionLevelFromString(
      jsonObject["permission_level"] ??
          _getStringFromPermissionLevel(PermissionLevel.PRODUCTION),
    );
    _dateLastPasswordChange =
        (jsonObject["date_last_password_change"] as Timestamp?)?.toDate() ??
        DateTime.now().add(const Duration(days: -365));
    accountCreationStep = getStepFromString(
      jsonObject["account_creation_step"] ??
          getStringFromStep(
            AccountCreationStep.ACC_STEP_ONBOARDING_PROFILE_CONTACT_INFO,
          ),
    );
  }

  ////////////////////////////////////////////////////////////////////////
  // SETTERS
  ////////////////////////////////////////////////////////////////////////
  set uid(String value) => _uid = value;
  set firstName(String value) => _firstName = value;
  set lastName(String value) => _lastName = value;
  set email(String value) => _email = value;

  set permissionLevel(PermissionLevel value) => _permissionLevel = value;
  set accountCreationTime(int value) => _accountCreationTime = value;
  set dateLastPasswordChange(DateTime value) => _dateLastPasswordChange = value;
  set accountCreationStep(AccountCreationStep value) =>
      _accountCreationStep = value;
  set chips(int value) => _chips = value;
  set avatarSeed(String value) => _avatarSeed = value;

  ////////////////////////////////////////////////////////////////////////
  // GETTERS
  ////////////////////////////////////////////////////////////////////////
  String get uid => _uid;
  String get firstName => _firstName;
  String get lastName => _lastName;
  String get email => _email;
  String get avatarSeed => _avatarSeed;

  PermissionLevel get permissionLevel => _permissionLevel;
  int get accountCreationTime => _accountCreationTime;
  DateTime get dateLastPasswordChange => _dateLastPasswordChange;
  AccountCreationStep get accountCreationStep => _accountCreationStep;
  int get chips => _chips;

  ////////////////////////////////////////////////////////////////////////
  ////////////////////////////////////////////////////////////////////////
  /// UTILITY METHODS
  ////////////////////////////////////////////////////////////////////////
  ////////////////////////////////////////////////////////////////////////
  ////////////////////////////////////////////////////////////////////////
  // Method checks to see if the user profile has been initialized
  // by checking if key data items exist
  ////////////////////////////////////////////////////////////////////////
  bool isMissingKeyData() {
    return (uid.isEmpty ||
        firstName.isEmpty ||
        lastName.isEmpty ||
        email.isEmpty);
  }

  ////////////////////////////////////////////////////////////////
  // Converts from enum status to string (for DB usage)
  ////////////////////////////////////////////////////////////////
  String getStringFromStep(AccountCreationStep step) {
    if (step == AccountCreationStep.ACC_STEP_ONBOARDING_PROFILE_CONTACT_INFO)
      return "Contact";
    if (step == AccountCreationStep.ACC_STEP_ONBOARDING_COMPLETE)
      return "Complete";
    return "Contact";
  }

  ////////////////////////////////////////////////////////////////
  // Converts from String to enum status (for DB usage)
  ////////////////////////////////////////////////////////////////
  AccountCreationStep getStepFromString(String stepStr) {
    if (stepStr == "Contact")
      return AccountCreationStep.ACC_STEP_ONBOARDING_PROFILE_CONTACT_INFO;
    if (stepStr == "Complete")
      return AccountCreationStep.ACC_STEP_ONBOARDING_COMPLETE;
    return AccountCreationStep.ACC_STEP_ONBOARDING_COMPLETE;
  }

  ////////////////////////////////////////////////////////////////////////
  // Converts from enum status to string (for DB usage) for
  // permission level
  ////////////////////////////////////////////////////////////////////////
  String _getStringFromPermissionLevel(PermissionLevel permissionLevel) {
    if (permissionLevel == PermissionLevel.PRODUCTION) return "Production";
    if (permissionLevel == PermissionLevel.BETA) return "Beta";
    if (permissionLevel == PermissionLevel.DEVELOPER) return "Developer";
    return "Production";
  }

  ////////////////////////////////////////////////////////////////////////
  // Converts from String to enum status for permission level
  ////////////////////////////////////////////////////////////////////////
  PermissionLevel _getPermissionLevelFromString(String permissionLevelStr) {
    if (permissionLevelStr == "Production") return PermissionLevel.PRODUCTION;
    if (permissionLevelStr == "Beta") return PermissionLevel.BETA;
    if (permissionLevelStr == "Developer") return PermissionLevel.DEVELOPER;
    return PermissionLevel.PRODUCTION;
  }

  ////////////////////////////////////////////////////////////////////////
  // Generates a random avatar seed for the DiceBear API.
  static String generateAvatarSeed() {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final rand = Random.secure();

    return List.generate(
      12,
      (index) => chars[rand.nextInt(chars.length)],
    ).join();
  }

  // Converts to JSON for saving to noSQL database
  ////////////////////////////////////////////////////////////////////////
  Map<String, dynamic> toJsonForDb() {
    // Create empty map
    Map<String, dynamic> jsonObject = {};

    // Ensure an avatar seed exists before persisting.
    if (_avatarSeed.isEmpty) {
      _avatarSeed = generateAvatarSeed();
    }

    // Add all fields to the json map
    //dbObject[""] = uid; // FYI: Not currently stored in DB
    jsonObject["first_name"] = firstName;
    jsonObject["last_name"] = lastName;
    jsonObject["email"] = email;
    jsonObject["email_lowercase"] = email
        .toLowerCase(); // Added for bf_manage_share_request GCF
    jsonObject["permission_level"] = _getStringFromPermissionLevel(
      permissionLevel,
    );
    jsonObject["account_creation_time"] = accountCreationTime;
    jsonObject["date_last_password_change"] = _dateLastPasswordChange;
    jsonObject["account_creation_step"] = getStringFromStep(
      accountCreationStep,
    );
    jsonObject[FS_KEY_CHIPS] = chips;
    jsonObject[FS_KEY_AVATAR_SEED] = _avatarSeed;

    // Return the JSON object
    return jsonObject;
  }
}
