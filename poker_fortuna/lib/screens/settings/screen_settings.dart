// -----------------------------------------------------------------------
// Filename: screen_settings.dart
// Original Author: Wyatt Bodle
// Creation Date: 6/06/2024
// Copyright: (c) 2024 CSC322
// Description: This file contains the screen for optional settings.
// -----------------------------------------------------------------------

//////////////////////////////////////////////////////////////////////////
// Imports
//////////////////////////////////////////////////////////////////////////

// Flutter external package imports
import 'package:csc322_starter_app/db_helpers/db_games.dart';
import 'package:csc322_starter_app/main.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:csc322_starter_app/widgets/navigation/widget_primary_app_bar.dart';

// App relative file imports
import '../../providers/provider_user_profile.dart';
import '../../util/message_display/popup_dialogue.dart';
import '../../util/message_display/snackbar.dart';

//////////////////////////////////////////////////////////////////
// Stateful widget which manages state.
//////////////////////////////////////////////////////////////////
class ScreenSettings extends ConsumerStatefulWidget {
  const ScreenSettings({super.key});

  static const routeName = '/settings';

  @override
  ConsumerState<ScreenSettings> createState() => _ScreenSettingsState();
}

//////////////////////////////////////////////////////////////////
// The actual STATE which is managed by the above widget.
//////////////////////////////////////////////////////////////////
class _ScreenSettingsState extends ConsumerState<ScreenSettings> {
  late ProviderUserProfile _providerUserProfile;

  bool _isLoading = true;
  bool _autoMuck = false;

  ////////////////////////////////////////////////////////////////
  // Runs once when the widget is created
  ////////////////////////////////////////////////////////////////
  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    // Get providers
    _providerUserProfile = ref.read(providerUserProfile);

    // Get saved auto-muck setting
    final mucked = await DbGames.getMucked(FirebaseAuth.instance.currentUser!.uid);

    if (!mounted) return;

    setState(() {
      _autoMuck = mucked;
      _isLoading = false;
    });
  }

  ////////////////////////////////////////////////////////////////
  // Submits the current data to the _providerUserProfile
  ////////////////////////////////////////////////////////////////
  void _trySubmit() {
    // Unfocus from any controls that may have focus to disengage the keyboard
    FocusScope.of(context).unfocus();

    // Save the data to the provider
    _providerUserProfile.writeUserProfileToDb();

    Snackbar.show(SnackbarDisplayType.SB_SUCCESS, 'Save Successful', context);
    context.pop();
  }

  Future<void> _onAutoMuckChanged(bool isChecked) async {
    setState(() {
      _autoMuck = isChecked;
    });

    await DbGames.setMucked(isChecked);
  }

  //////////////////////////////////////////////////////////////////////////
  // Primary Flutter method which describes the layout and bindings.
  //////////////////////////////////////////////////////////////////////////
  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: WidgetPrimaryAppBar(title: const Text('Settings')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: WidgetPrimaryAppBar(title: Text('Settings')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SwitchListTile(
              value: _autoMuck,
              onChanged: _onAutoMuckChanged,
              title: Text(
                'Auto-Muck Losing Hands',
                style: Theme.of(context).textTheme.titleLarge!.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              subtitle: Text(
                'Automatically don\'t show losing hands.',
                style: Theme.of(context).textTheme.labelMedium!.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              activeThumbColor: Theme.of(context).colorScheme.tertiary,
              contentPadding: const EdgeInsets.only(left: 34, right: 22),
            ),
          ],
        ),
      ),
    );
  }
}
