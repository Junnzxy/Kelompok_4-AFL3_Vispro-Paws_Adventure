import 'package:flutter/foundation.dart';

import '../models/achievement.dart';

/// Kontrak repository pencapaian pemain (FR-PCP-01..03).
abstract class AchievementRepository extends ChangeNotifier {
  List<Achievement> get achievements;

  bool isUnlocked(String achievementId);

  Achievement? findById(String achievementId);

  /// Menandai pencapaian terbuka pada [hour]. Mengembalikan `true` jika baru
  /// terbuka kali ini, atau `false` jika sudah terbuka sebelumnya.
  bool markUnlocked(String achievementId, int hour);
}
