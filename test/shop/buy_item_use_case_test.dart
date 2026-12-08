import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:paws_adventure/data/repositories/shop_repository_impl.dart';
import 'package:paws_adventure/data/services/shop_service.dart';
import 'package:paws_adventure/domain/models/inventory_entry.dart';
import 'package:paws_adventure/domain/result.dart';
import 'package:paws_adventure/domain/use_cases/buy_item_use_case.dart';

import '../fakes/fake_game_clock_repository.dart';
import '../fakes/fake_inventory_repository.dart';
import '../fakes/fake_shop_repository.dart';
import '../fakes/fake_wallet_repository.dart';
import '../fakes/test_items.dart';

void main() {
  late FakeShopRepository shop;
  late FakeInventoryRepository inventory;
  late FakeWalletRepository wallet;
  late FakeGameClockRepository clock;

  BuyItemUseCase buildUseCase() => BuyItemUseCase(
        shopRepository: shop,
        inventoryRepository: inventory,
        walletRepository: wallet,
        clockRepository: clock,
      );

  setUp(() {
    shop = FakeShopRepository();
    // S0: 100 koin, 2 Biskuit, Jam 0.
    inventory = FakeInventoryRepository(
      [const InventoryEntry(item: biskuit, quantity: 2)],
    );
    wallet = FakeWalletRepository();
    clock = FakeGameClockRepository();
  });

  test('TC-11: S0, beli Biskuit ×3 → koin 70, Biskuit 5, satu transaksi −30',
      () async {
    final result = await buildUseCase().execute(biskuit, 3);

    expect(result, isA<Ok<void>>());
    expect(wallet.balance, 70);
    expect(inventory.quantityOf('biskuit'), 5);
    expect(wallet.transactions, hasLength(1));
    expect(wallet.transactions.single.amount, -30);
    expect(wallet.transactions.single.description, 'Beli Biskuit ×3');
  });

  test('TC-12: isi tas 9, beli Biskuit ×2 → "Tas penuh", tanpa server',
      () async {
    inventory = FakeInventoryRepository(
      [const InventoryEntry(item: biskuit, quantity: 9)],
    );

    final result = await buildUseCase().execute(biskuit, 2);

    expect((result as Err).message, 'Tas penuh');
    expect(shop.purchaseCalls, 0);
    expect(wallet.balance, 100);
  });

  test('TC-13: failureRate 1.0, beli Ikan Bakar → "Toko sedang sibuk, coba lagi"',
      () async {
    // NFR-TST-02: service asli dengan failureRate 1.0 dan Random berseed.
    final realShop = ShopRepositoryImpl(
      ShopService(failureRate: 1.0, random: Random(42)),
    );
    final useCase = BuyItemUseCase(
      shopRepository: realShop,
      inventoryRepository: inventory,
      walletRepository: wallet,
      clockRepository: clock,
    );

    final result = await useCase.execute(ikan, 1);

    expect((result as Err).message, 'Toko sedang sibuk, coba lagi');
    expect(wallet.balance, 100);
    expect(wallet.transactions, isEmpty);
    expect(inventory.quantityOf('ikan'), 0);
    expect(inventory.totalCount, 2);
  });

  test('TC-14a: sudah punya Bola, beli Bola → "Bola maksimal 1"', () async {
    inventory = FakeInventoryRepository(
      [const InventoryEntry(item: bola, quantity: 1)],
    );

    final result = await buildUseCase().execute(bola, 1);

    expect((result as Err).message, 'Bola maksimal 1');
    expect(shop.purchaseCalls, 0);
  });

  test('TC-14b: belum punya Bola, beli Bola ×2 → "Bola maksimal 1"', () async {
    final result = await buildUseCase().execute(bola, 2);

    expect((result as Err).message, 'Bola maksimal 1');
    expect(shop.purchaseCalls, 0);
  });

  test('Koin kurang dari harga × jumlah → "Koin tidak cukup", tanpa server',
      () async {
    wallet = FakeWalletRepository(startBalance: 30);

    final result = await buildUseCase().execute(obat, 1);

    expect((result as Err).message, 'Koin tidak cukup');
    expect(shop.purchaseCalls, 0);
    expect(wallet.balance, 30);
  });

  test('Transaksi dicatat pada jam saat ini', () async {
    clock = FakeGameClockRepository(7);

    await buildUseCase().execute(biskuit, 1);

    expect(wallet.transactions.single.hour, 7);
  });
}
