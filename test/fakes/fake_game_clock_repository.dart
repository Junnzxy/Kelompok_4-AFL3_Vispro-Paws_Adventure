import 'package:paws_adventure/domain/models/game_clock.dart';
import 'package:paws_adventure/domain/repositories/game_clock_repository.dart';

/// Jam palsu dengan nilai tetap yang bisa diatur test.
class FakeGameClockRepository extends GameClockRepository {
  FakeGameClockRepository([this._hour = 0]);

  int _hour;

  @override
  GameClock get clock => GameClock(currentHour: _hour);

  @override
  int get currentHour => _hour;

  @override
  int get currentDay => clock.currentDay;

  set currentHour(int value) {
    _hour = value;
    notifyListeners();
  }

  @override
  Future<void> saveClock(GameClock clock) async {
    _hour = clock.currentHour;
    notifyListeners();
  }
}
