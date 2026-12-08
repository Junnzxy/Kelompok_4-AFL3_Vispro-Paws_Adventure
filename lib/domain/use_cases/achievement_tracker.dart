import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../messages.dart';
import '../models/achievement.dart';
import '../models/pet_model.dart';
import '../repositories/achievement_repository.dart';
import '../repositories/expedition_repository.dart';
import '../repositories/game_clock_repository.dart';
import '../repositories/pet_repository.dart';
import '../repositories/wallet_repository.dart';
import '../rules_expedition.dart';

/// Mengevaluasi dan membuka 6 pencapaian lintas modul (FR-PCP-01..03).
class AchievementTracker extends ChangeNotifier {
  AchievementTracker({
    required AchievementRepository achievementRepository,
    required PetRepository petRepository,
    required WalletRepository walletRepository,
    required ExpeditionRepository expeditionRepository,
    required GameClockRepository clockRepository,
  })  : _achievements = achievementRepository,
        _pets = petRepository,
        _wallet = walletRepository,
        _expeditions = expeditionRepository,
        _clock = clockRepository {
    _pets.addListener(_onPetsChanged);
    _wallet.addListener(_onWalletChanged);
    _expeditions.addListener(_onExpeditionsChanged);
  }

  final AchievementRepository _achievements;
  final PetRepository _pets;
  final WalletRepository _wallet;
  final ExpeditionRepository _expeditions;
  final GameClockRepository _clock;

  final Queue<Achievement> _bannerQueue = Queue<Achievement>();

  Achievement? get currentBanner =>
      _bannerQueue.isEmpty ? null : _bannerQueue.first;

  void dismissCurrentBanner() {
    if (_bannerQueue.isEmpty) return;
    _bannerQueue.removeFirst();
    notifyListeners();
  }

  /// Dipanggil dari callback [FeedPetUseCase.onPetFed].
  void onPetFed({
    required Pet updatedPet,
    required bool wasSick,
    required bool usedObat,
  }) {
    final hour = _clock.currentHour;
    _unlock(ExpeditionRules.sahabatPertamaId, hour);
    if (wasSick && usedObat && !updatedPet.isSick) {
      _unlock(ExpeditionRules.dokterHewanId, hour);
    }
    if (updatedPet.stage == PetStage.adult) {
      _unlock(ExpeditionRules.tumbuhDewasaId, hour);
    }
  }

  /// Dipanggil dari callback [AdoptPetUseCase.onPetAdopted].
  void onPetAdopted(int totalPets) {
    if (totalPets >= ExpeditionRules.bigFamilyTargetPets) {
      _unlock(ExpeditionRules.keluargaBesarId, _clock.currentHour);
    }
  }

  /// Dipanggil dari callback [AdvanceTimeUseCase.onEvaluateAchievements].
  void evaluateOnTimeAdvance(int hour, List<Pet> pets) {
    if (pets.length >= ExpeditionRules.bigFamilyTargetPets) {
      _unlock(ExpeditionRules.keluargaBesarId, hour);
    }
    if (pets.any((p) => p.stage == PetStage.adult)) {
      _unlock(ExpeditionRules.tumbuhDewasaId, hour);
    }
    if (_wallet.balance >= ExpeditionRules.tycoonTargetBalance) {
      _unlock(ExpeditionRules.juraganId, hour);
    }
  }

  void _onPetsChanged() {
    final hour = _clock.currentHour;
    final pets = _pets.pets;
    if (pets.length >= ExpeditionRules.bigFamilyTargetPets) {
      _unlock(ExpeditionRules.keluargaBesarId, hour);
    }
    if (pets.any((p) => p.stage == PetStage.adult)) {
      _unlock(ExpeditionRules.tumbuhDewasaId, hour);
    }
  }

  void _onWalletChanged() {
    if (_wallet.balance >= ExpeditionRules.tycoonTargetBalance) {
      _unlock(ExpeditionRules.juraganId, _clock.currentHour);
    }
  }

  void _onExpeditionsChanged() {
    if (_expeditions.claimedCount >= ExpeditionRules.explorerTargetClaims) {
      _unlock(ExpeditionRules.penjelajahId, _clock.currentHour);
    }
  }

  void _unlock(String achievementId, int hour) {
    final achievement = _achievements.findById(achievementId);
    if (achievement == null || achievement.isUnlocked) return;

    // Tandai terbuka SEBELUM menambah transaksi agar listener tidak berulang.
    final newlyUnlocked = _achievements.markUnlocked(achievementId, hour);
    if (!newlyUnlocked) return;

    final unlocked = achievement.copyWith(unlockedHour: hour);
    _bannerQueue.add(unlocked);
    notifyListeners();

    _wallet.addTransaction(
      hour: hour,
      amount: unlocked.rewardCoins,
      description: Messages.achievementDescription(unlocked.title),
    );
  }

  @override
  void dispose() {
    _pets.removeListener(_onPetsChanged);
    _wallet.removeListener(_onWalletChanged);
    _expeditions.removeListener(_onExpeditionsChanged);
    super.dispose();
  }
}
