import 'package:flutter/foundation.dart';

abstract class GameClockRepository extends ChangeNotifier {
  int get currentHour;
}
