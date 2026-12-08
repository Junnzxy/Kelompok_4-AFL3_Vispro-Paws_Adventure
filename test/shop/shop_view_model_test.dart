import 'package:flutter_test/flutter_test.dart';
import 'package:paws_adventure/domain/models/inventory_entry.dart';
import 'package:paws_adventure/domain/use_cases/buy_item_use_case.dart';
import 'package:paws_adventure/domain/use_cases/sell_item_use_case.dart';
import 'package:paws_adventure/ui/shop/shop_view_model.dart';

import '../fakes/fake_game_clock_repository.dart';
import '../fakes/fake_inventory_repository.dart';
import '../fakes/fake_shop_repository.dart';
import '../fakes/fake_wallet_repository.dart';
import '../fakes/test_items.dart';

void main() {
  late FakeShopRepository shop;
  late FakeInventoryRepository inventory;
  late FakeWalletRepository wallet;
  late ShopViewModel viewModel;

  setUp(() {
    shop = FakeShopRepository(delay: const Duration(milliseconds: 50));
    inventory = FakeInventoryRepository(
      [const InventoryEntry(item: biskuit, quantity: 2)],
    );
    wallet = FakeWalletRepository();
    final clock = FakeGameClockRepository();
    viewModel = ShopViewModel(
      shopRepository: shop,
      inventoryRepository: inventory,
      walletRepository: wallet,
      clockRepository: clock,
      buyItemUseCase: BuyItemUseCase(
        shopRepository: shop,
        inventoryRepository: inventory,
        walletRepository: wallet,
        clockRepository: clock,
      ),
      sellItemUseCase: SellItemUseCase(
        inventoryRepository: inventory,
        walletRepository: wallet,
        clockRepository: clock,
      ),
    );
  });

  test('FR-TKO-01: katalog gagal → pesan error, Coba Lagi berhasil memuat',
      () async {
    shop.failCatalog = true;
    final loading = viewModel.loadCatalog();
    expect(viewModel.isLoadingCatalog, isTrue);
    await loading;

    expect(viewModel.isLoadingCatalog, isFalse);
    expect(viewModel.catalogError, 'Toko tidak bisa dibuka, coba lagi');

    shop.failCatalog = false;
    await viewModel.loadCatalog();

    expect(viewModel.catalogError, isNull);
    expect(viewModel.catalog, hasLength(5));
  });

  test('TC-26: tap Beli tiga kali cepat → hanya satu pembelian dan transaksi',
      () async {
    final first = viewModel.buy(ikan);
    final second = viewModel.buy(ikan);
    final third = viewModel.buy(ikan);
    expect(viewModel.isBuying, isTrue);
    await Future.wait([first, second, third]);

    expect(shop.purchaseCalls, 1);
    expect(wallet.transactions, hasLength(1));
    expect(wallet.balance, 75);
    expect(viewModel.isBuying, isFalse);
  });

  test('Penolakan beli disimpan sebagai pesan di state ViewModel', () async {
    await viewModel.buy(bola);
    await viewModel.buy(bola);

    expect(viewModel.message, 'Bola maksimal 1');
    viewModel.clearMessage();
    expect(viewModel.message, isNull);
  });
}
