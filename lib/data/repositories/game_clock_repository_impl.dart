import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/game_clock.dart';
import '../../domain/repositories/game_clock_repository.dart';
import '../../domain/rules_pet.dart';

class GameClockRepositoryImpl extends GameClockRepository {
  static const String _clockStorageKey = 'modul_a_game_clock';

  final SharedPreferences _prefs;
  GameClock _clock;

  GameClockRepositoryImpl(this._prefs) : _clock = _loadInitial(_prefs);

  static GameClock _loadInitial(SharedPreferences prefs) {
    final rawJson = prefs.getString(_clockStorageKey);
    if (rawJson == null) return GameClock.initial();

    final decoded = jsonDecode(rawJson);
    if (decoded is Map<String, dynamic>) {
      return _fromMap(decoded);
    }
    if (decoded is Map) {
      return _fromMap(Map<String, dynamic>.from(decoded));
    }
    return GameClock.initial();
  }

  @override
  GameClock get clock => _clock;

  @override
  int get currentHour => _clock.currentHour;

  @override
  int get currentDay => _clock.currentDay;

  @override
  Future<void> saveClock(GameClock clock) async {
    _clock = clock;
    notifyListeners();
    await _prefs.setString(_clockStorageKey, jsonEncode(_toMap(clock)));
  }

  static Map<String, dynamic> _toMap(GameClock clock) {
    return {
      'currentHour': clock.currentHour,
    };
  }

  static GameClock _fromMap(Map<String, dynamic> map) {
    return GameClock(
      currentHour: map['currentHour'] as int? ?? PetRules.initialHour,
    );
  }
}
