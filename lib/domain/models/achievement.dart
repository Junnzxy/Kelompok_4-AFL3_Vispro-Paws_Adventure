/// Model pencapaian pemain (FR-PCP-01..03).
class Achievement {
  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.rewardCoins,
    this.unlockedHour,
  });

  final String id;
  final String title;
  final String description;
  final int rewardCoins;
  final int? unlockedHour;

  bool get isUnlocked => unlockedHour != null;

  Achievement copyWith({
    String? id,
    String? title,
    String? description,
    int? rewardCoins,
    int? unlockedHour,
  }) {
    return Achievement(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      rewardCoins: rewardCoins ?? this.rewardCoins,
      unlockedHour: unlockedHour ?? this.unlockedHour,
    );
  }
}
