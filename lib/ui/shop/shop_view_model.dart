import 'package:flutter/foundation.dart';

import '../../domain/repositories/game_clock_repository.dart';
import '../../domain/repositories/inventory_repository.dart';
import '../../domain/repositories/shop_repository.dart';
import '../../domain/repositories/wallet_repository.dart';
import '../../domain/models/inventory_entry.dart';
import '../../domain/models/item.dart';
import '../../domain/result.dart';
import '../../domain/rules.dart';
import '../../domain/use_cases/buy_item_use_case.dart';
import '../../domain/use_cases/sell_item_use_case.dart';

/// ViewModel layar Toko (UI-03). Semua dependensi masuk lewat
/// constructor (NFR-ARS-03).
class ShopViewModel extends ChangeNotifier {
  ShopViewModel({
    required ShopRepository shopRepository,
    required InventoryRepository inventoryRepository,
    required WalletRepository walletRepository,
    required GameClockRepository clockRepository,
    required BuyItemUseCase buyItemUseCase,
    required SellItemUseCase sellItemUseCase,
  })  : _shop = shopRepository,
        _inventory = inventoryRepository,
        _wallet = walletRepository,
        _clock = clockRepository,
        _buyItem = buyItemUseCase,
        _sellItem = sellItemUseCase {
    // Ikut ter-update saat koin, inventori, atau jam berubah dari modul lain.
    _inventory.addListener(notifyListeners);
    _wallet.addListener(notifyListeners);
    _clock.addListener(notifyListeners);
  }

  final ShopRepository _shop;
  final InventoryRepository _inventory;
  final WalletRepository _wallet;
  final GameClockRepository _clock;
  final BuyItemUseCase _buyItem;
  final SellItemUseCase _sellItem;

  // --- State katalog (FR-TKO-01) ---
  List<Item> _catalog = [];
  bool _isLoadingCatalog = false;
  String? _catalogError;
  bool _hasLoadedOnce = false;

  // --- State pembelian (FR-TKO-03, FR-TKO-08) ---
  final Map<String, int> _quantities = {};
  bool _isBuying = false;

  /// Pesan penolakan untuk SnackBar; View menghapusnya lewat [clearMessage].
  String? _message;

  List<Item> get catalog => List.unmodifiable(_catalog);
  bool get isLoadingCatalog => _isLoadingCatalog;
  String? get catalogError => _catalogError;
  bool get isBuying => _isBuying;
  String? get message => _message;

  List<InventoryEntry> get inventory => _inventory.entries;
  int get inventoryCount => _inventory.totalCount;
  int get inventoryCapacity => _inventory.capacity;
  int get balance => _wallet.balance;
  int get currentHour => _clock.currentHour;

  int get minQuantity => Rules.minBuyQuantity;
  int get maxQuantity => Rules.maxBuyQuantity;
  int quantityFor(String itemId) => _quantities[itemId] ?? Rules.minBuyQuantity;
  int sellPriceOf(Item item) => Rules.sellPriceOf(item);

  /// Teks efek barang untuk katalog. Angka Lapar berasal dari server;
  /// efek lain cukup dijelaskan tanpa angka agar angka aturan tetap
  /// hanya ada di rules.dart (NFR-ARS-10).
  String effectOf(Item item) {
    return switch (item.type) {
      ItemType.food => 'Lapar −${item.hunger ?? 0}',
      ItemType.medicine => 'Obat, hanya saat Sakit',
      ItemType.supplement => 'Tambah Energi, sekali sehari',
      ItemType.toy => 'Main lebih senang, tidak habis',
    };
  }

  /// Dipanggil saat layar Toko dibuka; katalog hanya dimuat sekali.
  Future<void> loadCatalogIfNeeded() async {
    if (_hasLoadedOnce) return;
    await loadCatalog();
  }

  /// Memuat katalog dari server; juga dipakai oleh tombol Coba Lagi.
  Future<void> loadCatalog() async {
    if (_isLoadingCatalog) return;
    _isLoadingCatalog = true;
    _catalogError = null;
    notifyListeners();

    final result = await _shop.fetchCatalog();
    switch (result) {
      case Ok(:final value):
        _catalog = value;
        _hasLoadedOnce = true;
      case Err(:final message):
        _catalogError = message;
    }
    _isLoadingCatalog = false;
    notifyListeners();
  }

  void setQuantity(String itemId, int quantity) {
    _quantities[itemId] =
        quantity.clamp(Rules.minBuyQuantity, Rules.maxBuyQuantity);
    notifyListeners();
  }

  /// FR-TKO-08: selama pembelian berjalan, tap berikutnya diabaikan.
  Future<void> buy(Item item) async {
    if (_isBuying) return;
    _isBuying = true;
    notifyListeners();

    final result = await _buyItem.execute(item, quantityFor(item.id));
    if (result case Err(:final message)) {
      _message = message;
    }
    _isBuying = false;
    notifyListeners();
  }

  void sell(String itemId) {
    final result = _sellItem.execute(itemId);
    if (result case Err(:final message)) {
      _message = message;
      notifyListeners();
    }
  }

  void clearMessage() {
    _message = null;
  }

  @override
  void dispose() {
    _inventory.removeListener(notifyListeners);
    _wallet.removeListener(notifyListeners);
    _clock.removeListener(notifyListeners);
    super.dispose();
  }
}
