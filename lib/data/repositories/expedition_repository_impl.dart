import '../../domain/messages.dart';
import '../../domain/models/destination.dart';
import '../../domain/models/expedition.dart';
import '../../domain/models/pending_reward.dart';
import '../../domain/models/pet_model.dart';
import '../../domain/repositories/expedition_repository.dart';
import '../../domain/result.dart';
import '../services/expedition_service.dart';
import '../services/storage_service.dart';

/// Implementasi [ExpeditionRepository] dengan [ExpeditionService] dan [StorageService].
class ExpeditionRepositoryImpl extends ExpeditionRepository {
  ExpeditionRepositoryImpl(this._service, this._storage) {
    _load();
  }

  static const String _storageKey = 'expeditions_state';

  final ExpeditionService _service;
  final StorageService _storage;

  final List<Expedition> _activeExpeditions = [];
  final List<PendingReward> _pendingRewards = [];
  int _claimedCount = 0;

  @override
  List<Expedition> get activeExpeditions =>
      List.unmodifiable(_activeExpeditions);

  @override
  List<PendingReward> get pendingRewards => List.unmodifiable(_pendingRewards);

  @override
  int get claimedCount => _claimedCount;

  @override
  bool isPetOnExpedition(String petId) =>
      _activeExpeditions.any((e) => e.petId == petId);

  @override
  int? activeEndHourFor(String petId) {
    for (final expedition in _activeExpeditions) {
      if (expedition.petId == petId) return expedition.endHour;
    }
    return null;
  }

  @override
  Future<Result<List<Destination>>> fetchDestinations() async {
    try {
      final rawList = await _service.fetchDestinations();
      return Result.ok(rawList.map(_toDestination).toList());
    } catch (_) {
      return const Result.err(Messages.expeditionUnavailable);
    }
  }

  @override
  Future<Result<ExpeditionReward>> claimReward(String destinationId) async {
    try {
      final raw = await _service.claimReward(destinationId);
      return Result.ok(
        ExpeditionReward(
          coins: raw['coins'] as int,
          itemId: raw['item'] as String?,
        ),
      );
    } catch (_) {
      return const Result.err(Messages.claimRewardFailed);
    }
  }

  @override
  Future<void> addExpedition(Expedition expedition) async {
    _activeExpeditions.add(expedition);
    notifyListeners();
    await _persist();
  }

  @override
  Future<void> completeFinishedExpeditions(int currentHour) async {
    final finished = _activeExpeditions
        .where((e) => e.endHour <= currentHour)
        .toList();
    if (finished.isEmpty) return;

    _activeExpeditions.removeWhere((e) => e.endHour <= currentHour);
    for (final exp in finished) {
      _pendingRewards.add(
        PendingReward(
          id: exp.id,
          petId: exp.petId,
          petName: exp.petName,
          destinationId: exp.destinationId,
          destinationName: exp.destinationName,
          completedHour: exp.endHour,
        ),
      );
    }
    notifyListeners();
    await _persist();
  }

  @override
  Future<void> markRewardClaimed(String rewardId) async {
    final index = _pendingRewards.indexWhere((r) => r.id == rewardId);
    if (index == -1) return;
    _pendingRewards.removeAt(index);
    _claimedCount++;
    notifyListeners();
    await _persist();
  }

  Destination _toDestination(Map<String, dynamic> raw) {
    return Destination(
      id: raw['id'] as String,
      name: raw['name'] as String,
      hours: raw['hours'] as int,
      minEnergy: raw['minEnergy'] as int,
      energyCost: raw['energyCost'] as int,
      minStage: _parseStage(raw['minStage'] as String),
      coinMin: raw['coinMin'] as int,
      coinMax: raw['coinMax'] as int,
    );
  }

  PetStage _parseStage(String raw) {
    switch (raw) {
      case 'remaja':
        return PetStage.teen;
      case 'dewasa':
        return PetStage.adult;
      default:
        return PetStage.baby;
    }
  }

  void _load() {
    final json = _storage.readJson(_storageKey);
    if (json is! Map) return;
    final map = Map<String, dynamic>.from(json);

    final rawActive = map['active'];
    if (rawActive is List) {
      _activeExpeditions.addAll(
        rawActive
            .whereType<Map>()
            .map((e) => Expedition.fromJson(Map<String, dynamic>.from(e))),
      );
    }

    final rawPending = map['pending'];
    if (rawPending is List) {
      _pendingRewards.addAll(
        rawPending
            .whereType<Map>()
            .map((e) => PendingReward.fromJson(Map<String, dynamic>.from(e))),
      );
    }

    _claimedCount = map['claimedCount'] as int? ?? 0;
  }

  Future<void> _persist() {
    return _storage.writeJson(_storageKey, {
      'active': _activeExpeditions.map((e) => e.toJson()).toList(),
      'pending': _pendingRewards.map((r) => r.toJson()).toList(),
      'claimedCount': _claimedCount,
    });
  }
}
