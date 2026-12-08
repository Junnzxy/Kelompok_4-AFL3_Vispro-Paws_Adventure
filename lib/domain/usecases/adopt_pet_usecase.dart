import 'dart:async';

import '../models/pet_model.dart';
import '../repositories/game_clock_repository.dart';
import '../repositories/pet_repository.dart';
import '../rules_pet.dart';

typedef BalanceReader = FutureOr<int> Function();
typedef AdoptCoinHandler = FutureOr<String?> Function({
  required int hour,
  required int amount,
  required String description,
});
typedef AdoptedAchievementHandler = FutureOr<void> Function(int totalPets);

class AdoptPetResult {
  const AdoptPetResult.success(this.pet)
      : isSuccess = true,
        errorMessage = null;

  const AdoptPetResult.failure(this.errorMessage)
      : isSuccess = false,
        pet = null;

  final bool isSuccess;
  final Pet? pet;
  final String? errorMessage;
}

///FR-PET-01, FR-PET-07, FR-PET-08,
/// FR-TKO-05, dan FR-PCP-02.
class AdoptPetUseCase {
  AdoptPetUseCase({
    required PetRepository petRepository,
    required GameClockRepository clockRepository,
    BalanceReader? getBalance,
    AdoptCoinHandler? onCoinTransaction,
    AdoptedAchievementHandler? onPetAdopted,
  })  : _petRepository = petRepository,
        _clockRepository = clockRepository,
        _getBalance = getBalance,
        _onCoinTransaction = onCoinTransaction,
        _onPetAdopted = onPetAdopted;

  final PetRepository _petRepository;
  final GameClockRepository _clockRepository;
  final BalanceReader? _getBalance;
  final AdoptCoinHandler? _onCoinTransaction;
  final AdoptedAchievementHandler? _onPetAdopted;

  Future<AdoptPetResult> call({
    required String id,
    required String name,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.length < PetRules.minPetNameLength ||
        trimmedName.length > PetRules.maxPetNameLength) {
      return const AdoptPetResult.failure(
        'Nama peliharaan harus 1–12 karakter',
      );
    }

    final pets = _petRepository.pets;

    final isDuplicate = pets.any(
      (p) => p.name.toLowerCase() == trimmedName.toLowerCase(),
    );
    if (isDuplicate) {
      return const AdoptPetResult.failure('Nama peliharaan sudah digunakan');
    }

    if (pets.length >= PetRules.maxPets) {
      return const AdoptPetResult.failure('Maksimal 3 peliharaan');
    }

    final isFreeAdoption = pets.isEmpty;
    if (!isFreeAdoption) {
      final hasTeenOrAdult = pets.any((p) => p.stage != PetStage.baby);
      if (!hasTeenOrAdult) {
        return const AdoptPetResult.failure('Butuh peliharaan Remaja');
      }

      final balance = await (_getBalance?.call() ?? 0);
      if (balance < PetRules.adoptCost) {
        return const AdoptPetResult.failure('Koin tidak cukup');
      }

      final txError = await _onCoinTransaction?.call(
        hour: _clockRepository.currentHour,
        amount: -PetRules.adoptCost,
        description: 'Adopsi $trimmedName',
      );
      if (txError != null) {
        return AdoptPetResult.failure(txError);
      }
    }

    final newPet = Pet.initial(id: id, name: trimmedName);
    final updatedPets = [...pets, newPet];
    await _petRepository.savePets(updatedPets);

    if (isFreeAdoption) {
      await _petRepository.saveSelectedPetId(newPet.id);
    }

    await _onPetAdopted?.call(updatedPets.length);

    return AdoptPetResult.success(newPet);
  }
}
