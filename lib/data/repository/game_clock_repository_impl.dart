import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/game_clock.dart';
import '../../domain/repositories/game_clock_repository.dart';

class GameClockRepositoryImpl implements GameClockRepository {
  static const String _clockStorageKey = 'modul_a_game_clock';
  static const String _streakStorageKey = 'modul_a_play_streak';
  static const String _lastDateStorageKey = 'modul_a_last_played_date';

  final SharedPreferences _prefs;

  GameClockRepositoryImpl(this._prefs);

  @override
  Future<GameClock> getClock() async {
    final rawJson = _prefs.getString(_clockStorageKey);
    if (rawJson == null) return GameClock.initial();

    final map = jsonDecode(rawJson) as Map<String, dynamic>;
    return _fromMap(map);
  }

  @override
  Future<void> saveClock(GameClock clock) async {
    final map = _toMap(clock);
    final rawJson = jsonEncode(map);
    await _prefs.setString(_clockStorageKey, rawJson);
  }

  @override
  Future<int> getPlayStreak() async {
    return _prefs.getInt(_streakStorageKey) ?? 0;
  }

  @override
  Future<void> savePlayStreak({
    required int streak,
    required String lastPlayedDate,
  }) async {
    await _prefs.setInt(_streakStorageKey, streak);
    await _prefs.setString(_lastDateStorageKey, lastPlayedDate);
  }

  @override
  Future<String?> getLastPlayedDate() async {
    return _prefs.getString(_lastDateStorageKey);
  }

  Map<String, dynamic> _toMap(GameClock clock) {
    return {
      'currentHour': clock.currentHour,
    };
  }
  GameClock _fromMap(Map<String, dynamic> map) {
    return GameClock(
      currentHour: map['currentHour'] as int? ?? 0,
    );
  }
}