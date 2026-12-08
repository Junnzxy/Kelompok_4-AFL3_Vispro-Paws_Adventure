import 'dart:async';

import '../../domain/models/achievement.dart';
import '../../domain/repositories/achievement_repository.dart';
import '../../domain/rules_expedition.dart';
import '../services/storage_service.dart';

/// Implementasi [AchievementRepository] dengan persistensi [StorageService].
class AchievementRepositoryImpl extends AchievementRepository {
  AchievementRepositoryImpl(this._storage) {
    _load();
  }

  static const String _storageKey = 'achievements_unlocked';

  final StorageService _storage;
  final Map<String, int> _unlockedHours = {};

  @override
  List<Achievement> get achievements {
    return ExpeditionRules.defaultAchievements
        .map((a) => a.copyWith(unlockedHour: _unlockedHours[a.id]))
        .toList(growable: false);
  }

  @override
  bool isUnlocked(String achievementId) =>
      _unlockedHours.containsKey(achievementId);

  @override
  Achievement? findById(String achievementId) {
    for (final achievement in ExpeditionRules.defaultAchievements) {
      if (achievement.id == achievementId) {
        return achievement.copyWith(unlockedHour: _unlockedHours[achievementId]);
      }
    }
    return null;
  }

  @override
  bool markUnlocked(String achievementId, int hour) {
    if (isUnlocked(achievementId)) return false;
    final exists = ExpeditionRules.defaultAchievements
        .any((a) => a.id == achievementId);
    if (!exists) return false;

    _unlockedHours[achievementId] = hour;
    unawaited(_storage.writeJson(_storageKey, _unlockedHours));
    notifyListeners();
    return true;
  }

  void _load() {
    final json = _storage.readJson(_storageKey);
    if (json is! Map) return;
    json.forEach((key, value) {
      if (key is String && value is int) {
        _unlockedHours[key] = value;
      }
    });
  }
}
