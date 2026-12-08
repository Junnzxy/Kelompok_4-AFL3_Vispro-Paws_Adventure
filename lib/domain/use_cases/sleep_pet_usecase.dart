import 'dart:async';

import '../repositories/pet_repository.dart';
import '../rules_pet.dart';
import 'advance_time_usecase.dart';

class SleepPetResult {
  const SleepPetResult.success(this.advanceResult)
      : isSuccess = true,
        errorMessage = null;

  const SleepPetResult.failure(this.errorMessage)
      : isSuccess = false,
        advanceResult = null;

  final bool isSuccess;
  final String? errorMessage;
  final AdvanceTimeResult? advanceResult;
}


class SleepPetUseCase {
  SleepPetUseCase({
    required PetRepository petRepository,
    required AdvanceTimeUseCase advanceTimeUseCase,
    FutureOr<bool> Function(String petId)? isPetOnExpedition,
  })  : _petRepository = petRepository,
        _advanceTimeUseCase = advanceTimeUseCase,
        _isPetOnExpedition = isPetOnExpedition;

  final PetRepository _petRepository;
  final AdvanceTimeUseCase _advanceTimeUseCase;
  final FutureOr<bool> Function(String petId)? _isPetOnExpedition;

  Future<SleepPetResult> call({required String petId}) async {
    final pets = _petRepository.pets;
    final petIndex = pets.indexWhere((p) => p.id == petId);
    if (petIndex == -1) {
      return const SleepPetResult.failure('Peliharaan tidak ditemukan');
    }

    final pet = pets[petIndex];

    // FR-PET-02 & TW-10
    if (await (_isPetOnExpedition?.call(pet.id) ?? false)) {
      return const SleepPetResult.failure('Sedang berekspedisi');
    }
    if (pet.isSleeping) {
      return const SleepPetResult.failure('Sedang tidur');
    }

    // FR-PET-04
    if (pet.energy >= PetRules.sleepMaxAllowedEnergy) {
      return const SleepPetResult.failure('Belum mengantuk');
    }

    final updatedPets = [...pets];
    updatedPets[petIndex] = pet.copyWith(
      remainingSleepHours: PetRules.sleepDurationHours,
    );
    await _petRepository.savePets(updatedPets);

    final advanceResult = await _advanceTimeUseCase(
      hours: PetRules.sleepDurationHours,
    );

    return SleepPetResult.success(advanceResult);
  }
}
