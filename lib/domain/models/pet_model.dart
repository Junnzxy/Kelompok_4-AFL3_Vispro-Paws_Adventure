import '../rules_pet.dart';

class Pet {
  Pet({
    required this.id,
    required this.name,
    required int hunger,
    required int happiness,
    required int energy,
    this.age = 0,
    this.cp = 0,
    this.sickHours = 0,
    this.remainingSleepHours = 0,
    this.lastVitaminDay,
  })  : hunger = _clampStat(hunger),
        happiness = _clampStat(happiness),
        energy = _clampStat(energy);

  factory Pet.initial({
    required String id,
    required String name,
  }) {
    return Pet(
      id: id,
      name: name,
      hunger: PetRules.initialHunger,
      happiness: PetRules.initialHappiness,
      energy: PetRules.initialEnergy,
    );
  }

  final String id;
  final String name;
  final int hunger;
  final int happiness;
  final int energy;
  final int age;
  final int cp;
  final int sickHours;
  final int remainingSleepHours;
  final int? lastVitaminDay;

  bool get isSleeping => remainingSleepHours > 0;
  bool get isSick => sickHours > 0;

  Pet copyWith({
    String? id,
    String? name,
    int? hunger,
    int? happiness,
    int? energy,
    int? age,
    int? cp,
    int? sickHours,
    int? remainingSleepHours,
    int? lastVitaminDay,
  }) {
    return Pet(
      id: id ?? this.id,
      name: name ?? this.name,
      hunger: hunger ?? this.hunger,
      happiness: happiness ?? this.happiness,
      energy: energy ?? this.energy,
      age: age ?? this.age,
      cp: cp ?? this.cp,
      sickHours: sickHours ?? this.sickHours,
      remainingSleepHours: remainingSleepHours ?? this.remainingSleepHours,
      lastVitaminDay: lastVitaminDay ?? this.lastVitaminDay,
    );
  }

  static int _clampStat(int value) {
    if (value < PetRules.minStat) return PetRules.minStat;
    if (value > PetRules.maxStat) return PetRules.maxStat;
    return value;
  }
}