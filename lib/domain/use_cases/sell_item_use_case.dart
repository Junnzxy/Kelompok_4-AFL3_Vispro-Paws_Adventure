import '../repositories/game_clock_repository.dart';
import '../repositories/inventory_repository.dart';
import '../repositories/wallet_repository.dart';
import '../messages.dart';
import '../result.dart';
import '../rules.dart';

/// Menjual satu barang seharga 50% harga beli, dibulatkan ke bawah
/// (FR-TKO-04). Tidak menghubungi server.
class SellItemUseCase {
  SellItemUseCase({
    required InventoryRepository inventoryRepository,
    required WalletRepository walletRepository,
    required GameClockRepository clockRepository,
  })  : _inventory = inventoryRepository,
        _wallet = walletRepository,
        _clock = clockRepository;

  final InventoryRepository _inventory;
  final WalletRepository _wallet;
  final GameClockRepository _clock;

  Result<void> execute(String itemId) {
    final removed = _inventory.removeOne(itemId);
    switch (removed) {
      case Err(:final message):
        return Result.err(message);
      case Ok(value: final item):
        _wallet.addTransaction(
          hour: _clock.currentHour,
          amount: Rules.sellPriceOf(item),
          description: Messages.sellDescription(item.name),
        );
        return const Result.ok(null);
    }
  }
}
