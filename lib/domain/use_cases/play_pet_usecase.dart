import 'dart:async';

import '../models/pet_model.dart';
import '../repositories/game_clock_repository.dart';
import '../repositories/pet_repository.dart';
import '../rules_pet.dart';

typedef PlayExpeditionChecker = FutureOr<bool> Function(String petId);
typedef BolaOwnershipChecker = FutureOr<bool> Function();
typedef PlayCoinHandler = FutureOr<String?> Function({
  required int hour,
  required int amount,
  required String description,
});
typedef PlayAchievementHandler = FutureOr<void> Function(Pet updatedPet);

class PlayPetResult {
  const PlayPetResult.success({
    required this.pet,
    required this.coinsEarned,
  })  : isSuccess = true,
        errorMessage = null;

  const PlayPetResult.failure(this.errorMessage)
      : isSuccess = false,
        pet = null,
        coinsEarned = 0;

  final bool isSuccess;
  final Pet? pet;
  final int coinsEarned;
  final String? errorMessage;
}

class PlayPetUseCase {
  PlayPetUseCase({
    required PetRepository petRepository,
    required GameClockRepository clockRepository,
    PlayExpeditionChecker? isPetOnExpedition,
    BolaOwnershipChecker? hasBola,
    PlayCoinHandler? onCoinTransaction,
    PlayAchievementHandler? onPetPlayed,
  })  : _petRepository = petRepository,
        _clockRepository = clockRepository,
        _isPetOnExpedition = isPetOnExpedition,
        _hasBola = hasBola,
        _onCoinTransaction = onCoinTransaction,
        _onPetPlayed = onPetPlayed;

  final PetRepository _petRepository;
  final GameClockRepository _clockRepository;
  final PlayExpeditionChecker? _isPetOnExpedition;
  final BolaOwnershipChecker? _hasBola;
  final PlayCoinHandler? _onCoinTransaction;
  final PlayAchievementHandler? _onPetPlayed;

  Future<PlayPetResult> call({required String petId}) async {
    final pets = _petRepository.pets;
    final petIndex = pets.indexWhere((p) => p.id == petId);
    if (petIndex == -1) {
      return const PlayPetResult.failure('Peliharaan tidak ditemukan');
    }

    final pet = pets[petIndex];

    // FR-PET-02 & TW-10
    if (await (_isPetOnExpedition?.call(pet.id) ?? false)) {
      return const PlayPetResult.failure('Sedang berekspedisi');
    }
    if (pet.isSleeping) {
      return const PlayPetResult.failure('Sedang tidur');
    }

    // FR-PET-03
    if (pet.isSick) {
      return const PlayPetResult.failure('Sedang sakit');
    }
    if (pet.energy < PetRules.playMinEnergy) {
      return const PlayPetResult.failure('Terlalu lelah');
    }

    final ownsBola = await (_hasBola?.call() ?? false);
    final happinessGain = ownsBola
        ? PetRules.playHappinessGainWithBall
        : PetRules.playHappinessGain;

    final coinsEarned = switch (pet.stage) {
      PetStage.baby => PetRules.playCoinsBaby,
      PetStage.teen => PetRules.playCoinsTeen,
      PetStage.adult => PetRules.playCoinsAdult,
    };

    final updatedPet = pet.copyWith(
      happiness: pet.happiness + happinessGain,
      energy: pet.energy - PetRules.playEnergyCost,
      hunger: pet.hunger + PetRules.playHungerGain,
      cp: pet.cp + PetRules.carePointGain,
    );

    final txError = await _onCoinTransaction?.call(
      hour: _clockRepository.currentHour,
      amount: coinsEarned,
      description: 'Main',
    );
    if (txError != null) {
      return PlayPetResult.failure(txError);
    }

    final updatedPets = [...pets];
    updatedPets[petIndex] = updatedPet;
    await _petRepository.savePets(updatedPets);

    // TW-04: Play ke-3 berturut-turut pada pet yang sama tanpa waktu maju -> +10 koin.
    var totalCoinsEarned = coinsEarned;
    final samePet = _petRepository.lastPlayedPetId == pet.id;
    final nextStreak = samePet ? _petRepository.playStreakCount + 1 : 1;
    if (nextStreak >= PetRules.playStreakTarget) {
      final bonusError = await _onCoinTransaction?.call(
        hour: _clockRepository.currentHour,
        amount: PetRules.playStreakBonusCoins,
        description: 'Bonus Main Berturut-turut',
      );
      if (bonusError == null) {
        totalCoinsEarned += PetRules.playStreakBonusCoins;
      }
      await _petRepository.savePlayStreak(petId: pet.id, count: 0);
    } else {
      await _petRepository.savePlayStreak(petId: pet.id, count: nextStreak);
    }

    await _onPetPlayed?.call(updatedPet);

    return PlayPetResult.success(
      pet: updatedPet,
      coinsEarned: totalCoinsEarned,
    );
  }
}
