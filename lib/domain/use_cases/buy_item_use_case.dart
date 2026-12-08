import '../repositories/game_clock_repository.dart';
import '../repositories/inventory_repository.dart';
import '../repositories/shop_repository.dart';
import '../repositories/wallet_repository.dart';
import '../messages.dart';
import '../models/item.dart';
import '../result.dart';
import '../rules.dart';

/// Membeli barang (FR-TKO-03). Melibatkan lebih dari satu repository,
/// sehingga logikanya ditaruh di use-case (NFR-ARS-05).
class BuyItemUseCase {
  BuyItemUseCase({
    required ShopRepository shopRepository,
    required InventoryRepository inventoryRepository,
    required WalletRepository walletRepository,
    required GameClockRepository clockRepository,
  })  : _shop = shopRepository,
        _inventory = inventoryRepository,
        _wallet = walletRepository,
        _clock = clockRepository;

  final ShopRepository _shop;
  final InventoryRepository _inventory;
  final WalletRepository _wallet;
  final GameClockRepository _clock;

  /// Pengecekan (1)–(3) TIDAK menghubungi server.
  /// Mengembalikan [Err] berisi pesan penolakan, atau [Ok] jika berhasil.
  Future<Result<void>> execute(Item item, int quantity) async {
    // Jumlah 1–5 sudah dibatasi oleh pemilih jumlah di UI.
    assert(
      quantity >= Rules.minBuyQuantity && quantity <= Rules.maxBuyQuantity,
    );

    // (1) Bola dan (jumlah > 1 atau sudah punya Bola) → "Bola maksimal 1".
    if (item.type == ItemType.toy &&
        _inventory.quantityOf(item.id) + quantity > Rules.maxToyOwned) {
      return const Result.err(Messages.toyMax);
    }

    // (2) Koin < harga × jumlah → "Koin tidak cukup".
    final total = item.price * quantity;
    if (_wallet.balance < total) {
      return const Result.err(Messages.notEnoughCoins);
    }

    // (3) Isi tas + jumlah > 10 → "Tas penuh".
    if (!_inventory.canAdd(quantity)) {
      return const Result.err(Messages.bagFull);
    }

    // (4) Panggil server. Gagal → koin, inventori, riwayat tidak berubah.
    final purchase = await _shop.purchase(item.id, quantity);
    if (purchase case Err(:final message)) {
      return Result.err(message);
    }

    // Selama menunggu server (1 detik), modul lain bisa saja mengubah
    // tas, jadi kapasitas dicek ulang sebelum koin dipotong.
    if (!_inventory.canAdd(quantity)) {
      return const Result.err(Messages.bagFull);
    }

    // (5) Sukses → satu transaksi "Beli <item> ×<jumlah>", barang masuk tas.
    final payment = _wallet.addTransaction(
      hour: _clock.currentHour,
      amount: -total,
      description: Messages.buyDescription(item.name, quantity),
    );
    if (payment case Err(:final message)) {
      return Result.err(message);
    }
    return _inventory.addItem(item, quantity);
  }
}
