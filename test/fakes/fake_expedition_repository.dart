import 'package:paws_adventure/domain/messages.dart';
import 'package:paws_adventure/domain/models/destination.dart';
import 'package:paws_adventure/domain/models/expedition.dart';
import 'package:paws_adventure/domain/models/pending_reward.dart';
import 'package:paws_adventure/domain/models/pet_model.dart';
import 'package:paws_adventure/domain/repositories/expedition_repository.dart';
import 'package:paws_adventure/domain/result.dart';

/// Repository ekspedisi palsu di memori untuk unit test (NFR-TST-01).
class FakeExpeditionRepository extends ExpeditionRepository {
  FakeExpeditionRepository({
    this.failFetch = false,
    this.failClaim = false,
    this.rewardCoins = 20,
    this.rewardItemId,
  });

  bool failFetch;
  bool failClaim;
  int rewardCoins;
  String? rewardItemId;

  int fetchCalls = 0;
  int claimCalls = 0;

  final List<Expedition> _active = [];
  final List<PendingReward> _pending = [];
  int _claimedCount = 0;

  static const defaultDestinations = [
    Destination(
      id: 'taman',
      name: 'Taman Kota',
      hours: 4,
      minEnergy: 40,
      energyCost: 30,
      minStage: PetStage.teen,
      coinMin: 10,
      coinMax: 25,
    ),
    Destination(
      id: 'hutan',
      name: 'Hutan Bambu',
      hours: 8,
      minEnergy: 60,
      energyCost: 50,
      minStage: PetStage.adult,
      coinMin: 30,
      coinMax: 60,
    ),
  ];

  @override
  List<Expedition> get activeExpeditions => List.unmodifiable(_active);

  @override
  List<PendingReward> get pendingRewards => List.unmodifiable(_pending);

  @override
  int get claimedCount => _claimedCount;

  @override
  bool isPetOnExpedition(String petId) => _active.any((e) => e.petId == petId);

  @override
  int? activeEndHourFor(String petId) {
    for (final e in _active) {
      if (e.petId == petId) return e.endHour;
    }
    return null;
  }

  @override
  Future<Result<List<Destination>>> fetchDestinations() async {
    fetchCalls++;
    if (failFetch) return const Result.err(Messages.expeditionUnavailable);
    return const Result.ok(defaultDestinations);
  }

  @override
  Future<Result<ExpeditionReward>> claimReward(String destinationId) async {
    claimCalls++;
    if (failClaim) return const Result.err(Messages.claimRewardFailed);
    return Result.ok(ExpeditionReward(coins: rewardCoins, itemId: rewardItemId));
  }

  @override
  Future<void> addExpedition(Expedition expedition) async {
    _active.add(expedition);
    notifyListeners();
  }

  @override
  Future<void> completeFinishedExpeditions(int currentHour) async {
    final finished = _active.where((e) => e.endHour <= currentHour).toList();
    if (finished.isEmpty) return;
    _active.removeWhere((e) => e.endHour <= currentHour);
    for (final exp in finished) {
      _pending.add(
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
  }

  @override
  Future<void> markRewardClaimed(String rewardId) async {
    final index = _pending.indexWhere((r) => r.id == rewardId);
    if (index == -1) return;
    _pending.removeAt(index);
    _claimedCount++;
    notifyListeners();
  }
}
