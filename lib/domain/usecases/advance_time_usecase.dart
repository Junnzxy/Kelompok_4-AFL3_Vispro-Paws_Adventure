import 'dart:async';

import '../models/game_clock.dart';
import '../models/pet_model.dart';
import '../repositories/game_clock_repository.dart';
import '../repositories/pet_repository.dart';
import '../rules_pet.dart';

class AdvanceTimeResult {
  const AdvanceTimeResult({
    required this.newHour,
    required this.pets,
    required this.runAwayMessages,
    required this.allowanceHours,
  });

  final int newHour;
  final List<Pet> pets;
  final List<String> runAwayMessages;
  final List<int> allowanceHours;
}

/// Memajukan waktu simulasi dan menjalankan seluruh urutan FR-WKT-02 tiap 1 jam.
class AdvanceTimeUseCase {
  AdvanceTimeUseCase({
    required PetRepository petRepository,
    required GameClockRepository clockRepository,
    FutureOr<bool> Function(String petId)? isPetOnExpedition,
    FutureOr<void> Function(int hour, int amount, String description)?
        onAllowance,
    FutureOr<void> Function(int hour)? onCheckFinishedExpeditions,
    FutureOr<void> Function(int hour, List<Pet> pets)? onEvaluateAchievements,
  })  : _petRepository = petRepository,
        _clockRepository = clockRepository,
        _isPetOnExpedition = isPetOnExpedition,
        _onAllowance = onAllowance,
        _onCheckFinishedExpeditions = onCheckFinishedExpeditions,
        _onEvaluateAchievements = onEvaluateAchievements;

  final PetRepository _petRepository;
  final GameClockRepository _clockRepository;
  final FutureOr<bool> Function(String petId)? _isPetOnExpedition;
  final FutureOr<void> Function(int hour, int amount, String description)?
      _onAllowance;
  final FutureOr<void> Function(int hour)? _onCheckFinishedExpeditions;
  final FutureOr<void> Function(int hour, List<Pet> pets)?
      _onEvaluateAchievements;

  Future<AdvanceTimeResult> call({int hours = 1}) async {
    if (hours <= 0) {
      return AdvanceTimeResult(
        newHour: _clockRepository.currentHour,
        pets: _petRepository.pets,
        runAwayMessages: const [],
        allowanceHours: const [],
      );
    }

    final runAwayMessages = <String>[];
    final allowanceHours = <int>[];

    for (var step = 0; step < hours; step++) {
      final nextHour = _clockRepository.currentHour + 1;
      final currentPets = _petRepository.pets;
      final survivingPets = <Pet>[];

      for (final pet in currentPets) {
        final onExpedition =
            await (_isPetOnExpedition?.call(pet.id) ?? false);

        final statUpdatedPet = _applyHourlyStats(pet, onExpedition);
        final sickUpdatedPet = _updateSickHours(statUpdatedPet, onExpedition);

        if (!onExpedition &&
            sickUpdatedPet.sickHours >= PetRules.maxSickHoursBeforeRunAway) {
          runAwayMessages.add('${sickUpdatedPet.name} kabur karena tidak dirawat');
        } else {
          survivingPets.add(sickUpdatedPet);
        }
      }

      await _clockRepository.saveClock(GameClock(currentHour: nextHour));
      await _petRepository.savePets(survivingPets);

      if (nextHour > 0 && nextHour % PetRules.hoursPerDay == 0) {
        allowanceHours.add(nextHour);
        await _onAllowance?.call(
          nextHour,
          PetRules.dailyAllowanceCoins,
          'Uang saku',
        );
      }

      await _onCheckFinishedExpeditions?.call(nextHour);
      await _onEvaluateAchievements?.call(nextHour, survivingPets);
    }

    return AdvanceTimeResult(
      newHour: _clockRepository.currentHour,
      pets: _petRepository.pets,
      runAwayMessages: List.unmodifiable(runAwayMessages),
      allowanceHours: List.unmodifiable(allowanceHours),
    );
  }

  Pet _applyHourlyStats(Pet pet, bool onExpedition) {
    if (onExpedition) {
      return pet.copyWith(
        hunger: pet.hunger + PetRules.expeditionHunger,
        age: pet.age + 1,
      );
    }

    if (pet.isSleeping) {
      return pet.copyWith(
        energy: pet.energy + PetRules.sleepEnergy,
        hunger: pet.hunger + PetRules.sleepHunger,
        age: pet.age + 1,
        remainingSleepHours: pet.remainingSleepHours - 1,
      );
    }

    return pet.copyWith(
      hunger: pet.hunger + PetRules.homeHunger,
      happiness: pet.happiness + PetRules.homeHappiness,
      energy: pet.energy + PetRules.homeEnergy,
      age: pet.age + 1,
    );
  }

  Pet _updateSickHours(Pet pet, bool onExpedition) {
    if (onExpedition) {
      return pet;
    }
    return pet.copyWith(
      sickHours: pet.isSick ? pet.sickHours + 1 : 0,
    );
  }
}
