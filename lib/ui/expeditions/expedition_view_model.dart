import 'package:flutter/foundation.dart';

import '../../domain/models/destination.dart';
import '../../domain/models/expedition.dart';
import '../../domain/models/pending_reward.dart';
import '../../domain/models/pet_model.dart';
import '../../domain/repositories/expedition_repository.dart';
import '../../domain/repositories/game_clock_repository.dart';
import '../../domain/repositories/pet_repository.dart';
import '../../domain/repositories/wallet_repository.dart';
import '../../domain/result.dart';
import '../../domain/use_cases/claim_reward_use_case.dart';
import '../../domain/use_cases/start_expedition_use_case.dart';

/// ViewModel layar Ekspedisi (UI-05, NFR-ARS-02, NFR-ARS-03).
class ExpeditionViewModel extends ChangeNotifier {
  ExpeditionViewModel({
    required ExpeditionRepository expeditionRepository,
    required PetRepository petRepository,
    required WalletRepository walletRepository,
    required GameClockRepository clockRepository,
    required StartExpeditionUseCase startExpeditionUseCase,
    required ClaimRewardUseCase claimRewardUseCase,
  })  : _expeditions = expeditionRepository,
        _pets = petRepository,
        _wallet = walletRepository,
        _clock = clockRepository,
        _startExpedition = startExpeditionUseCase,
        _claimReward = claimRewardUseCase {
    _expeditions.addListener(_onDependenciesChanged);
    _pets.addListener(_onDependenciesChanged);
    _wallet.addListener(_onDependenciesChanged);
    _clock.addListener(_onDependenciesChanged);
    _syncSelectedPet();
  }

  final ExpeditionRepository _expeditions;
  final PetRepository _pets;
  final WalletRepository _wallet;
  final GameClockRepository _clock;
  final StartExpeditionUseCase _startExpedition;
  final ClaimRewardUseCase _claimReward;

  List<Destination> _destinations = [];
  bool _isLoadingDestinations = false;
  String? _destinationsError;
  bool _hasLoadedOnce = false;
  bool _isDeparting = false;
  String? _selectedPetId;
  String? _message;
  final Set<String> _claimingRewardIds = {};

  List<Destination> get destinations => List.unmodifiable(_destinations);
  bool get isLoadingDestinations => _isLoadingDestinations;
  String? get destinationsError => _destinationsError;
  bool get isDeparting => _isDeparting;
  String? get message => _message;

  List<Pet> get pets => _pets.pets;
  String? get selectedPetId => _selectedPetId;
  List<Expedition> get activeExpeditions => _expeditions.activeExpeditions;
  List<PendingReward> get pendingRewards => _expeditions.pendingRewards;
  int get balance => _wallet.balance;
  int get currentHour => _clock.currentHour;

  bool isClaimingReward(String rewardId) =>
      _claimingRewardIds.contains(rewardId) ||
      _claimReward.isClaiming(rewardId);

  int remainingHours(Expedition expedition) =>
      expedition.remainingHours(_clock.currentHour);

  String stageLabel(PetStage stage) {
    switch (stage) {
      case PetStage.baby:
        return 'Bayi';
      case PetStage.teen:
        return 'Remaja';
      case PetStage.adult:
        return 'Dewasa';
    }
  }

  void selectPet(String petId) {
    _selectedPetId = petId;
    notifyListeners();
  }

  Future<void> loadDestinationsIfNeeded() async {
    if (_hasLoadedOnce) return;
    await loadDestinations();
  }

  Future<void> loadDestinations() async {
    if (_isLoadingDestinations) return;
    _isLoadingDestinations = true;
    _destinationsError = null;
    notifyListeners();

    final result = await _expeditions.fetchDestinations();
    switch (result) {
      case Ok(:final value):
        _destinations = value;
        _hasLoadedOnce = true;
      case Err(:final message):
        _destinationsError = message;
    }
    _isLoadingDestinations = false;
    notifyListeners();
  }

  Future<void> depart(Destination destination) async {
    final petId = _selectedPetId;
    if (_isDeparting || petId == null) return;

    _isDeparting = true;
    notifyListeners();

    final result = await _startExpedition.execute(
      petId: petId,
      destination: destination,
    );
    if (result case Err(:final message)) {
      _message = message;
    }
    _isDeparting = false;
    notifyListeners();
  }

  Future<void> claim(PendingReward reward) async {
    if (isClaimingReward(reward.id)) return;
    _claimingRewardIds.add(reward.id);
    notifyListeners();

    try {
      final result = await _claimReward.execute(reward);
      switch (result) {
        case Err(:final message):
          _message = message;
        case Ok(value: final outcome):
          if (outcome != null) {
            _message = _formatOutcomeMessage(outcome);
          }
      }
    } finally {
      _claimingRewardIds.remove(reward.id);
      notifyListeners();
    }
  }

  String _formatOutcomeMessage(ClaimRewardOutcome outcome) {
    final parts = ['+${outcome.coins} koin'];
    if (outcome.itemName != null) {
      parts.add(outcome.itemName!);
    } else if (outcome.bagFullCoins > 0) {
      parts.add('+${outcome.bagFullCoins} koin (tas penuh)');
    }
    return 'Hadiah diterima: ${parts.join(', ')}';
  }

  void clearMessage() {
    _message = null;
  }

  void _syncSelectedPet() {
    final currentPets = _pets.pets;
    if (currentPets.isEmpty) {
      _selectedPetId = null;
      return;
    }
    final stillExists = currentPets.any((p) => p.id == _selectedPetId);
    if (!stillExists) {
      _selectedPetId = _pets.selectedPet?.id ?? currentPets.first.id;
    }
  }

  void _onDependenciesChanged() {
    _syncSelectedPet();
    notifyListeners();
  }

  @override
  void dispose() {
    _expeditions.removeListener(_onDependenciesChanged);
    _pets.removeListener(_onDependenciesChanged);
    _wallet.removeListener(_onDependenciesChanged);
    _clock.removeListener(_onDependenciesChanged);
    super.dispose();
  }
}
