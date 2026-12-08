import 'package:paws_adventure/domain/repositories/game_clock_repository.dart';

/// Jam palsu dengan nilai tetap yang bisa diatur test.
class FakeGameClockRepository extends GameClockRepository {
  FakeGameClockRepository([this._hour = 0]);

  int _hour;

  @override
  int get currentHour => _hour;

  set currentHour(int value) {
    _hour = value;
    notifyListeners();
  }
}
