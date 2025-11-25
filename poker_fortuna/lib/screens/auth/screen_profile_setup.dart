// -----------------------------------------------------------------------
// Filename: screen_provider_setup.dart
// Author: Eli Manning
// Creation Date: 5/27/2024
// Description: This file contains the screen for setting up the user's
//              profile.

//////////////////////////////////////////////////////////////////////////
// Imports
//////////////////////////////////////////////////////////////////////////
// Flutter external package imports
import 'package:csc322_starter_app/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';

// App relative file imports
import '../../widgets/general/widget_profile_avatar.dart';
import '../../providers/provider_user_profile.dart';
import '../../util/message_display/snackbar.dart';
import '../../util/logging/app_logger.dart';
import '../../providers/provider_auth.dart';
import '../../models/user_profile.dart';

//////////////////////////////////////////////////////////////////
// StateFUL widget which manages state. Simply initializes the
// state object.
//////////////////////////////////////////////////////////////////
class ScreenProfileSetup extends ConsumerStatefulWidget {
  static const routeName = '/profileSetup';

  // Final variables passed in as parameters
  final bool isAuth;

  const ScreenProfileSetup({super.key, required this.isAuth});

  @override
  ConsumerState<ScreenProfileSetup> createState() => _ScreenProfileSetupState();
}

//////////////////////////////////////////////////////////////////
// The actual STATE which is managed by the above widget.
//////////////////////////////////////////////////////////////////
class _ScreenProfileSetupState extends ConsumerState<ScreenProfileSetup> {
  // The "instance variables" managed in this state
  var _isInit = true;
  late ProviderUserProfile _providerUserProfile;
  late ProviderAuth _providerAuth;
  bool _randomizingAvatar = false;
  String? _tempAvatarSeed;
  ImageProvider? _tempAvatarImage;
  bool _updated = false;

  // Finals used in this widget
  final _auth = FirebaseAuth.instance;
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();

  ////////////////////////////////////////////////////////////////
  // Runs the following code once upon initialization
  ////////////////////////////////////////////////////////////////
  @override
  void didChangeDependencies() {
    // If first time running this code, update provider settings
    if (_isInit) {
      _init();

      //Update text fields to contain current names if set
      if (!widget.isAuth) {
        _firstNameController.text = _providerUserProfile.firstName;
        _lastNameController.text = _providerUserProfile.lastName;
      }

      // Now initialized; run super method
      _isInit = false;
      super.didChangeDependencies();
    }
  }

  ////////////////////////////////////////////////////////////////
  ////////////////////////////////////////////////////////////////
  /// Helper Methods (for state object)
  ////////////////////////////////////////////////////////////////
  ////////////////////////////////////////////////////////////////

  ////////////////////////////////////////////////////////////////
  // Gets the current state of the providers for consumption on
  // this page
  ////////////////////////////////////////////////////////////////
  _init() async {
    // Get the providers
    _providerUserProfile = ref.watch(providerUserProfile);
    _providerAuth = ref.watch(providerAuth);
    _tempAvatarSeed = _providerUserProfile.avatarSeed.isEmpty
        ? null
        : _providerUserProfile.avatarSeed;
    _tempAvatarImage = _providerUserProfile.userImage;
    if (_tempAvatarImage == null && (_tempAvatarSeed ?? '').isNotEmpty) {
      _tempAvatarImage = NetworkImage(
        "https://api.dicebear.com/7.x/adventurer/png?seed=$_tempAvatarSeed",
      );
    }
  }

  @override
  void initState() {
    super.initState();
  }

  ////////////////////////////////////////////////////////////////
  // Attempts to either login to existing account or signup for
  // new account.
  ////////////////////////////////////////////////////////////////
  void _submitAuthForm(
    String email,
    String password,
    bool isLogin,
    BuildContext ctx,
  ) async {
    try {
      // Update screen to indicate loading spinner
      setState(() {});

      // If in "login mode", attempt to login with email/password...
      User? user = _auth.currentUser;
      if (isLogin) {
        // Attempt login
        String errorMessage = (await _providerAuth.signinWithPassword(
          email,
          password,
        )).trim();

        // If there was an error, display it...otherwise return true for success
        if (errorMessage.isNotEmpty) {
          //Snackbar.show(SnackbarDisplayType.SB_ERROR, errorMessage, false, context);
          setState(() {});
        }

        // }
      } else {
        // ...otherwise, attempt to create a new account
        // Attempt to create a new account
        await _auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );

        // Send verification e-mail and create initial user profile
        try {
          await FirebaseAuth.instance.currentUser?.sendEmailVerification();
          _providerUserProfile.email = user?.email ?? email;
          _providerUserProfile.accountCreationStep =
              AccountCreationStep.ACC_STEP_ONBOARDING_PROFILE_CONTACT_INFO;
          await _providerUserProfile.writeUserProfileToDb();
          _providerAuth.isSigningIn = false;
        } catch (e) {
          AppLogger.warning(
            "Issue with sending email verification or writing to user profile.  email: $e",
          );
        }

        // ...and send verification email
        if (user != null && !user.emailVerified) {
          await user.sendEmailVerification();

          // ...and display to user as "Snack bar" pop-up at bottom of screen
          if (mounted) {
            Snackbar.show(
              SnackbarDisplayType.SB_INFO,
              'Check ${user.email} for verification link.',
              context,
            );
          }
        }
      }
    } on FirebaseAuthException catch (err) {
      // If error, dis-engage loading screen and display to user
      setState(() {});

      // If error occurs, gather error message...
      var message = 'An error occurred, please check your credentials!';
      if (err.message != null) message = err.message!;
      if (mounted) {
        Snackbar.show(SnackbarDisplayType.SB_ERROR, message, ctx);
      }
    }
  }

  ////////////////////////////////////////////////////////////////
  // Does basic validation and attempts to authenticate using the
  // method called in from the parent screen/widget.
  ////////////////////////////////////////////////////////////////
  Future<void> _trySubmit() async {
    // Unfocus from any controls that may have focus to disengage the keyboard
    FocusScope.of(context).unfocus();

    // If the form validates, save the data and then execute the callback function,
    // which attempts to either login to existing account or signup for new account.
    final isValid = _formKey.currentState!.validate();
    if (isValid) {
      _formKey.currentState!.save();

      // Update profile information and write to database
      _providerUserProfile.firstName = _firstNameController.text.trim();
      _providerUserProfile.lastName = _lastNameController.text.trim();
      _providerUserProfile.accountCreationStep =
          AccountCreationStep.ACC_STEP_ONBOARDING_COMPLETE;
      if ((_tempAvatarSeed ?? '').isNotEmpty) {
        _providerUserProfile.avatarSeed = _tempAvatarSeed!;
      }
      await _providerUserProfile.writeUserProfileToDb();
      _updated = false;

      //If saving a snack-bar will appear and will pop the navigator
      if (!widget.isAuth) {
        Snackbar.show(
          SnackbarDisplayType.SB_SUCCESS,
          "Profile Updated",
          context,
        );
        context.pop();
      }
    }
  }

  Future<bool> _confirmExit() async {
    if (!_updated) return true;
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Unsaved Changes'),
        content: const Text(
          'You have unsaved changes. Are you sure you want to exit?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Exit'),
          ),
        ],
      ),
    );
    return shouldExit ?? false;
  }

  ////////////////////////////////////////////////////////////////
  // Randomize the avatar seed locally; optionally persist when requested.
  ////////////////////////////////////////////////////////////////
  Future<void> _randomizeAvatar(bool persist) async {
    if (_randomizingAvatar) return;
    setState(() => _randomizingAvatar = true);
    try {
      final newSeed = UserProfile.generateAvatarSeed();
      _tempAvatarSeed = newSeed;
      _tempAvatarImage = NetworkImage(
        "https://api.dicebear.com/7.x/adventurer/png?seed=$newSeed",
      );
      if (mounted) setState(() {});
      if (persist) {
        _providerUserProfile.avatarSeed = newSeed;
        await _providerUserProfile.writeUserProfileToDb();
      }
    } catch (e) {
      AppLogger.error('Failed to update avatar: $e');
      if (mounted) {
        Snackbar.show(
          SnackbarDisplayType.SB_ERROR,
          'Could not update avatar',
          context,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _randomizingAvatar = false);
      }
    }
  }

  //////////////////////////////////////////////////////////////////////////
  // Primary Flutter method overriden which describes the layout
  // and bindings for this widget.
  //////////////////////////////////////////////////////////////////////////
  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _confirmExit,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: Form(
          key: _formKey,
          child: AutofillGroup(
            child: SingleChildScrollView(
              child: Container(
                constraints: BoxConstraints(
                  minHeight: MediaQuery.of(context).size.height,
                ),
                child: Column(
                  mainAxisAlignment: widget.isAuth
                      ? MainAxisAlignment.center
                      : MainAxisAlignment.start,
                  children: [
                  ///////////////////////////////////////////////////////////////////////
                  // Logo
                  ///////////////////////////////////////////////////////////////////////
                  // Padding(
                  //   padding: const EdgeInsets.symmetric(vertical: 5),
                  //   child: Image.asset(
                  //     'images/logo.png',
                  //     height: MediaQuery.of(context).size.width * .5,
                  //   ),
                  // ),
                  ///////////////////////////////////////////////////////////////////////
                  // Profile Avatar
                  ///////////////////////////////////////////////////////////////////////
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 30, top: 20),
                      child: Column(
                        children: [
                          ProfileAvatar(
                            radius: 60,
                            userImage:
                                _tempAvatarImage ??
                                _providerUserProfile.userImage,
                            userWholeName: _providerUserProfile.wholeName,
                          ),
                          const SizedBox(height: 12),
                          TextButton.icon(
                            onPressed: _randomizingAvatar
                                ? null
                                : () {
                                    _randomizeAvatar(false);
                                  setState(() {
                                      _updated = true;
                                    });
                                  },
                            icon: _randomizingAvatar
                                ? const SizedBox(
                                    height: 16,
                                    width: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.shuffle),
                            label: Text(
                              _randomizingAvatar
                                  ? 'Updating...'
                                  : 'Randomize Avatar',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  ///////////////////////////////////////////////////////////////////////
                  // First Name Text Field
                  ///////////////////////////////////////////////////////////////////////
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: TextFormField(
                      controller: _firstNameController,
                      autofillHints: const [AutofillHints.givenName],
                      autocorrect: false,
                      textCapitalization: TextCapitalization.sentences,
                      validator: (value) {
                        if (value!.isEmpty) {
                          return 'Please enter a first name.';
                        }
                        return null;
                      },
                      onChanged: (_) => _updated = true,
                      onSaved: (value) {},
                      keyboardType: TextInputType.name,
                      decoration: InputDecoration(labelText: 'First Name'),
                    ),
                  ),
                  ///////////////////////////////////////////////////////////////////////
                  // Last Name Text Field
                  ///////////////////////////////////////////////////////////////////////
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: TextFormField(
                      controller: _lastNameController,
                      autofillHints: const [AutofillHints.familyName],
                      autocorrect: false,
                      textCapitalization: TextCapitalization.sentences,
                      validator: (value) {
                        if (value!.isEmpty) {
                          return 'Please enter a last name.';
                        }
                        return null;
                      },
                      onChanged: (_) => _updated = true,
                      onSaved: (value) {},
                      keyboardType: TextInputType.name,
                      decoration: InputDecoration(labelText: 'Last Name'),
                    ),
                  ),
                  ///////////////////////////////////////////////////////////////////////
                  /// Continue Button and Cancel Button
                  ///////////////////////////////////////////////////////////////////////
                  Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 0),
                        child: Column(
                          children: [
                            ElevatedButton(
                              onPressed: () {
                                _trySubmit();
                              },
                              child: widget.isAuth
                                  ? const Text("Submit")
                                  : const Text("Update"),
                            ),
                          ],
                        ),
                      ),
                      if (widget.isAuth)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 0),
                          child: TextButton(
                            onPressed: () => _providerAuth
                                .clearAuthedUserDetailsAndSignout(),
                            child: const Text("Log out"),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          ),
        ),
      ),
    );
  }
}
