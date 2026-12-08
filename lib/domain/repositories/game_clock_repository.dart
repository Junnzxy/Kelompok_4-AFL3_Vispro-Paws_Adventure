import 'package:flutter/foundation.dart';
import '../models/game_clock.dart';

abstract class GameClockRepository extends ChangeNotifier {
  GameClock get clock;
  int get currentHour;
  int get currentDay;
  Future<void> saveClock(GameClock clock);
}
