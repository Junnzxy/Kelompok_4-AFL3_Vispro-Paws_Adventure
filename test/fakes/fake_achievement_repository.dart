import 'package:paws_adventure/domain/models/achievement.dart';
import 'package:paws_adventure/domain/repositories/achievement_repository.dart';
import 'package:paws_adventure/domain/rules_expedition.dart';

/// Repository pencapaian palsu di memori untuk unit test (NFR-TST-01).
class FakeAchievementRepository extends AchievementRepository {
  final Map<String, int> _unlockedHours = {};

  @override
  List<Achievement> get achievements => ExpeditionRules.defaultAchievements
      .map((a) => a.copyWith(unlockedHour: _unlockedHours[a.id]))
      .toList(growable: false);

  @override
  bool isUnlocked(String achievementId) =>
      _unlockedHours.containsKey(achievementId);

  @override
  Achievement? findById(String achievementId) {
    for (final a in ExpeditionRules.defaultAchievements) {
      if (a.id == achievementId) {
        return a.copyWith(unlockedHour: _unlockedHours[achievementId]);
      }
    }
    return null;
  }

  @override
  bool markUnlocked(String achievementId, int hour) {
    if (isUnlocked(achievementId)) return false;
    _unlockedHours[achievementId] = hour;
    notifyListeners();
    return true;
  }
}
