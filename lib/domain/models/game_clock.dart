import '../rules_pet.dart';

class GameClock {
  final int currentHour;
  const GameClock({
    this.currentHour = PetRules.initialHour,
  });

  factory GameClock.initial() {
    return const GameClock(
      currentHour: PetRules.initialHour,
    );
  }
  int get currentDay => (currentHour ~/ PetRules.hoursPerDay) + 1;

  GameClock copyWith({
    int? currentHour,
  }) {
    return GameClock(
      currentHour: currentHour ?? this.currentHour,
    );
  }
}