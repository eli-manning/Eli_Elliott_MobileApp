import 'package:csc322_starter_app/models/user_profile.dart';
import 'package:csc322_starter_app/providers/provider_user_profile.dart';
import 'package:flutter_riverpod/legacy.dart';

class GamePlayers extends StateNotifier<List<ProviderUserProfile>> {
  GamePlayers() : super([]);

  void addPlayer(ProviderUserProfile user) {
    state = [...state, user];
  }

  void removePlayer(ProviderUserProfile user) {
    state = state.where((c) => c != user).toList();
  }
  
}

final gamePlayersProvider = StateNotifierProvider<GamePlayers, List<ProviderUserProfile>>(
  (ref) => GamePlayers(),
);
