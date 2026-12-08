import 'dart:async';

import '../models/pet_model.dart';
import '../repositories/game_clock_repository.dart';
import '../repositories/pet_repository.dart';
import '../rules_pet.dart';

enum FeedItem { biskuit, ikanBakar, obat, vitamin }

typedef FeedExpeditionChecker = FutureOr<bool> Function(String petId);
typedef ItemQuantityReader = FutureOr<int> Function(String itemId);
typedef ItemConsumer = FutureOr<String?> Function(String itemId);
typedef FeedAchievementHandler = FutureOr<void> Function({
  required Pet updatedPet,
  required bool wasSick,
  required bool usedObat,
});

class FeedPetResult {
  const FeedPetResult.success(this.pet)
      : isSuccess = true,
        errorMessage = null;

  const FeedPetResult.failure(this.errorMessage)
      : isSuccess = false,
        pet = null;

  final bool isSuccess;
  final Pet? pet;
  final String? errorMessage;
}


class FeedPetUseCase {
  FeedPetUseCase({
    required this.petRepository,
    required this.clockRepository,
    this.isPetOnExpedition,
    this.getItemCount,
    this.consumeItem,
    this.onPetFed,
  });

  final PetRepository petRepository;
  final GameClockRepository clockRepository;
  final FeedExpeditionChecker? isPetOnExpedition;
  final ItemQuantityReader? getItemCount;
  final ItemConsumer? consumeItem;
  final FeedAchievementHandler? onPetFed;

  Future<FeedPetResult> call({
    required String petId,
    required FeedItem item,
  }) async {
    final pets = petRepository.pets;
    final petIndex = pets.indexWhere((p) => p.id == petId);
    if (petIndex == -1) {
      return const FeedPetResult.failure('Peliharaan tidak ditemukan');
    }

    final pet = pets[petIndex];

    if (await _isOnExpedition(pet.id)) {
      return const FeedPetResult.failure('Sedang berekspedisi');
    }

    final itemId = _itemId(item);
    final stock = await _getStock(itemId);
    if (stock <= 0) {
      return const FeedPetResult.failure('Barang habis');
    }
    if (pet.isSick && item != FeedItem.obat) {
      return const FeedPetResult.failure('Sedang sakit, beri Obat dulu');
    }
    if (!pet.isSick && item == FeedItem.obat) {
      return const FeedPetResult.failure('Tidak sedang sakit');
    }
    if (_isFood(item) && pet.hunger < PetRules.feedFullHungerThreshold) {
      return const FeedPetResult.failure('Masih kenyang');
    }
    final currentDay = clockRepository.currentDay;
    if (item == FeedItem.vitamin && pet.lastVitaminDay == currentDay) {
      return const FeedPetResult.failure('Sudah minum vitamin hari ini');
    }


    if (consumeItem != null) {
      final consumeError = await consumeItem!(itemId);
      if (consumeError != null) {
        return FeedPetResult.failure(consumeError);
      }
    }

    final wasSick = pet.isSick;
    final updatedPet = _applyItemEffect(pet, item, currentDay);

    final updatedPets = List<Pet>.of(pets);
    updatedPets[petIndex] = updatedPet;
    await petRepository.savePets(updatedPets);

    if (onPetFed != null) {
      await onPetFed!(
        updatedPet: updatedPet,
        wasSick: wasSick,
        usedObat: item == FeedItem.obat,
      );
    }

    return FeedPetResult.success(updatedPet);
  }

  String _itemId(FeedItem item) {
    switch (item) {
      case FeedItem.biskuit:
        return 'biskuit';
      case FeedItem.ikanBakar:
        return 'ikan';
      case FeedItem.obat:
        return 'obat';
      case FeedItem.vitamin:
        return 'vitamin';
    }
  }

  bool _isFood(FeedItem item) {
    return item == FeedItem.biskuit || item == FeedItem.ikanBakar;
  }

  Future<bool> _isOnExpedition(String petId) async {
    if (isPetOnExpedition == null) return false;
    return await isPetOnExpedition!(petId);
  }

  Future<int> _getStock(String itemId) async {
    if (getItemCount == null) return 0;
    return await getItemCount!(itemId);
  }

  Pet _applyItemEffect(Pet pet, FeedItem item, int currentDay) {
    switch (item) {
      case FeedItem.biskuit:
        return pet.copyWith(
          hunger: pet.hunger - PetRules.biskuitHungerReduction,
          cp: pet.cp + PetRules.carePointGain,
        );
      case FeedItem.ikanBakar:
        return pet.copyWith(
          hunger: pet.hunger - PetRules.ikanBakarHungerReduction,
          cp: pet.cp + PetRules.carePointGain,
        );
      case FeedItem.obat:
        return pet.copyWith(
          hunger: pet.hunger - PetRules.obatHungerReduction,
          happiness: pet.happiness + PetRules.obatHappinessGain,
          cp: pet.cp + PetRules.carePointGain,
        );
      case FeedItem.vitamin:
        return pet.copyWith(
          energy: pet.energy + PetRules.vitaminEnergyGain,
          cp: pet.cp + PetRules.carePointGain,
          lastVitaminDay: currentDay,
        );
    }
  }
}
