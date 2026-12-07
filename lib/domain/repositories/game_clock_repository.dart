import '../models/game_clock.dart';

abstract class GameClockRepository {
  Future<GameClock> getClock();
  Future<void> saveClock(GameClock clock);
  Future<int> getPlayStreak();
  Future<void> savePlayStreak({
    required int streak,
    required String lastPlayedDate,
  });
  Future<String?> getLastPlayedDate();
}