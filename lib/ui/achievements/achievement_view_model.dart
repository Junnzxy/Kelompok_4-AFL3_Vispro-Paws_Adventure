import 'package:flutter/foundation.dart';

import '../../domain/models/achievement.dart';
import '../../domain/repositories/achievement_repository.dart';
import '../../domain/repositories/game_clock_repository.dart';
import '../../domain/repositories/wallet_repository.dart';
import '../../domain/use_cases/achievement_tracker.dart';

/// ViewModel layar Pencapaian (UI-06) dan banner global (UI-07).
class AchievementViewModel extends ChangeNotifier {
  AchievementViewModel({
    required AchievementRepository achievementRepository,
    required AchievementTracker achievementTracker,
    required WalletRepository walletRepository,
    required GameClockRepository clockRepository,
  })  : _achievements = achievementRepository,
        _tracker = achievementTracker,
        _wallet = walletRepository,
        _clock = clockRepository {
    _achievements.addListener(notifyListeners);
    _tracker.addListener(notifyListeners);
    _wallet.addListener(notifyListeners);
    _clock.addListener(notifyListeners);
  }

  final AchievementRepository _achievements;
  final AchievementTracker _tracker;
  final WalletRepository _wallet;
  final GameClockRepository _clock;

  List<Achievement> get achievements => _achievements.achievements;
  int get unlockedCount => achievements.where((a) => a.isUnlocked).length;
  int get totalCount => achievements.length;

  Achievement? get currentBanner => _tracker.currentBanner;
  int get balance => _wallet.balance;
  int get currentHour => _clock.currentHour;

  void dismissBanner() {
    _tracker.dismissCurrentBanner();
  }

  @override
  void dispose() {
    _achievements.removeListener(notifyListeners);
    _tracker.removeListener(notifyListeners);
    _wallet.removeListener(notifyListeners);
    _clock.removeListener(notifyListeners);
    super.dispose();
  }
}
