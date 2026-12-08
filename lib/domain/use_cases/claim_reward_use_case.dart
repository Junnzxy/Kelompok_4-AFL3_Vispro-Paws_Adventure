import '../messages.dart';
import '../models/pending_reward.dart';
import '../repositories/expedition_repository.dart';
import '../repositories/game_clock_repository.dart';
import '../repositories/inventory_repository.dart';
import '../repositories/wallet_repository.dart';
import '../result.dart';
import '../rules.dart';

/// Ringkasan hadiah yang berhasil diklaim untuk ditampilkan di UI.
class ClaimRewardOutcome {
  const ClaimRewardOutcome({
    required this.coins,
    this.itemName,
    this.bagFullCoins = 0,
  });

  final int coins;
  final String? itemName;
  final int bagFullCoins;
}

/// Mengklaim hadiah ekspedisi yang sudah selesai (FR-EKS-05).
class ClaimRewardUseCase {
  ClaimRewardUseCase({
    required ExpeditionRepository expeditionRepository,
    required WalletRepository walletRepository,
    required InventoryRepository inventoryRepository,
    required GameClockRepository clockRepository,
  })  : _expeditions = expeditionRepository,
        _wallet = walletRepository,
        _inventory = inventoryRepository,
        _clock = clockRepository;

  final ExpeditionRepository _expeditions;
  final WalletRepository _wallet;
  final InventoryRepository _inventory;
  final GameClockRepository _clock;

  /// Penanda proses per hadiah agar klaim ganda tidak terjadi.
  final Set<String> _inProgressRewardIds = {};

  bool isClaiming(String rewardId) => _inProgressRewardIds.contains(rewardId);

  Future<Result<ClaimRewardOutcome?>> execute(PendingReward reward) async {
    if (_inProgressRewardIds.contains(reward.id)) {
      return const Result.ok(null);
    }
    final stillPending = _expeditions.pendingRewards.any(
      (r) => r.id == reward.id,
    );
    if (!stillPending) {
      return const Result.ok(null);
    }

    _inProgressRewardIds.add(reward.id);
    try {
      final result = await _expeditions.claimReward(reward.destinationId);
      if (result case Err(:final message)) {
        return Result.err(message);
      }

      final claimed = (result as Ok<ExpeditionReward>).value;
      final hour = _clock.currentHour;

      _wallet.addTransaction(
        hour: hour,
        amount: claimed.coins,
        description: Messages.expeditionRewardDescription(
          reward.destinationName,
        ),
      );

      String? addedItemName;
      var bagFullCoins = 0;

      if (claimed.itemId != null) {
        final item = Rules.findItemById(claimed.itemId!);
        if (item != null) {
          if (_inventory.canAdd(1)) {
            _inventory.addItem(item, 1);
            addedItemName = item.name;
          } else {
            bagFullCoins = Rules.sellPriceOf(item);
            _wallet.addTransaction(
              hour: hour,
              amount: bagFullCoins,
              description: Messages.rewardBagFullDescription,
            );
          }
        }
      }

      await _expeditions.markRewardClaimed(reward.id);

      return Result.ok(
        ClaimRewardOutcome(
          coins: claimed.coins,
          itemName: addedItemName,
          bagFullCoins: bagFullCoins,
        ),
      );
    } finally {
      _inProgressRewardIds.remove(reward.id);
    }
  }
}
