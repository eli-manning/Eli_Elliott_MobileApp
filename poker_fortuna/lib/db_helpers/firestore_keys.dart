// -----------------------------------------------------------------------
// Filename: firestore_keys.dart
// Original Author: Dan Grissom
// Creation Date: 5/22/2024
// Copyright: (c) 2024 CSC322
// Description: This file contains the Firestore keys used throughout the
//              app for consistency and ease of maintenance.

///////////////////////////////////////////////////////////////////////////
// FIRESTORE TOP-LEVEL COLLECTION NAMES
///////////////////////////////////////////////////////////////////////////
const String FS_COL_IC_USER_PROFILES = 'user_profiles';
const String FS_COL_GAMES = 'games';
const String FS_SUBCOL_ROUNDS = 'rounds';
const String FS_SUBCOL_PARTICIPANTS = 'participants';

///////////////////////////////////////////////////////////////////////////
// FIRESTORE MID-LEVEL COLLECTION/DOCUMENT NAMES/KEYS
///////////////////////////////////////////////////////////////////////////
const String FS_KEY_CREATED_AT = 'created_at';
const String FS_KEY_CREATED_BY = 'created_by';
const String FS_KEY_OWNER = 'owner';
const String FS_KEY_STATUS = 'status';
const String FS_KEY_ROUND_NUMBER = 'round_number';
const String FS_KEY_TABLE_CARDS = 'table_cards';
const String FS_KEY_PLAYERS = 'players';
const String FS_KEY_PLAYER_COUNT = 'player_count';
const String FS_KEY_PLAYER_ACTIVE = 'player_active';
const String FS_KEY_PLAYER_USER_ID = 'user_id';
const String FS_KEY_PLAYER_DISPLAY_NAME = 'display_name';
const String FS_KEY_PLAYER_CARDS = 'cards';
const String FS_KEY_ROLE = 'role';
const String FS_KEY_CARD_REVEALED = 'revealed';
const String FS_KEY_ROUND_STAGE = 'stage';
const String FS_KEY_DEALER_INDEX = 'dealer_index';
const String FS_KEY_SMALL_BLIND_INDEX = 'small_blind_index';
const String FS_KEY_BIG_BLIND_INDEX = 'big_blind_index';
const String FS_KEY_GAME_NAME = 'name';
const String FS_KEY_GAME_MIN_BUY_IN = 'min_buy_in';
const String FS_KEY_GAME_MAX_PLAYERS = 'max_players';
const String FS_KEY_GAME_SMALL_BLIND_AMOUNT = 'small_blind_amount';
const String FS_KEY_GAME_BIG_BLIND_AMOUNT = 'big_blind_amount';
const String FS_KEY_GAME_ALLOW_REBUYS = 'allow_rebuys';
const String FS_KEY_GAME_NOTES = 'notes';
const String FS_KEY_CHIPS = 'chips';
const String FS_KEY_TURN_INDEX = 'turn_index';
const String FS_KEY_HAS_FOLDED = 'has_folded';
const String FS_KEY_TURNS_LEFT = "turns_left";
const String FS_KEY_GAME_POT_AMOUNT = 'pot_amount';
const String FS_KEY_BET_AMOUNT = 'bet_amount';
const String FS_KEY_AVATAR_SEED = 'avatar_seed';

const String FS_KEY_HIGHEST_BET_AMOUNT = 'highest_bet_amount';
const String FS_KEY_AUTO_MUCK = 'auto_muck';
const String FS_KEY_SHOWDOWN_RESULTS = 'showdown_results';
