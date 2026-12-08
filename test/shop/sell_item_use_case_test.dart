import 'package:flutter_test/flutter_test.dart';
import 'package:paws_adventure/domain/models/inventory_entry.dart';
import 'package:paws_adventure/domain/result.dart';
import 'package:paws_adventure/domain/use_cases/sell_item_use_case.dart';

import '../fakes/fake_game_clock_repository.dart';
import '../fakes/fake_inventory_repository.dart';
import '../fakes/fake_wallet_repository.dart';
import '../fakes/test_items.dart';

void main() {
  late FakeInventoryRepository inventory;
  late FakeWalletRepository wallet;
  late SellItemUseCase sellItem;

  setUp(() {
    inventory = FakeInventoryRepository([
      const InventoryEntry(item: biskuit, quantity: 2),
      const InventoryEntry(item: ikan, quantity: 1),
    ]);
    wallet = FakeWalletRepository();
    sellItem = SellItemUseCase(
      inventoryRepository: inventory,
      walletRepository: wallet,
      clockRepository: FakeGameClockRepository(),
    );
  });

  test('TC-15: jual 1 Ikan Bakar lalu 1 Biskuit → koin +12 lalu +5', () {
    sellItem.execute('ikan');
    expect(wallet.balance, 112);

    sellItem.execute('biskuit');
    expect(wallet.balance, 117);

    expect(wallet.transactions.map((t) => t.description),
        ['Jual Ikan Bakar', 'Jual Biskuit']);
    expect(inventory.quantityOf('ikan'), 0);
    expect(inventory.quantityOf('biskuit'), 1);
  });

  test('Jual barang yang tidak dimiliki → "Barang habis", koin tetap', () {
    final result = sellItem.execute('obat');

    expect((result as Err).message, 'Barang habis');
    expect(wallet.transactions, isEmpty);
  });
}
