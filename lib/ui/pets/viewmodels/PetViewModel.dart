import 'package:flutter/foundation.dart';

import '../../../domain/models/pet_model.dart';
import '../../../domain/repositories/game_clock_repository.dart';
import '../../../domain/repositories/pet_repository.dart';
import '../../../domain/rules_pet.dart';
import '../../../domain/use_cases/adopt_pet_usecase.dart';
import '../../../domain/use_cases/advance_time_usecase.dart';
import '../../../domain/use_cases/feed_pet_usecase.dart';
import '../../../domain/use_cases/play_pet_usecase.dart';
import '../../../domain/use_cases/sleep_pet_usecase.dart';

class FeedOption {
  const FeedOption({
    required this.itemId,
    required this.name,
    required this.effect,
    required this.stock,
  });

  final String itemId;
  final String name;
  final String effect;
  final int stock;
}

class PetViewModel extends ChangeNotifier {
  PetViewModel({
    required this.petRepository,
    required this.clockRepository,
    required this.adoptPetUseCase,
    required this.feedPetUseCase,
    required this.playPetUseCase,
    required this.sleepPetUseCase,
    required this.advanceTimeUseCase,
    Listenable? walletRepository,
    Listenable? inventoryRepository,
    Listenable? expeditionRepository,
    this.getBalance,
    this.getItemCount,
    this.getExpeditionEndHour,
    this.generatePetId,
  })  : _walletListenable = walletRepository,
        _inventoryListenable = inventoryRepository,
        _expeditionListenable = expeditionRepository {
    petRepository.addListener(_onRepositoryChanged);
    clockRepository.addListener(_onRepositoryChanged);
    _walletListenable?.addListener(_onRepositoryChanged);
    _inventoryListenable?.addListener(_onRepositoryChanged);
    _expeditionListenable?.addListener(_onRepositoryChanged);
  }

  final PetRepository petRepository;
  final GameClockRepository clockRepository;
  final AdoptPetUseCase adoptPetUseCase;
  final FeedPetUseCase feedPetUseCase;
  final PlayPetUseCase playPetUseCase;
  final SleepPetUseCase sleepPetUseCase;
  final AdvanceTimeUseCase advanceTimeUseCase;
  final Listenable? _walletListenable;
  final Listenable? _inventoryListenable;
  final Listenable? _expeditionListenable;

  final int Function()? getBalance;
  final int Function(String itemId)? getItemCount;
  final int? Function(String petId)? getExpeditionEndHour;
  final String Function()? generatePetId;

  String? _snackBarMessage;
  bool _isBusy = false;

  List<Pet> get pets => petRepository.pets;
  Pet? get selectedPet => petRepository.selectedPet;
  bool get needsFirstPet => pets.isEmpty;
  int get balance => getBalance?.call() ?? 0;
  int get currentHour => clockRepository.currentHour;
  int get currentDay => clockRepository.currentDay;
  String? get snackBarMessage => _snackBarMessage;
  bool get isBusy => _isBusy;

  List<FeedOption> get feedOptions {
    return [
      FeedOption(
        itemId: 'biskuit',
        name: 'Biskuit',
        effect: 'Lapar -${PetRules.biskuitHungerReduction}',
        stock: _stockOf('biskuit'),
      ),
      FeedOption(
        itemId: 'ikan',
        name: 'Ikan Bakar',
        effect: 'Lapar -${PetRules.ikanBakarHungerReduction}',
        stock: _stockOf('ikan'),
      ),
      FeedOption(
        itemId: 'obat',
        name: 'Obat',
        effect:
            'Lapar -${PetRules.obatHungerReduction}, Senang +${PetRules.obatHappinessGain}',
        stock: _stockOf('obat'),
      ),
      FeedOption(
        itemId: 'vitamin',
        name: 'Vitamin',
        effect: 'Energi +${PetRules.vitaminEnergyGain} (1x/hari)',
        stock: _stockOf('vitamin'),
      ),
    ];
  }

  String statusLabel(Pet pet) {
    switch (pet.status) {
      case PetStatus.sakit:
        return 'Sakit';
      case PetStatus.lapar:
        return 'Lapar';
      case PetStatus.lelah:
        return 'Lelah';
      case PetStatus.sehat:
        return 'Sehat';
    }
  }

  String stageLabel(Pet pet) {
    switch (pet.stage) {
      case PetStage.baby:
        return 'Bayi';
      case PetStage.teen:
        return 'Remaja';
      case PetStage.adult:
        return 'Dewasa';
    }
  }

  String activityLabel(Pet pet) {
    final endHour = getExpeditionEndHour?.call(pet.id);
    if (endHour != null) {
      return 'Sedang ekspedisi sampai Jam $endHour';
    }
    if (pet.isSleeping) {
      return 'Sedang tidur';
    }
    return 'Di rumah';
  }

  void clearMessage() {
    _snackBarMessage = null;
  }

  Future<void> selectPet(String petId) async {
    await petRepository.saveSelectedPetId(petId);
  }

  Future<bool> adoptPet(String name) async {
    if (_isBusy) return false;
    _setBusy(true);
    try {
      final id = generatePetId?.call() ??
          DateTime.now().microsecondsSinceEpoch.toString();
      final result = await adoptPetUseCase(id: id, name: name);
      if (!result.isSuccess) {
        _setMessage(result.errorMessage);
        return false;
      }
      return true;
    } finally {
      _setBusy(false);
    }
  }

  Future<bool> feedSelectedPet(String itemId) async {
    final pet = selectedPet;
    final feedItem = _parseFeedItem(itemId);
    if (pet == null || feedItem == null || _isBusy) return false;

    _setBusy(true);
    try {
      final result = await feedPetUseCase(petId: pet.id, item: feedItem);
      if (!result.isSuccess) {
        _setMessage(result.errorMessage);
        return false;
      }
      return true;
    } finally {
      _setBusy(false);
    }
  }

  Future<bool> playWithSelectedPet() async {
    final pet = selectedPet;
    if (pet == null || _isBusy) return false;

    _setBusy(true);
    try {
      final result = await playPetUseCase(petId: pet.id);
      if (!result.isSuccess) {
        _setMessage(result.errorMessage);
        return false;
      }
      return true;
    } finally {
      _setBusy(false);
    }
  }

  Future<bool> sleepSelectedPet() async {
    final pet = selectedPet;
    if (pet == null || _isBusy) return false;

    _setBusy(true);
    try {
      final result = await sleepPetUseCase(petId: pet.id);
      if (!result.isSuccess) {
        _setMessage(result.errorMessage);
        return false;
      }
      _showRunAwayIfAny(result.advanceResult?.runAwayMessages ?? const []);
      return true;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> skipOneHour() async {
    if (_isBusy) return;
    _setBusy(true);
    try {
      final result = await advanceTimeUseCase(hours: 1);
      _showRunAwayIfAny(result.runAwayMessages);
    } finally {
      _setBusy(false);
    }
  }

  int _stockOf(String itemId) {
    if (getItemCount == null) return 0;
    return getItemCount!(itemId);
  }

  FeedItem? _parseFeedItem(String itemId) {
    switch (itemId) {
      case 'biskuit':
        return FeedItem.biskuit;
      case 'ikan':
        return FeedItem.ikanBakar;
      case 'obat':
        return FeedItem.obat;
      case 'vitamin':
        return FeedItem.vitamin;
      default:
        return null;
    }
  }

  void _showRunAwayIfAny(List<String> messages) {
    if (messages.isEmpty) return;
    _setMessage(messages.join('\n'));
  }

  void _setMessage(String? message) {
    _snackBarMessage = message;
    notifyListeners();
  }

  void _setBusy(bool value) {
    _isBusy = value;
    notifyListeners();
  }

  void _onRepositoryChanged() {
    notifyListeners();
  }

  @override
  void dispose() {
    petRepository.removeListener(_onRepositoryChanged);
    clockRepository.removeListener(_onRepositoryChanged);
    _walletListenable?.removeListener(_onRepositoryChanged);
    _inventoryListenable?.removeListener(_onRepositoryChanged);
    _expeditionListenable?.removeListener(_onRepositoryChanged);
    super.dispose();
  }
}
