import 'package:flutter/foundation.dart';

import '../models/destination.dart';
import '../models/expedition.dart';
import '../models/pending_reward.dart';
import '../result.dart';

/// Kontrak repository ekspedisi (NFR-ARS-06).
abstract class ExpeditionRepository extends ChangeNotifier {
  List<Expedition> get activeExpeditions;
  List<PendingReward> get pendingRewards;
  int get claimedCount;

  bool isPetOnExpedition(String petId);
  int? activeEndHourFor(String petId);

  Future<Result<List<Destination>>> fetchDestinations();
  Future<Result<ExpeditionReward>> claimReward(String destinationId);

  Future<void> addExpedition(Expedition expedition);
  Future<void> completeFinishedExpeditions(int currentHour);
  Future<void> markRewardClaimed(String rewardId);
}
